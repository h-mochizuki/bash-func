#!/usr/bin/env bats
# =====================================
#        サブプロンプト関数テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  load $BATS_TEST_DIRNAME/../lib/sub
  mkdir -p "${BATS_TEST_TMPDIR}/a  b/c"
  cd "${BATS_TEST_TMPDIR}/a  b/c"
  # 対話シェルを起動せず、渡された設定ファイルの内容を表示する代役を使う
  mkdir "${BATS_TEST_TMPDIR}/bin"
  cat > "${BATS_TEST_TMPDIR}/bin/bash" <<'EOS'
#!/bin/sh
[ "$1" = '--init-file' ] && [ "$#" -eq 2 ] || exit 99
echo "$2" > "${BATS_TEST_TMPDIR}/used"
cat "$2"
exit 3
EOS
  chmod +x "${BATS_TEST_TMPDIR}/bin/bash"
  export BATS_TEST_TMPDIR
}

__run_with_stub() {
  PATH="${BATS_TEST_TMPDIR}/bin:$PATH" run "$@"
  echo "status: ${status}"
  echo "output: ${output}"
}

@test "sub.new : 親フォルダの設定ファイルを使う" {
  echo 'MY=1' > ../.subrc
  __run_with_stub sub.new
  [ "$status" -eq 3 ]
  [ "${output}" == 'MY=1' ]
}

@test "sub.new : 設定ファイルがなければ作成する" {
  __run_with_stub sub.new not-found-subrc
  [ "$status" -eq 3 ]
  [ -f not-found-subrc ]
  [[ "${output}" == *'created init-file:'* ]]
}

@test "sub.temp : 設定ファイルが見つかればそれを使い、削除しない" {
  echo 'MY=1' > ../.myrc
  __run_with_stub sub.temp .myrc
  [ "$status" -eq 3 ]
  [ "${output}" == 'MY=1' ]
  [ -f ../.myrc ]
}

@test "sub.temp : 設定ファイルがなければ一時ファイルを使い、終了後に削除する" {
  __run_with_stub sub.temp not-found-subrc
  [ "$status" -eq 3 ]
  [[ "${output}" == *'PS1='* ]]
  [ ! -e not-found-subrc ]
  [ ! -e "$(cat "${BATS_TEST_TMPDIR}/used")" ]
}

@test "sub.temp : 既定の設定ファイルでライブラリを読み込む" {
  __run_with_stub sub.temp not-found-subrc
  echo "${output}" > init
  run bash -c 'source ./init; type -t arr.join'
  [ "$status" -eq 0 ]
  [ "${output}" == 'function' ]
}
