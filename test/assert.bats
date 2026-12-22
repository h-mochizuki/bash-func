#!/usr/bin/env bats
# =====================================
#             評価関数テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  load $BATS_TEST_DIRNAME/../lib/assert

  # テスト用にフォーマットを変更
  LOG_FORMAT='[%level]%msg'
}

@test "assert.isRoot : root" {
  assert.isWindows && skip "Windowsなのでテストをスキップします"
  run assert.isRoot root
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
}

@test "assert.installed : function" {
  run assert.installed assert.installed
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
}

@test "assert.installed : builtin" {
  run assert.installed type
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
}

@test "assert.installed : file" {
  run assert.installed ls
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
}

@test "assert.installed : not defined" {
  run assert.installed notdefinedcommand
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
}

@test "assert.exec : success" {
  run assert.exec true
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${#output}" == 0 ]
}

@test "assert.exec : failure" {
  run assert.exec false
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '[ERROR]!!FAILED!! -exec-> false ' ]
}

# 呼び出し回数を記録し、指定回数目で成功するコマンド
__succeed_at() {
  echo x >> "${BATS_TEST_TMPDIR}/calls"
  [ "$(wc -l < "${BATS_TEST_TMPDIR}/calls")" -ge "$1" ]
}

# 終了しない不具合でテストが止まらないよう、別プロセスで時間制限を付けて実行する
__run_isolated() {
  export -f __succeed_at
  export BATS_TEST_TMPDIR
  run timeout 10 bash -c "source '${BATS_TEST_DIRNAME}/../lib/assert'; LOG_FORMAT='[%level]%msg'; $1"
  echo "status: ${status}"
  echo "output: ${output}"
}

@test "assert.retry : 初回で成功したら1回だけ実行する" {
  __run_isolated 'assert.retry -n 3 -w 0 __succeed_at 1; echo after'
  [ "$status" -eq 0 ]
  [ "$output" == 'after' ]
  [ "$(wc -l < "${BATS_TEST_TMPDIR}/calls")" -eq 1 ]
}

@test "assert.retry : 再試行で成功したら終了する" {
  __run_isolated 'assert.retry -n 5 -w 0 __succeed_at 2; echo "after:$?"'
  [ "$status" -eq 0 ]
  [ "$output" == 'after:0' ]
  [ "$(wc -l < "${BATS_TEST_TMPDIR}/calls")" -eq 2 ]
}

@test "assert.retry : 最後まで失敗したら処理全体を終了する" {
  __run_isolated 'assert.retry -n 3 -w 0 __succeed_at 99; echo after'
  [ "$status" -eq 1 ]
  [[ "$output" == *'!!FAILED:RETRY 3!!'* ]]
  [[ "$output" != *'after'* ]]
  [ "$(wc -l < "${BATS_TEST_TMPDIR}/calls")" -eq 3 ]
}

@test "assert.retry : -n と -w が数値以外ならエラー" {
  __run_isolated 'assert.retry -n a true'
  [ "$status" -eq 1 ]
  __run_isolated 'assert.retry -w a true'
  [ "$status" -eq 1 ]
}

@test "assert.lock : サブシェルを抜けると解除し、終了コードを保つ" {
  __run_isolated 'cd "$BATS_TEST_TMPDIR"; ( assert.lock l.lock; [ -e l.lock ] && echo locked; exit 7 ); echo "rc:$?"; [ ! -e l.lock ] && echo unlocked'
  [ "$status" -eq 0 ]
  [ "$output" == $'locked\nrc:7\nunlocked' ]
}

@test "assert.lock : 保持中はタイムアウトし、他者のロックを消さない" {
  # 書き込み可能な権限にすることで、権限を無視できる root と同じ条件にする
  __run_isolated 'cd "$BATS_TEST_TMPDIR"; ( assert.lock l.lock; chmod 0666 l.lock; ( assert.lock -w 0 l.lock; echo entered ); echo "rc:$?"; [ -e l.lock ] && echo kept )'
  [ "$status" -eq 0 ]
  [[ "$output" == *$'rc:124\nkept' ]]
  [[ "$output" != *'entered'* ]]
}

@test "assert.lock : タイムアウト秒数が数値以外ならエラー" {
  __run_isolated 'cd "$BATS_TEST_TMPDIR"; assert.lock -w a l.lock; echo after'
  [ "$status" -eq 1 ]
  [[ "$output" != *'after'* ]]
}

