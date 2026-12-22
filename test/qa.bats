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

@test "qa.password : 入力をマスクして表示する" {
  run qa.password password_test <<<'secret'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'password_test: ******' ]
}

@test "qa.password : 前後の空白とバックスラッシュを保持する" {
  qa.password password_test <<<' se\cret '
  [ "$password_test" == ' se\cret ' ]
}

@test "qa.password : バックスペースで1文字消す" {
  tput() { :; }
  qa.password password_test <<<$'secx\x7fret'
  [ "$password_test" == 'secret' ]
}

@test "qa.password : 空の状態のバックスペースは無視する" {
  tput() { echo -n '<tput>'; }
  export -f tput
  run timeout 10 bash -c "source '${BATS_TEST_DIRNAME}/../lib/qa'; qa.password p <<<\$'\x7fab'; echo \"[\$p]\""
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == $'p: **\n[ab]' ]
}

@test "qa.yn : 指定した質問文を表示する" {
  # read -p は端末でないと質問文を表示しないため、疑似端末で実行する
  script -qec true /dev/null >/dev/null 2>&1 </dev/null || skip "疑似端末を使えないのでテストをスキップします"
  run script -qec "bash -c 'source \"${BATS_TEST_DIRNAME}/../lib/qa\"; qa.yn \"Continue?\"'" /dev/null <<<'y'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" == *'Continue?[y/N]: '* ]]
}

# メニューは標準エラー出力に表示されるため、標準出力の選択結果だけを検証する
# param1 入力するキー
# param2+ 実行する関数と引数
__choose() {
  local keys="$1";shift
  "$@" 2>/dev/null <<<"$keys"
}

# param1 期待する選択結果
# param2+ __choose の引数
__assert_choice() {
  local expected="$1";shift
  run __choose "$@"
  echo "args: ${*@Q}"
  echo "status: ${status} output: ${output} expected: ${expected}"
  [ "$status" -eq 0 ]
  [ "${output}" == "${expected}" ]
}

@test "qa.checkbox : 選択済みの指定を文言または番号で返す" {
  __assert_choice 'apple cherry' $'\n' qa.checkbox -i 0,2 apple banana cherry
  __assert_choice '0 2' $'\n' qa.checkbox -n -i 0,2 apple banana cherry
  __assert_choice '' $'\n' qa.checkbox apple banana cherry
}

@test "qa.checkbox -o / qa.radio : 選択済みの指定は後勝ちでひとつだけ返す" {
  __assert_choice 'banana' $'\n' qa.checkbox -o -i 0,1 apple banana cherry
  __assert_choice '1' $'\n' qa.checkbox -o -n -i 0,1 apple banana cherry
  __assert_choice 'banana' $'\n' qa.radio -i 0,1 apple banana cherry
  __assert_choice '1' $'\n' qa.radio -n -i 0,1 apple banana cherry
}

@test "qa.checkbox : 矢印キーで移動し、スペースで選択・解除する" {
  __assert_choice 'apple' $' \n' qa.checkbox apple banana cherry
  __assert_choice 'banana' $'\e[B \n' qa.checkbox apple banana cherry
  __assert_choice 'apple banana' $' \e[B \n' qa.checkbox apple banana cherry
  __assert_choice 'banana' $'\e[B\e[B\e[A \n' qa.checkbox apple banana cherry
  __assert_choice '' $'  \n' qa.checkbox apple banana cherry
  __assert_choice 'cherry' $' \n' qa.checkbox -i 0,2 apple banana cherry
}

@test "qa.checkbox : 端で反対側に移動する" {
  __assert_choice 'cherry' $'\e[A \n' qa.checkbox apple banana cherry
  __assert_choice 'apple' $'\e[B\e[B\e[B \n' qa.checkbox apple banana cherry
}

@test "qa.radio : 選び直すと前の選択を解除する" {
  __assert_choice 'banana' $' \e[B \n' qa.radio apple banana cherry
}

@test "qa.checkbox : 確認で n を入力すると選択を続ける" {
  __assert_choice 'apple banana' $' \nn\n\e[B \ny' qa.checkbox apple banana cherry
}
