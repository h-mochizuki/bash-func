#!/usr/bin/env bats
# =====================================
#         ライブラリ読み込みテスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  # 空白を含むパスでも読み込めることを兼ねて確認する
  ROOT="${BATS_TEST_TMPDIR}/a  b"
  mkdir "$ROOT"
  cp -r "${BATS_TEST_DIRNAME}/../bash-func.sh" "${BATS_TEST_DIRNAME}/../lib" "$ROOT"
}

@test "bash-func.sh : すべてのライブラリを読み込む" {
  run bash -c 'source "$0/bash-func.sh"; echo "rc:$?"
    for f in arr.join assert.exec disk.usage file.size log.info net.ports num.max proc.search qa.yn ref str.trim sub.new time.elapsed try yml.toEnv; do
      [ "$(type -t "$f")" == function ] || echo "undefined: $f"
    done
    ref arr.join | head -1' "$ROOT"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == $'rc:0\narr.join() {' ]
}

@test "bash-func.sh : 一部の読み込みに失敗したら名前を表示してエラーを返す" {
  echo 'if' > "$ROOT/lib/arr"
  run bash -c 'source "$0/bash-func.sh" 2>&1; echo "rc:$?"; type -t yml.toEnv' "$ROOT"
  echo "output: ${output}"
  [[ "${output}" == *'読み込みに失敗しました: arr'* ]]
  [[ "${output}" == *$'rc:1\nfunction' ]]
}

@test "bash-func.sh : lib がなければエラーを返す" {
  mv "$ROOT/lib" "$ROOT/moved"
  run bash -c 'source "$0/bash-func.sh"; echo "rc:$?"' "$ROOT"
  [[ "${output}" == *'読み込みに失敗しました'* ]]
  [[ "${output}" == *'rc:1' ]]
}
