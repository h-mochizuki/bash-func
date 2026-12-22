#!/usr/bin/env bats
# =====================================
#           時間関係関数テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  # テスト対象モジュールの読込み
  load $BATS_TEST_DIRNAME/../lib/time
  ELAPSED_FORMAT='[elapsed %-S sec]'
}

@test "time.elapsed : empty -> [elapsed 0 sec]" {
  run time.elapsed
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 0 sec]' ]
}

@test "time.elapsed : true -> [elapsed 0 sec]" {
  run time.elapsed true
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 0 sec]' ]
}

@test "time.elapsed : false -> [elapsed 0 sec]" {
  run time.elapsed false
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '[elapsed 0 sec]' ]
}

@test "time.elapsed : sleep 2s -> [elapsed 2 sec]" {
  run time.elapsed sleep 2s
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 2 sec]' ]
}

@test "time.elapsed : echo -n 'piyo' -> [elapsed 0 sec]" {
  run time.elapsed echo -n 'piyo'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'piyo[elapsed 0 sec]' ]
}

@test "time.diffTimestamp : 0 ~ 0 -> 0s" {
  run time.diffTimestamp 0 0
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '0s' ]
}

@test "time.diffTimestamp : 0 ~ 10 -> 10s" {
  run time.diffTimestamp 0 10
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '10s' ]
}

@test "time.diffTimestamp : 10 ~ 0 -> 10s" {
  run time.diffTimestamp 10 0
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '10s' ]
}

@test "time.sec2Date" {
  TEST_TIMESTAMP=$(date +%s)
  TEST_DATE_FORMAT='%Y-%m-%d %H:%M:%S'
  TEST_DATE=$(date -d @${TEST_TIMESTAMP} +"${TEST_DATE_FORMAT}")

  run time.sec2Date "${TEST_TIMESTAMP}" "${TEST_DATE_FORMAT}"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "$TEST_DATE" ]
}

@test "time.millis2Date" {
  TEST_TIMESTAMP=$(date +%s.%3N)
  TEST_DATE_FORMAT='%Y-%m-%d %H:%M:%S'
  TEST_DATE=$(date -d @${TEST_TIMESTAMP} +"${TEST_DATE_FORMAT}")

  run time.millis2Date "${TEST_TIMESTAMP/./}" "${TEST_DATE_FORMAT}"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "$TEST_DATE" ]
}

@test "time.nanos2Date" {
  TEST_TIMESTAMP=$(date +%s.%N)
  TEST_DATE_FORMAT='%Y-%m-%d %H:%M:%S'
  TEST_DATE=$(date -d @${TEST_TIMESTAMP} +"${TEST_DATE_FORMAT}")

  run time.nanos2Date "${TEST_TIMESTAMP/./}" "${TEST_DATE_FORMAT}"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "$TEST_DATE" ]
}

@test "time.timeout : in time " {
  run time.timeout 1s bash -c 'echo "hoge"'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'hoge' ]
}

@test "time.timeout : out of time " {
  run time.timeout 1s bash -c 'sleep 3s; echo "hoge"'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 124 ]
  [ "${output}" == '' ]
}

@test "time.delay : empty" {
  run time.delay
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "time.delay : not number" {
  run time.delay "aa"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" =~ "sleep" ]]
}

@test "time.delay 1s" {
  run time.delay 1s
  sleep 1s
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "time.delay 1s : echo 'hoge'" {
  run time.delay 1s echo "hoge"
  sleep 2s
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'hoge' ]
}

@test "time.diffTimestamp : 同じ桁数でも開始と終了の順によらず差分を返す" {
  run time.diffTimestamp 9 5
  [ "$status" -eq 0 ]
  [ "${output}" == '4s' ]
  run time.diffTimestamp 5 9
  [ "${output}" == '4s' ]
  # 桁数と大小が一致しない場合
  run time.diffTimestamp 10 9.123 '%-S.%N'
  [ "${output}" == '0.877000000' ]
  # 浮動小数点数の精度を超える差
  run time.diffTimestamp 1700000000.000000002 1700000000.000000001 '%-S.%N'
  [ "${output}" == '0.000000001' ]
}

@test "time.diffTimestamp : 数値以外なら 1 を返し何も出力しない" {
  local args
  for args in 'abc 5' '5 abc' '1.2.3 5' '5' ''; do
    run time.diffTimestamp $args
    echo "args: ${args} status: ${status} output: ${output}"
    [ "$status" -eq 1 ]
    [ "${output}" == '' ]
  done
}

# 計測の前後で時計が指定ナノ秒だけ進んだように見せる
# param1 進める量（ナノ秒。負数で戻す）
__shift_clock() {
  CLOCK_SHIFT="$1"
  CLOCK_CALLED="${BATS_TEST_TMPDIR}/clock-called"
  rm -f "$CLOCK_CALLED"
  date() {
    if [[ "$1" != '+%s%N' ]];then
      command date "$@"
    elif [[ -e "$CLOCK_CALLED" ]];then
      echo $(( 1700000000000000000 + CLOCK_SHIFT ))
    else
      touch "$CLOCK_CALLED"
      echo 1700000000000000000
    fi
  }
}

@test "time.elapsed : 計測中に時計が変わっても影響されない" {
  [ -r /proc/uptime ] || skip "/proc/uptime がないのでテストをスキップします"
  __shift_clock 30000000000
  run time.elapsed true
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 0 sec]' ]
  __shift_clock -30000000000
  run time.elapsed false
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '[elapsed 0 sec]' ]
}

