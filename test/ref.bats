#!/usr/bin/env bats

setup() {
  load "$BATS_TEST_DIRNAME/../lib/ref"
}

@test "ref with no arguments should print usage and return 1" {
  run ref
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [[ "${output}" =~ "usage: ref" ]]
}

@test "ref should display its own definition" {
  run ref ref
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" =~ "ref() {" ]]
  [[ "${output}" =~ "}" ]]
}

@test "ref should display definition of a sourced function (e.g., arr.join)" {
  # To test this, we need to load lib/arr first
  load "$BATS_TEST_DIRNAME/../lib/arr"
  run ref arr.join
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" =~ "arr.join() {" ]]
  [[ "${output}" =~ "}" ]]
}

@test "ref should display type for a built-in command (e.g., echo)" {
  run ref echo
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" =~ "echo is a shell builtin" ]]
}

@test "ref should display type for an external command (e.g., ls)" {
  run ref ls
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" =~ "ls is" ]] # Output might vary, e.g., "ls is /bin/ls"
}

@test "ref should display type for a non-existent command" {
  run ref non_existent_command_123
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ] # `type` command returns 1 for not found
  [[ "${output}" =~ "not found" ]]
}

@test "ref -l should list functions with summaries" {
  run ref -l proc
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"proc.search"* ]]
  [[ "$output" == *"プロセス名またはコマンドラインからプロセスを検索します"* ]]
  [[ "$output" == *"proc.tree"* ]]
  [[ "$output" == *"proc.openFiles"* ]]
}

@test "ref --list should list disk functions" {
  run ref --list disk
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"disk.usage"* ]]
  [[ "$output" == *"disk.largest"* ]]
  [[ "$output" == *"disk.inodes"* ]]
}

@test "ref list should list network functions" {
  run ref list net
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"net.ports"* ]]
  [[ "$output" == *"net.connections"* ]]
}

@test "ref -l should reject an unknown category" {
  run ref -l unknown-category
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "ref.list should list all functions" {
  run ref.list
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ref.list"* ]]
  [[ "$output" == *"file.size"* ]]
  [[ "$output" == *"proc.search"* ]]
}

@test "ref.list should hide internal functions by default" {
  run ref.list yml
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" != *"__yml"* ]]
}

@test "ref.list --all should include internal functions" {
  run ref.list --all yml
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"__yml.stream"* ]]
  [[ "$output" == *"__yml.parse"* ]]
}

@test "ref -l --all should include internal functions" {
  run ref -l --all yml
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"__yml.stream"* ]]
  [[ "$output" == *"__yml.parse"* ]]
}

@test "ref.list -a should include internal functions" {
  run ref.list -a yml
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"__yml.stream"* ]]
}
@test "ref は名前が前方一致する別の関数を表示しない" {
  run ref ref
  [ "$status" -eq 0 ]
  [ "${lines[0]}" == 'ref() {' ]
  [[ "${output}" != *'ref.list() {'* ]]
  run ref ref.list
  [ "${lines[0]}" == 'ref.list() {' ]
  [[ "${output}" != *$'\nref() {'* ]]
  # 別ファイルの関数にも前方一致しない
  load "$BATS_TEST_DIRNAME/../lib/arr"
  arr.jo() { :; }
  run ref arr.jo
  [[ "${output}" != *'arr.join() {'* ]]
}

@test "ref は ( ) で定義された関数も最後まで表示する" {
  load "$BATS_TEST_DIRNAME/../lib/str"
  run ref str.hr
  [ "$status" -eq 0 ]
  [ "${lines[0]}" == 'str.hr() (' ]
  [ "${lines[-1]}" == ')' ]
  [[ "${output}" != *'str.bold'* ]]
}
