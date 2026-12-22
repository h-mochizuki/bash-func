#!/usr/bin/env bats
# =====================================
#           時間関係関数テスト
# =====================================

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
