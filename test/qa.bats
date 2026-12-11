#!/usr/bin/env bats
# =====================================
#             質問関数テスト
# =====================================

setup() {
  load $BATS_TEST_DIRNAME/../lib/qa
}

@test "qa.yn : empty" {
  run qa.yn <<<''
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "qa.yn : y" {
  run qa.yn <<<'y'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "qa.yn : yes" {
  run qa.yn <<<'yes'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "qa.yn : Yes" {
  run qa.yn <<<'Yes'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  run qa.yn <<<'y'
  [ "${output}" == '' ]
}

@test "qa.yn : n" {
  run qa.yn <<<'n'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "qa.yn : other" {
  run qa.yn <<<'other'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "qa.yn : custom question" {
  run qa.yn "Continue?" <<<'y'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "qa.checkbox : empty" {
  run qa.checkbox
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "qa.checkbox : simple" {
  run qa.checkbox 1 2 <<<"

"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  diff <(echo "$output") <(echo -e '移動:[↑]or[↓], 選択:[SPACE], 決定:[ENTER]
\e[36m>\e[m [ ] 1
  [ ] 2

selected: ')
}

@test "qa.checkbox : initial selections and indices" {
  run qa.checkbox -n -i 0,1 1 2 <<<$'\n\n'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"0 1"* ]]
}

@test "qa.checkbox : single selection" {
  run qa.checkbox -o -n -i 1 1 2 <<<$'\n\n'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"1"* ]]
}

@test "qa.radio : text result" {
  run qa.radio -i 1 1 2 <<<$'\n\n'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"2"* ]]
}

@test "qa.radio : index result" {
  run qa.radio -n -i 1 1 2 <<<$'\n\n'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"1"* ]]
}

@test "qa.password : empty" {
  run qa.password
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == 'variable-name is required!' ]
}

@test "qa.password : novalue" {
  run qa.password "password_test" <<<''
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'password_test: ' ]
}

@test "qa.password : sets variable" {
  qa.password password_test <<<'secret'
  [ "$password_test" == 'secret' ]
}