@test "time.elapsed : 時計が変わらなければナノ秒まで返す" {
  ELAPSED_FORMAT='%-S.%N'
  __time.uptime() { echo 100; }
  __shift_clock 12345678
  run time.elapsed true
  echo "output: ${output}"
  [ "${output}" == '0.012345678' ]
}

@test "time.elapsed : 起動からの経過時間を取得できなければ時計で計測する" {
  __time.uptime() { return 1; }
  __shift_clock 3000000000
  run time.elapsed true
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 3 sec]' ]
}

@test "time.diffTimestamp : 60秒以上の差を合計秒数で返す" {
  run time.diffTimestamp 0 60
  [ "$status" -eq 0 ]
  [ "${output}" == '60s' ]
  run time.diffTimestamp 70 0
  [ "${output}" == '70s' ]
  # 1日以上、および小数を含む場合（1秒未満は切り捨て）
  run time.diffTimestamp 1700000000 1700100000
  [ "${output}" == '100000s' ]
  run time.diffTimestamp 0.5 100.25
  [ "${output}" == '99s' ]
}

@test "time.diffTimestamp : 書式を指定した場合は時刻の形式で返す" {
  run time.diffTimestamp 0 3725.5 '%H:%M:%S.%3N'
  [ "$status" -eq 0 ]
  [ "${output}" == '01:02:05.500' ]
  run time.diffTimestamp 0 70 '%-Mm%-Ss'
  [ "${output}" == '1m10s' ]
  run time.diffTimestamp 0 70 '%s sec'
  [ "${output}" == '70 sec' ]
}

@test "time.elapsed : 既定の書式では60秒以上も合計秒数で返す" {
  # setup で上書きした書式を既定値に戻す
  source "$BATS_TEST_DIRNAME/../lib/time"
  __time.uptime() { return 1; }
  __shift_clock 125000000000
  run time.elapsed true
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 125 sec]' ]
}

@test "time.diffTimestamp : 小数点の片側を省略した値や負の値も扱う" {
  local args expected
  while read -r args expected; do
    run time.diffTimestamp ${args/,/ } '%s.%N'
    echo "args: ${args} status: ${status} output: ${output}"
    [ "$status" -eq 0 ]
    [ "${output}" == "${expected}" ]
  done <<'EOS'
0,.5 0.500000000
5.,7 2.000000000
-.5,.5 1.000000000
-5.,0 5.000000000
-5,3 8.000000000
-9,-5 4.000000000
-2.5,-1.25 1.250000000
EOS
}

@test "time.elapsed : 書式が空なら既定の形式で表示する" {
  ELAPSED_FORMAT=
  run time.elapsed true
  [ "$status" -eq 0 ]
  [ "${output}" == '[elapsed 0s]' ]
}

@test "time.currentTime* : 単位に応じた桁数で現在時刻を返す" {
  date() { command date -d @1700000000.123456789 "$@"; }
  run time.currentTimeSec
  [ "${output}" == '1700000000' ]
  run time.currentTimeMillis
  [ "${output}" == '1700000000123' ]
  run time.currentTimeNanos
  [ "${output}" == '1700000000123456789' ]
}
