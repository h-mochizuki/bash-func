#!/usr/bin/env bats
# =====================================
#           ログ出力関数テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  # テスト対象モジュールの読込み
  load $BATS_TEST_DIRNAME/../lib/log
  # テスト用にフォーマットを変更
  LOG_FORMAT='[%level]%msg'
}

@test "log.info output : empty" {
  run log.info
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[INFO ]' ]
}

@test "log.info output" {
  run log.info 'This is {} TEST' 'log.info'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[INFO ]This is log.info TEST' ]
}

@test "log.warn output" {
  run log.warn 'This is {} TEST' 'log.warn'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[WARN ]This is log.warn TEST' ]
}

@test "log.error output" {
  run log.error 'This is {} TEST' 'log.error'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[ERROR]This is log.error TEST' ]
}

@test "log.info output - multiline" {
  run log.info 'This is {} TEST\nCan you hear me?' 'log.info'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[INFO ]This is log.info TEST
Can you hear me?' ]
}

@test "log.warn output - multiline" {
  run log.warn 'This is {} TEST\nCan you hear me?' 'log.warn'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[WARN ]This is log.warn TEST
Can you hear me?' ]
}

@test "log.error output - multiline" {
  run log.error 'This is {} TEST\nCan you hear me?' 'log.error'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[ERROR]This is log.error TEST
Can you hear me?' ]
}

@test "log.info output : 特殊文字をそのまま出力する" {
  run log.info 'a & b / c'
  [ "$status" -eq 0 ]
  [ "${output}" == '[INFO ]a & b / c' ]
  run log.info '{} and {}' 'a & b' '/tmp/x'
  [ "$status" -eq 0 ]
  [ "${output}" == '[INFO ]a & b and /tmp/x' ]
}

@test "log.info output : 改行を含む置換パラメータ" {
  run log.info 'a {} d' $'b\nc'
  [ "$status" -eq 0 ]
  [ "${output}" == $'[INFO ]a b\nc d' ]
  run log.info 'a {} d' 'b\nc'
  [ "$status" -eq 0 ]
  [ "${output}" == $'[INFO ]a b\nc d' ]
}

@test "log.info output : 末尾の改行は除く" {
  [ "$(log.info $'a\n'; echo -n END)" == '[INFO ]aEND' ]
}

@test "log.logger : 引数がなければエラー" {
  run log.logger
  [ "$status" -eq 9 ]
  [[ "${output}" == 'Illegal parameters'* ]]
}

@test "log.to : LOG_DIR が空ならスクリプトと同じディレクトリに保存する" {
  local dir="${BATS_TEST_TMPDIR}/a  b"
  mkdir "$dir"
  cat > "${dir}/run.sh" <<EOS
source '${BATS_TEST_DIRNAME}/../lib/log'
log.to op.log echo hello
echo piped | log.to op.log
LOG_DIR="\$(dirname "\$0")/logs"
log.to op.log echo other >/dev/null
EOS
  run bash "${dir}/run.sh"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == $'hello\npiped' ]
  [ "$(cat "${dir}/op.log")" == $'hello\npiped' ]
  [ "$(cat "${dir}/logs/op.log")" == 'other' ]
}

@test "log.* : INFO は標準出力、WARN と ERROR は標準エラー出力に出力する" {
  [ "$(log.info msg 2>/dev/null)" == '[INFO ]msg' ]
  [ "$(log.info msg 2>&1 >/dev/null)" == '' ]
  [ "$(log.warn msg 2>/dev/null)" == '' ]
  [ "$(log.warn msg 2>&1 >/dev/null)" == '[WARN ]msg' ]
  [ "$(log.error msg 2>/dev/null)" == '' ]
  [ "$(log.error msg 2>&1 >/dev/null)" == '[ERROR]msg' ]
}

@test "log.info : 既定のフォーマットで日時と呼び出し元を出力する" {
  cat > "${BATS_TEST_TMPDIR}/caller.sh" <<EOS
source '${BATS_TEST_DIRNAME}/../lib/log'
call_log() {
  log.info 'hello'
}
call_log
EOS
  run bash "${BATS_TEST_TMPDIR}/caller.sh"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" =~ ^\[[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}\]\[INFO\ \]\[caller\.sh#call_log:3\]:hello$ ]]
}

@test "log.info : 設定に応じて標準出力とシステムログに出力する" {
  # 実際のシステムログに書き込まないよう、受け取った引数を記録する代役を使う
  logger() { echo "$*" >> "${BATS_TEST_TMPDIR}/syslog"; }
  run log.info 'a/b {}' 'c'
  [ "$output" == '[INFO ]a/b c' ]
  [ ! -e "${BATS_TEST_TMPDIR}/syslog" ]
  OUTPUT_LOGGING=FALSE
  SYSTEM_LOGGING=TRUE
  run log.info 'a/b {}' 'c'
  [ "$status" -eq 0 ]
  [ "$output" == '' ]
  run log.error 'failed'
  [ "$(cat "${BATS_TEST_TMPDIR}/syslog")" == '-i -p info a/b c
-i -p err failed' ]
}

@test "log.settings : 現在の設定値を表示する" {
  LOG_DIR='/tmp/a  b'
  SYSTEM_LOGGING=TRUE
  run log.settings
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 8 ]
  [ "${lines[0]}" == 'LOG_DIR=/tmp/a  b' ]
  [ "${lines[3]}" == 'LOG_FORMAT=[%level]%msg' ]
  [ "${lines[7]}" == 'SYSTEM_LOGGING=TRUE' ]
}

