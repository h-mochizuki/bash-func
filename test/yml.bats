#!/usr/bin/env bats
# =====================================
#        YAMLファイル変換関数テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  load $BATS_TEST_DIRNAME/../lib/yml
}

@test "yml.toEnv : empty" {
  run yml.toEnv
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "yml.toEnv : line comment" {
  run yml.toEnv <<EOS
# hoge
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "yml.toEnv : simple comment" {
  run yml.toEnv <<EOS
hoge: # hoge
  piyo: piyo # piyo
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'hoge_piyo="piyo"' ]
}

@test "yml.toEnv : quoted string and comment" {
  run yml.toEnv <<EOS
hoge: # hoge
  piyo: "piyo" # piyo
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'hoge_piyo="piyo"' ]
}

@test "yml.toEnv : many comments" {
  run yml.toEnv <<EOS
hoge: # hoge
  piyo: "piyo # piyo" # piyo # piyo
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'hoge_piyo="piyo # piyo"' ]
}

@test "yml.toEnv : only key" {
  run yml.toEnv <<EOS
key:
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "yml.toEnv : simple value" {
  run yml.toEnv <<EOS
key: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key="value"' ]
}

@test "yml.toEnv : dot key" {
  run yml.toEnv <<EOS
key.1: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key_1="value"' ]
}

@test "yml.toEnv : hyphen key" {
  run yml.toEnv <<EOS
key-1: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key_1="value"' ]
}

@test "yml.toEnv : quoted value" {
  run yml.toEnv <<EOS
key: "value"
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key="value"' ]
}

@test "yml.toEnv : multi line" {
  run yml.toEnv <<EOS
key1: value1
key2: value2
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''key1="value1"
key2="value2"''' ]
}

@test "yml.toEnv : associative array" {
  run yml.toEnv <<EOS
parent:
  key1: value1
  key2: value2
  key3:
    value3: OK!!
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''parent_key1="value1"
parent_key2="value2"
parent_key3_value3="OK!!"''' ]
}

@test "yml.toEnv : simple array" {
  run yml.toEnv <<EOS
children:
  - Wendy
  - Jhon
  - Michael
neverland:
  children:
    - Peter Pan
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''children[0]="Wendy"
children[1]="Jhon"
children[2]="Michael"
neverland_children[0]="Peter Pan"''' ]
}

@test "yml.toEnv : nested array" {
  run yml.toEnv <<EOS
Children:
  - London:
    - Wendy
    - Jhon
    - Michael
  - Neverland:
    - Peter Pan
Pirates:
  - Neverland:
    - Captain Hook
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''Children[0]_London[0]="Wendy"
Children[0]_London[1]="Jhon"
Children[0]_London[2]="Michael"
Children[1]_Neverland[0]="Peter Pan"
Pirates[0]_Neverland[0]="Captain Hook"''' ]
}

@test "yml.toEnv : complex array" {
  run yml.toEnv <<EOS
Member:
  - name: Sato
    age: 20
    favalid:
      - Beer
  - name: Suzuki
    age: 25
    favalid:
      - Wine
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''Member[0]_name="Sato"
Member[0]_age="20"
Member[0]_favalid[0]="Beer"
Member[1]_name="Suzuki"
Member[1]_age="25"
Member[1]_favalid[0]="Wine"''' ]
}

@test "yml.toProperties : empty" {
  run yml.toProperties
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "yml.toProperties : simple value" {
  run yml.toProperties <<EOS
key: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key=value' ]
}

@test "yml.toProperties : dot key" {
  run yml.toProperties <<EOS
key.1: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key.1=value' ]
}

@test "yml.toProperties : complex array" {
  run yml.toProperties <<EOS
Member:
  - name: Sato
    age: 20
    favorite:
      - Sake
      - Beer
  - name: Suzuki
    age: 25
    favorite:
      - Wine
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''Member.0.name=Sato
Member.0.age=20
Member.0.favorite.0=Sake
Member.0.favorite.1=Beer
Member.1.name=Suzuki
Member.1.age=25
Member.1.favorite.0=Wine''' ]
}

@test "yml.grep : empty" {
  run yml.grep
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "yml.grep : list" {
  run yml.grep name <<EOS
Member:
  - name: Sato
    age: 20
    favorite:
      - Sake
      - Beer
  - name: Suzuki
    age: 25
    favorite:
      - Wine
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '''Member.0.name=Sato
Member.1.name=Suzuki''' ]
}

@test "yml.toEnv -p : 入力ストリームに接頭語を付ける" {
  run yml.toEnv -p 'APP_' <<EOS
key: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'APP_key="value"' ]
}

