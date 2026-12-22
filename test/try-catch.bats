#!/usr/bin/env bats
# =====================================
#              例外関数テスト
# =====================================

# 実際の利用に近づけるため、別プロセスで実行する
__run_script() {
  run bash -c "source '${BATS_TEST_DIRNAME}/../lib/try-catch'; LOG_FORMAT='[%level]%msg%eol'; $1"
  echo "status: ${status}"
  echo "output: ${output}"
}

@test "catch : 例外がなければ catch 句を実行しない" {
  __run_script 'try
( echo body )
catch || echo caught
echo "cd:$EXCEPTION_CD"'
  [ "$status" -eq 0 ]
  [ "${output}" == $'body\ncd:0' ]
}

@test "throw : 終了コードとメッセージを catch 句に届ける" {
  __run_script 'try
( throw 100 "message"; echo after )
catch || echo "caught:$EXCEPTION_CD"'
  [ "$status" -eq 0 ]
  [ "${output}" == $'[ERROR]message\ncaught:100' ]
}

@test "throw : 終了コードが 0 なら処理を続ける" {
  __run_script '( throw 0; echo after )'
  [ "${output}" == 'after' ]
}

@test "catch : set -e が有効だった場合は元に戻す" {
  __run_script 'set -e
try
( throw 5 )
catch || echo "caught:$EXCEPTION_CD"
false
echo after'
  [ "$status" -eq 1 ]
  [ "${output}" == 'caught:5' ]
}

@test "catch : set -e が無効だった場合は無効のままにする" {
  __run_script 'try
( throw 5 )
catch || echo "caught:$EXCEPTION_CD"
false
echo after'
  [ "$status" -eq 0 ]
  [ "${output}" == $'caught:5\nafter' ]
}

@test "trycatch.example : 想定外の例外は再送出する" {
  local script="${BATS_TEST_TMPDIR}/example.sh"
  __run_script 'trycatch.example'
  # 想定外の例外を起こし、catch 句の後に到達しないことを確認する
  sed -e 's/\[ someErrorCondition \] .*/exit 7/' <<< "${output}" > "$script"
  echo 'echo reached' >> "$script"
  run bash "$script"
  echo "output: ${output}"
  [ "$status" -eq 7 ]
  [[ "${output}" != *'reached'* ]]
}

@test "throwErrors / ignoreErrors : エラー時に終了するかを切り替える" {
  __run_script 'throwErrors; false; echo after'
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
  __run_script 'throwErrors; ignoreErrors; false; echo after'
  [ "$status" -eq 0 ]
  [ "${output}" == 'after' ]
}