@test "log.syslogger : ログレベルをシステムログの優先度に変換する" {
  logger() { echo "$*"; }
  local level expected
  while read -r level expected; do
    run log.syslogger "$level" 'a  b'
    echo "level: ${level} output: ${output}"
    [ "${output}" == "-i -p ${expected} a  b" ]
  done <<'EOS'
INFO info
WARN warn
ERROR err
FATAL crit
TRACE debug
EOS
}

@test "log.setAbort : シグナルを受けたら標準エラー出力に通知して終了する" {
  local sig
  for sig in HUP INT QUIT TERM; do
    run bash -c "source '${BATS_TEST_DIRNAME}/../lib/log'; log.setAbort >/dev/null; kill -${sig} \$\$; echo reached" 2>/dev/null
    echo "signal: ${sig} status: ${status} output: ${output}"
    [ "$status" -eq 1 ]
    [[ "${output}" == *'ABORTED'* ]]
    [[ "${output}" != *'reached'* ]]
  done
  # 標準出力には通知しない
  [ "$(log.abort 2>/dev/null)" == '' ]
}

@test "log.setAbort off : 通知を解除する" {
  run bash -c "source '${BATS_TEST_DIRNAME}/../lib/log'; log.setAbort ON; log.setAbort off; trap -p"
  [ "$status" -eq 0 ]
  [ "${output}" == $'abort notice : on\nabort notice : off' ]
}

@test "log.setTrace : 実行するコマンドを出力する" {
  run bash -c "source '${BATS_TEST_DIRNAME}/../lib/log'; LOG_FORMAT='[%level]%msg%eol'
log.setTrace on
echo one
true two"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'trace : on
[TRACE]--exec-> echo one
one
[TRACE]--exec-> true two' ]
}

@test "log.setTrace off : トレースを止め、再び有効にもできる" {
  run bash -c "source '${BATS_TEST_DIRNAME}/../lib/log'; LOG_FORMAT='[%level]%msg%eol'
log.setTrace on
log.setTrace off
echo one
log.setTrace on
echo two"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'trace : on
[TRACE]--exec-> log.setTrace off
trace : off
one
trace : on
[TRACE]--exec-> echo two
two' ]
}

# 現在のディレクトリを cwd にして log.to を実行し、保存されたファイルを確認する
# param1 期待する保存先（BATS_TEST_TMPDIR からの相対パス）
# param2 スクリプトのパス（cwd からの相対パス）
# param3 log.to の前に実行する設定
# param4+ log.to の引数
__assert_log_to() {
  local expected="$1" script="$2" settings="$3";shift 3
  cd "$BATS_TEST_TMPDIR"
  rm -rf work
  mkdir -p work/cwd work/logs 'work/a  b'
  cd work/cwd
  cat > "$script" <<EOS
source '${BATS_TEST_DIRNAME}/../lib/log'
TIMESTAMP_FORMAT=today
${settings}
echo hello | log.to "\$@"
EOS
  run bash "$script" "$@"
  rm -f "$script"
  local actual="$(cd ..; find . -type f)"
  echo "settings: ${settings} args: $*"
  echo "actual: ${actual} expected: ./${expected}"
  [ "$status" -eq 0 ]
  [ "$actual" == "./${expected}" ]
}

@test "log.to : ファイル名を省略した場合は LOG_DIR があればそこに保存する" {
  __assert_log_to 'logs/app_today.log' ../app.sh 'LOG_DIR=../logs'
  __assert_log_to 'a  b/app_today.log' ../app.sh 'LOG_DIR="../a  b"'
  __assert_log_to 'cwd/app_today.log' ../app.sh 'LOG_DIR='
}

@test "log.to : / を含むファイル名は LOG_DIR を使わずそのまま使う" {
  __assert_log_to 'cwd/x.log' ../app.sh 'LOG_DIR=../logs; LOG_FILE=./x.log'
  __assert_log_to 'cwd/x.log' ../app.sh 'LOG_DIR=../logs' ./x.log
  __assert_log_to 'cwd/x.log' ../app.sh 'LOG_DIR=' ./x.log
  __assert_log_to 'logs/x.log' ../app.sh 'LOG_DIR=../logs' x.log
}

@test "log.to : 省略時のファイル名にスクリプト名を使う" {
  __assert_log_to 'cwd/app_today.log' '../a  b/app.sh' ''
  __assert_log_to 'cwd/noext_today.log' ../noext ''
}
