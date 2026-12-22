#!/usr/bin/env bats
# =====================================
#             ディスク調査テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  load $BATS_TEST_DIRNAME/../lib/disk
  TEST_DIR="${BATS_TEST_TMPDIR}/disk-test"
  mkdir -p "$TEST_DIR"
  echo "small" > "$TEST_DIR/small.txt"
  head -c 4096 /dev/zero > "$TEST_DIR/large.bin"
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "disk.usage : missing path" {
  run disk.usage "$TEST_DIR/not-found"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "disk.largest : invalid count" {
  run disk.largest -n 0 "$TEST_DIR"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "disk.usage / disk.inodes : 指定したパスの情報を表示する" {
  # 環境に依存しないよう、受け取った引数を表示する代役を使う
  df() { echo "df $*"; }
  run disk.usage "$TEST_DIR"
  [ "$status" -eq 0 ]
  [ "$output" == "df -hP -- $TEST_DIR" ]
  run disk.usage
  [ "$output" == 'df -hP -- .' ]
  run disk.inodes "$TEST_DIR"
  [ "$status" -eq 0 ]
  [ "$output" == "df -iP -- $TEST_DIR" ]
  run disk.inodes
  [ "$output" == 'df -iP -- .' ]
}

@test "disk.usage / disk.inodes : 実際の df で見出しと1件を表示する" {
  command -v df >/dev/null 2>&1 || skip "df is unavailable"
  run disk.usage "$TEST_DIR"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  run disk.inodes "$TEST_DIR"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
}

@test "disk.inodes : missing path" {
  run disk.inodes "$TEST_DIR/not-found"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "disk.largest : 数値として大きい順に指定件数だけ返す" {
  # 文字列として並べると 900 が 4096 より先になる
  head -c 900 /dev/zero > "$TEST_DIR/middle.bin"
  run disk.largest -n 3 "$TEST_DIR"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 3 ]
  # 先頭は合計を持つディレクトリ自身
  [[ "${lines[0]}" == *$'\t'"$TEST_DIR" ]]
  [ "${lines[1]}" == $'4096\t'"$TEST_DIR/large.bin" ]
  [ "${lines[2]}" == $'900\t'"$TEST_DIR/middle.bin" ]
}

@test "disk.largest : 件数を省略すると10件返す" {
  local i
  for i in {1..12}; do echo "$i" > "$TEST_DIR/f$i"; done
  run disk.largest "$TEST_DIR"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 10 ]
}

@test "disk.largest : missing path" {
  run disk.largest "$TEST_DIR/not-found"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}
