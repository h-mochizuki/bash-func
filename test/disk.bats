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

@test "disk.usage : existing path" {
  command -v df >/dev/null 2>&1 || skip "df is unavailable"
  run disk.usage "$TEST_DIR"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Filesystem"* ]]
}

@test "disk.usage : missing path" {
  run disk.usage "$TEST_DIR/not-found"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "disk.largest : returns largest file" {
  command -v du >/dev/null 2>&1 || skip "du is unavailable"
  command -v sort >/dev/null 2>&1 || skip "sort is unavailable"
  run disk.largest -n 3 "$TEST_DIR"
  [ "$status" -eq 0 ]
  [[ "$output" == *"$TEST_DIR/large.bin"* ]]
}

@test "disk.largest : invalid count" {
  run disk.largest -n 0 "$TEST_DIR"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "disk.inodes : existing path" {
  command -v df >/dev/null 2>&1 || skip "df is unavailable"
  run disk.inodes "$TEST_DIR"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Inodes"* ]]
}
