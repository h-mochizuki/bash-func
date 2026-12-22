#!/usr/bin/env bats
# =====================================
#             プロセス調査テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  load $BATS_TEST_DIRNAME/../lib/proc
}

@test "proc.search : empty lists processes" {
  command -v ps >/dev/null 2>&1 || skip "ps is unavailable"
  run proc.search
  [ "$status" -eq 0 ]
  # 実行中のテスト自身が含まれる
  local pid="$$"
  [[ $'\n'"$output" =~ $'\n'\ *${pid}\  ]]
}

@test "proc.search : no match returns failure" {
  command -v ps >/dev/null 2>&1 || skip "ps is unavailable"
  run proc.search "definitely-no-such-process-84ac7c48"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "proc.tree : invalid PID" {
  run proc.tree "not-a-pid"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "proc.openFiles : unavailable target returns failure" {
  command -v lsof >/dev/null 2>&1 || skip "lsof is unavailable"
  run proc.openFiles "/definitely/not-found/84ac7c48"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "proc.search : awk の種類によらず大文字と小文字を区別しない" {
  local awk
  for awk in gawk mawk; do
    command -v "$awk" >/dev/null || continue
    mkdir "${BATS_TEST_TMPDIR}/${awk}"
    ln -s "$(command -v "$awk")" "${BATS_TEST_TMPDIR}/${awk}/awk"
    ps() { echo '1 0 user cmd /bin/BashFuncTarget'; }
    PATH="${BATS_TEST_TMPDIR}/${awk}:$PATH" run proc.search bashfunctarget
    echo "awk: ${awk} status: ${status} output: ${output}"
    [ "$status" -eq 0 ]
  done
}

@test "proc.search : 一致する行だけを返し、検索用のコマンドは除く" {
  ps() {
    echo '10 1 user target /usr/bin/target --opt'
    echo '11 1 user other /usr/bin/other'
    echo '12 1 user sh sh -c target'
    echo '13 1 user grep grep target'
    echo '14 1 user awk awk target'
    echo '15 1 user ps ps target'
  }
  run proc.search target
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "$output" == '10 1 user target /usr/bin/target --opt
12 1 user sh sh -c target' ]
}

@test "proc.tree : 指定したプロセスを表示する" {
  command -v pstree >/dev/null 2>&1 || skip "pstree is unavailable"
  local pid="$$"
  run proc.tree "$pid"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" =~ ,${pid}([^0-9]|$) ]]
}

@test "proc.tree : PID の有無に応じた引数で pstree を実行する" {
  pstree() { echo "pstree $*"; }
  run proc.tree 123
  [ "$status" -eq 0 ]
  [ "$output" == 'pstree -aps 123' ]
  run proc.tree
  [ "$status" -eq 0 ]
  [ "$output" == 'pstree -ap' ]
}

@test "proc.openFiles : 開いているファイルを返す" {
  command -v lsof >/dev/null 2>&1 || skip "lsof is unavailable"
  local file="${BATS_TEST_TMPDIR}/opened"
  exec 9>"$file"
  run proc.openFiles "$file"
  exec 9>&-
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"$file"* ]]
}