@test "assert.lock : 並行実行しても処理が重ならない" {
  __run_isolated '
    cd "$BATS_TEST_TMPDIR"; echo 0 > count
    for i in 1 2 3 4 5; do
      ( for j in 1 2 3 4; do ( assert.lock l.lock; n=$(cat count); sleep 0.01; echo $((n + 1)) > count ); done ) &
    done
    wait; cat count'
  [ "$status" -eq 0 ]
  [ "$output" == '20' ]
}

@test "assert.lock : TERM を受けたら解除して処理を終了する" {
  __run_isolated 'cd "$BATS_TEST_TMPDIR"; ( assert.lock l.lock; kill -TERM $BASHPID; echo continued ); echo "rc:$?"; [ ! -e l.lock ] && echo unlocked'
  [ "$status" -eq 0 ]
  [ "$output" == $'rc:143\nunlocked' ]
}

@test "assert.installed : 同名の実行ファイルがない alias" {
  shopt -s expand_aliases
  alias bash_func_only_alias='echo x'
  run assert.installed bash_func_only_alias
  unalias bash_func_only_alias
  [ "$status" -eq 0 ]
}

@test "assert.installed : 空白を含むパスのコマンド" {
  mkdir "${BATS_TEST_TMPDIR}/a  b"
  printf '#!/bin/sh\n' > "${BATS_TEST_TMPDIR}/a  b/spacecmd"
  chmod +x "${BATS_TEST_TMPDIR}/a  b/spacecmd"
  PATH="${BATS_TEST_TMPDIR}/a  b:$PATH"
  run assert.installed spacecmd
  [ "$status" -eq 0 ]
}

@test "assert.isRoot : 実在する一般ユーザー" {
  id -u nobody >/dev/null 2>&1 || skip "nobody がないのでテストをスキップします"
  run assert.isRoot nobody
  [ "$status" -eq 1 ]
}

@test "assert.isRoot : 省略時は実行ユーザーを判定する" {
  whoami() { echo root; }
  assert.isWindows || {
    run assert.isRoot
    [ "$status" -eq 0 ]
  }
  id -u nobody >/dev/null 2>&1 || skip "nobody がないのでテストをスキップします"
  whoami() { echo nobody; }
  run assert.isRoot
  [ "$status" -eq 1 ]
}

@test "assert.exec : 失敗したら処理全体を終了し、成功したら続ける" {
  __run_isolated 'assert.exec false; echo after'
  [ "$status" -eq 1 ]
  [[ "$output" != *'after'* ]]
  __run_isolated 'assert.exec true; echo after'
  [ "$status" -eq 0 ]
  [ "$output" == 'after' ]
}

# 幅を 100 文字に固定し、最後に表示したバーを検証する
# param1 期待する進捗率
# param2 期待する終了コード
# param3 入力
__assert_progress() {
  tput() { echo 110; }
  run assert.progress <<<"$3"
  local bar=$(printf '%*s' "$1" | tr ' ' '#')$(printf '%*s' "$((100 - $1))")
  local actual="${output##*$'\r\033[K'}"
  echo "status: ${status}"
  echo "actual: ${actual}"
  [ "$status" -eq "$2" ]
  [ "${actual}" == "$(printf '%3s' "$1")/100:[${bar}]" ]
}

@test "assert.progress : 進捗率に応じた長さのバーを表示する" {
  __assert_progress 0 1 ''
  __assert_progress 10 1 '10'
  __assert_progress 100 0 '100'
}

@test "assert.progress : 100 を超える値は 100 とし、複数行は順に表示する" {
  __assert_progress 100 0 '150'
  __assert_progress 60 1 $'10\n60'
  [[ "${output}" == *' 10/100:['*' 60/100:['* ]]
}

@test "assert.unlock : ロックを解除し、直前の終了コードを返す" {
  __run_isolated 'cd "$BATS_TEST_TMPDIR"; assert.lock l.lock; (exit 7); assert.unlock l.lock; echo "rc:$?"; [ ! -e l.lock ] && echo unlocked; trap -p'
  [ "$status" -eq 0 ]
  [ "$output" == $'rc:7\nunlocked' ]
}

@test "assert.isWindows / assert.isWsl : 環境を判定する" {
  uname() { echo 'MINGW64_NT-10.0'; }
  run assert.isWindows
  [ "$status" -eq 0 ]
  uname() { echo 'Linux'; }
  run assert.isWindows
  [ "$status" -eq 1 ]
  # /proc/version の代わりに指定した内容を検索させる
  grep() { command grep "$1" <<< "$VERSION_TEXT"; }
  VERSION_TEXT='Linux version 6.6.0-microsoft-standard-WSL2'
  run assert.isWsl
  [ "$status" -eq 0 ]
  VERSION_TEXT='Linux version 6.6.0-generic'
  run assert.isWsl
  [ "$status" -eq 1 ]
}