@test "yml.toEnv -p : 入力ファイルに接頭語を付ける" {
  local f="${BATS_TEST_TMPDIR}/test.yml"
  echo 'key: value' > "$f"
  run yml.toEnv -p 'APP_' "$f"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'APP_key="value"' ]
}

@test "yml.toEnv : 入力ファイルと入力ストリームの両方がある場合は入力ファイルを優先する" {
  local f="${BATS_TEST_TMPDIR}/test.yml"
  echo 'key: file' > "$f"
  run bash -c "source '$BATS_TEST_DIRNAME/../lib/yml'; echo 'key: pipe' | yml.toEnv '$f'"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key="file"' ]
}

@test "yml.toProperties -p : 入力ファイルに接頭語を付ける" {
  local f="${BATS_TEST_TMPDIR}/test.yml"
  echo 'key: value' > "$f"
  run yml.toProperties -p 'app.' "$f"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'app.key=value' ]
}

@test "yml.grep -f : 入力ファイルを grep オプション付きで検索する" {
  local f="${BATS_TEST_TMPDIR}/test.yml"
  printf 'Name: Sato\nage: 20\n' > "$f"
  run yml.grep -f "$f" -i 'name'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'Name=Sato' ]
}

@test "yml.toEnv : - を標準入力として読む" {
  run yml.toEnv -p 'APP_' - <<EOS
key: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'APP_key="value"' ]
}

@test "yml.toProperties : - を標準入力として読む" {
  run yml.toProperties - <<EOS
key: value
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'key=value' ]
}

@test "yml.grep -f : - を標準入力として読む" {
  run yml.grep -f - 'name' <<EOS
name: Sato
age: 20
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'name=Sato' ]
}

@test "yml.toEnv : ファイルと - を指定順に連結する" {
  local f="${BATS_TEST_TMPDIR}/a.yml"
  echo 'a: file' > "$f"
  run yml.toEnv "$f" - <<EOS
b: pipe
EOS
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'a="file"
b="pipe"' ]
}

@test "yml.grep -f : 値がなければエラー" {
  run timeout 10 bash -c "source '${BATS_TEST_DIRNAME}/../lib/yml'; yml.grep -f"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [[ "${output}" == *'-f'* ]]
}

@test "yml.grep -f : 複数指定で連結して検索する" {
  printf 'name: Sato\n' > "${BATS_TEST_TMPDIR}/a.yml"
  printf 'name: Suzuki\n' > "${BATS_TEST_TMPDIR}/b.yml"
  run yml.grep -f "${BATS_TEST_TMPDIR}/a.yml" -f "${BATS_TEST_TMPDIR}/b.yml" 'name'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == $'name=Sato\nname=Suzuki' ]
}

@test "yml.toEnv : 値の長さや空白によらず行末コメントを除く" {
  run yml.toEnv <<'EOS'
a: x # memo
b: xy # memo
c: abc # memo
d: ab cd e  # memo # memo
e: a#b # memo
f: http://example.com/#top
g: "a # b"
EOS
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'a="x"
b="xy"
c="abc"
d="ab cd e"
e="a#b"
f="http://example.com/#top"
g="a # b"' ]
}

@test "yml.toEnv : 配列の行末コメントを除く" {
  run yml.toEnv <<'EOS'
list:
  - abc # memo
  - ab cd # memo
  - "a # b" # memo
  - "a # b"
  - a#b
Member: # memo
  - name: Sato # memo
    age: 20 # memo
  - name: "Su # zuki" # memo
    age: 25
  - detail: # memo
      age: 30
EOS
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'list[0]="abc"
list[1]="ab cd"
list[2]="a # b"
list[3]="a # b"
list[4]="a#b"
Member[0]_name="Sato"
Member[0]_age="20"
Member[1]_name="Su # zuki"
Member[1]_age="25"
Member[2]_detail_age="30"' ]
}

@test "yml.toEnv : eval しても値を実行・展開しない" {
  local yml='a: say "hi" x
b: $(touch ran)`touch ran`
c: $HOME
d: C:\new\
e:
  - $(touch ran)'
  cd "$BATS_TEST_TMPDIR"
  run yml.toEnv <<< "$yml"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  eval "$output"
  [ ! -e ran ]
  [ "$a" == 'say "hi" x' ]
  [ "$b" == '$(touch ran)`touch ran`' ]
  [ "$c" == '$HOME' ]
  [ "$d" == 'C:\new\' ]
  [ "${e[0]}" == '$(touch ran)' ]
  # properties 形式ではエスケープしない
  run yml.toProperties <<< 'c: "$HOME"'
  [ "${output}" == 'c=$HOME' ]
}
