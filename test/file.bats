#!/usr/bin/env bats
# =====================================
#             評価関数テスト
# =====================================

# BATS_TEST_TMPDIR が使えない旧版では実行しない
bats_require_minimum_version 1.7.0

setup() {
  load $BATS_TEST_DIRNAME/../lib/file
  EXECUTABLE_FILE="${BATS_TMPDIR}/execfile"
  echo "${EXECUTABLE_FILE}" > "${EXECUTABLE_FILE}"
  chmod +x "${EXECUTABLE_FILE}"
  NOTEXECUTABLE_FILE="${BATS_TMPDIR}/notexecfile"
  echo "${NOTEXECUTABLE_FILE}" > "${NOTEXECUTABLE_FILE}"
}

teardown() {
  if [ ! -z "${EXECUTABLE_FILE+x}" ];then
    rm -f "${EXECUTABLE_FILE}"
  fi
  if [ ! -z "${NOTEXECUTABLE_FILE+x}" ];then
    rm -f "${NOTEXECUTABLE_FILE}"
  fi
}

@test "file.executable : empty" {
  run file.executable
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
}

@test "file.executable : executable" {
  run file.executable "${EXECUTABLE_FILE}"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
}

@test "file.executable : not executable" {
  run file.executable "${NOTEXECUTABLE_FILE}"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
}

@test "file.isBelongedTo : empty" {
  run file.isBelongedTo
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "file.isBelongedTo : not found" {
  run file.isBelongedTo "hogehogepiyopiyo"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "file.isBelongedTo file.bats" {
  pushd "${BATS_TEST_DIRNAME}"
  run file.isBelongedTo "file.bats"
  popd
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "${BATS_TEST_DIRNAME}/file.bats" ]
}

@test "file.isBelongedTo $(basename ${BATS_TEST_DIRNAME})" {
  parent="$(basename ${BATS_TEST_DIRNAME})"
  run file.isBelongedTo "${parent}"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "${BATS_TEST_DIRNAME}" ]
}

@test "file.isSame : empty" {
  run file.isSame
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "file.isSame : 1 param only" {
  pushd "${BATS_TEST_DIRNAME}"
  run file.isSame "file.bats"
  popd
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "file.isSame : same file" {
  pushd "${BATS_TEST_DIRNAME}"
  run file.isSame "file.bats" "file.bats"
  popd
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "file.isSame : same dir" {
  run file.isSame "${BATS_TEST_DIRNAME}" "${BATS_TEST_DIRNAME}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "file.isSame : from file not found" {
  pushd "${BATS_TEST_DIRNAME}"
  run file.isSame "file1.bats" "file.bats"
  popd
  [ "$status" -eq 2 ]
  [ "${output}" == '' ]
}

@test "file.isSame : target file not found" {
  pushd "${BATS_TEST_DIRNAME}"
  run file.isSame "file.bats" "file2.bats"
  popd
  [ "$status" -eq 2 ]
  [ "${output}" == '' ]
}

@test "file.isSame : targetdirectory not found" {
  # 比較元と同じ内容のディレクトリで実行しても、存在しない比較先とは一致しない
  cd "${BATS_TEST_DIRNAME}"
  run file.isSame "${BATS_TEST_DIRNAME}" "${BATS_TEST_DIRNAME}hogehogepiyopiyo"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "file.isSame : targetdirectory not match" {
  mkdir "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  echo 1 > "${BATS_TEST_TMPDIR}/a/f"
  echo 2 > "${BATS_TEST_TMPDIR}/b/f"
  run file.isSame "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
}

@test "file.changedSince : 基準時刻より新しいファイルを返す" {
  local old="${BATS_TEST_TMPDIR}/old.txt"
  local new="${BATS_TEST_TMPDIR}/new.txt"
  echo old > "$old"
  echo new > "$new"
  touch -d '2020-01-01 00:00:00' "$old"
  touch -d '2021-01-01 00:00:00' "$new"

  run file.changedSince '2020-06-01 00:00:00' "$BATS_TEST_TMPDIR"
  [ "$status" -eq 0 ]
  [ "$output" = "$new" ]
}

@test "file.changedSince : UNIXタイムスタンプを使える" {
  local file="${BATS_TEST_TMPDIR}/timestamp.txt"
  echo timestamp > "$file"
  touch -d '2021-01-01 00:00:00' "$file"

  run file.changedSince 1577836800 "$file"
  [ "$status" -eq 0 ]
  [ "$output" = "$file" ]
}

@test "file.changedSince : 基準時刻未指定は失敗する" {
  run file.changedSince
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "file.duplicates : 重複ファイルを返す" {
  local first="${BATS_TEST_TMPDIR}/first file.txt"
  local second="${BATS_TEST_TMPDIR}/second file.txt"
  local unique="${BATS_TEST_TMPDIR}/unique.txt"
  echo duplicate > "$first"
  echo duplicate > "$second"
  echo unique > "$unique"

  run file.duplicates "$BATS_TEST_TMPDIR"
  [ "$status" -eq 0 ]
  [[ "$output" == *"$first"* ]]
  [[ "$output" == *"$second"* ]]
  [[ "$output" != *"$unique"* ]]
}

@test "file.duplicates : 重複がなければ空出力" {
  local first="${BATS_TEST_TMPDIR}/only-a.txt"
  local second="${BATS_TEST_TMPDIR}/only-b.txt"
  echo a > "$first"
  echo b > "$second"

  run file.duplicates "$first" "$second"
  [ "$status" -eq 0 ]
  [ "$output" = '' ]
}

@test "file.duplicates : 存在しない検索対象は失敗する" {
  run file.duplicates "${BATS_TEST_TMPDIR}/not-found"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "file.eval : empty" {
  run file.eval
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "file.eval : text" {
  run file.eval <<<'abcdefg'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'abcdefg' ]
}

@test "file.eval : variable" {
  VAR_TEST='12345'
  run file.eval <<<'${VAR_TEST}'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '12345' ]
}

@test "file.eval : script" {
  run file.eval <<<'$(echo "abcdefg")'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'abcdefg' ]
}

@test "file.eval : complex" {
  VAR_TEST='54321'
  run file.eval <<<'''\
12345
${VAR_TEST}

$(echo "abcdefg")
$(
  for i in 6 7 8 9 0; do
    echo -n "$i"
  done
)
'''
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == """\
12345
54321

abcdefg
67890""" ]
}

# ----------------
#  - を標準入力とみなす（Unix 互換）
# ----------------
@test "file.stream : - を標準入力として読む" {
  run file.stream - <<< 'pipe'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'pipe' ]
}

@test "file.stream : ファイルと - を指定順に連結する" {
  local f="${BATS_TEST_TMPDIR}/a.txt"
  echo 'file' > "$f"
  run file.stream "$f" - <<< 'pipe'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'file
pipe' ]
}

@test "file.stream : - とファイルを指定順に連結する" {
  local f="${BATS_TEST_TMPDIR}/a.txt"
  echo 'file' > "$f"
  run file.stream - "$f" <<< 'pipe'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'pipe
file' ]
}

@test "file.eval : - を標準入力として読む" {
  run file.eval - <<< '$((1 + 2))'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == '3' ]
}

@test "file.eachLine : ファイル未指定の場合は標準入力を読む" {
  run file.eachLine <<< 'a b
c'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'a b
c' ]
}

@test "file.eachLine : ファイルと - を指定順に連結する" {
  local f="${BATS_TEST_TMPDIR}/a.txt"
  echo 'file' > "$f"
  run file.eachLine "$f" - <<< 'pipe'
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'file
pipe' ]
}

@test "file.eachLine : 空白を含むファイル名" {
  local f="${BATS_TEST_TMPDIR}/a b.txt"
  echo 'file' > "$f"
  run file.eachLine "$f"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == 'file' ]
}

@test "file.duplicates : 3件以上の重複でも各ファイルを1回だけ返す" {
  local n
  for n in a1 a2 a3 a4; do echo a > "${BATS_TEST_TMPDIR}/$n"; done
  for n in b1 b2; do echo b > "${BATS_TEST_TMPDIR}/$n"; done
  cd "$BATS_TEST_TMPDIR"
  run file.duplicates a1 b1 a2 a3 b2 a4
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == $'a1\na2\na3\na4\nb1\nb2' ]
}

@test "file.size : サイズと絶対パスを返す" {
  local dir="${BATS_TEST_TMPDIR}/a  b"
  mkdir "$dir"
  printf '12345' > "${dir}/c  d.txt"
  run file.size "${dir}/c  d.txt"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == $'5\t'"${dir}/c  d.txt" ]
  run file.size "$dir"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [[ "${output}" =~ ^[0-9]+$'\t'"${dir}/"$ ]]
}

@test "file.size : 存在しないファイルがあれば 1 を返す" {
  local f="${BATS_TEST_TMPDIR}/a.txt"
  printf '12345' > "$f"
  run file.size "${BATS_TEST_TMPDIR}/not-found"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
  # 存在するファイルの結果は返す
  run file.size "${BATS_TEST_TMPDIR}/not-found" "$f"
  [ "$status" -eq 1 ]
  [ "${output}" == $'5\t'"$f" ]
}

@test "file.absolutePath : 絶対パスを返す" {
  mkdir "${BATS_TEST_TMPDIR}/a  b"
  touch "${BATS_TEST_TMPDIR}/a  b/c.txt"
  ln -s 'a  b/c.txt' "${BATS_TEST_TMPDIR}/link"
  cd "$BATS_TEST_TMPDIR"
  local real="$(pwd -P)"
  run file.absolutePath 'a  b/c.txt'
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "${real}/a  b/c.txt" ]
  run file.absolutePath link
  [ "${output}" == "${real}/a  b/c.txt" ]
}

@test "file.absolutePath : 存在しないパスがあれば 1 を返す" {
  local real="$(cd "$BATS_TEST_TMPDIR"; pwd -P)"
  touch "${real}/a.txt"
  run file.absolutePath "${real}/not-found"
  echo "output: ${output}"
  [ "$status" -eq 1 ]
  [ "${output}" == '' ]
  run file.absolutePath "${real}/not-found" "${real}/a.txt"
  [ "$status" -eq 1 ]
  [ "${output}" == "${real}/a.txt" ]
}

@test "file.isSame : 内容が違うファイルは一致しない" {
  echo 1 > "${BATS_TEST_TMPDIR}/a"
  echo 2 > "${BATS_TEST_TMPDIR}/b"
  run file.isSame "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  [ "$status" -eq 1 ]
}

@test "file.isSame : 片方にだけファイルがあれば一致しない" {
  cd "$BATS_TEST_TMPDIR"
  mkdir 'a  b' c
  echo 1 | tee 'a  b/f  1' > 'c/f  1'
  run file.isSame 'a  b' c
  [ "$status" -eq 0 ]
  echo 2 > c/extra
  run file.isSame 'a  b' c
  [ "$status" -eq 1 ]
  run file.isSame c 'a  b'
  [ "$status" -eq 1 ]
}

@test "file.isSame : 空のディレクトリ同士は一致する" {
  mkdir "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  run file.isSame "${BATS_TEST_TMPDIR}/a" "${BATS_TEST_TMPDIR}/b"
  [ "$status" -eq 0 ]
  [ "${output}" == '' ]
}

@test "file.isSame : 呼び出し元の trap を変更しない" {
  run bash -c "source '${BATS_TEST_DIRNAME}/../lib/file'; trap 'echo bye' EXIT TERM; file.isSame '${BATS_TEST_DIRNAME}' '${BATS_TEST_DIRNAME}'; trap -p"
  [ "$status" -eq 0 ]
  [ "${output}" == "trap -- 'echo bye' EXIT
trap -- 'echo bye' SIGTERM
bye" ]
}

@test "file.isBelongedTo : 空白を含むディレクトリから親を遡って探す" {
  mkdir -p "${BATS_TEST_TMPDIR}/a  b/c d"
  touch "${BATS_TEST_TMPDIR}/a  b/target-file"
  run timeout 10 bash -c "source '${BATS_TEST_DIRNAME}/../lib/file'; cd '${BATS_TEST_TMPDIR}/a  b/c d'; file.isBelongedTo target-file; echo \"rc:\$?\"; file.isBelongedTo not-found-file-zz; echo \"rc:\$?\""
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "${BATS_TEST_TMPDIR}/a  b/target-file
rc:0
rc:1" ]
}

@test "file.changedSince : 基準時刻ちょうどのファイルを含める" {
  touch -d @1600000000 "${BATS_TEST_TMPDIR}/equal"
  touch -d @1599999999.9 "${BATS_TEST_TMPDIR}/old"
  run file.changedSince 1600000000 "$BATS_TEST_TMPDIR"
  [ "$status" -eq 0 ]
  [ "${output}" == "${BATS_TEST_TMPDIR}/equal" ]
  run file.changedSince 1600000000 "${BATS_TEST_TMPDIR}/equal" "${BATS_TEST_TMPDIR}/old"
  [ "$status" -eq 0 ]
  [ "${output}" == "${BATS_TEST_TMPDIR}/equal" ]
}

@test "dir.tree : 空白を含むパスを表示する" {
  mkdir -p "${BATS_TEST_TMPDIR}/a  b/c"
  run dir.tree "${BATS_TEST_TMPDIR}/a  b"
  [ "$status" -eq 0 ]
  [ "${lines[0]}" == "${BATS_TEST_TMPDIR}/a  b" ]
  [ "${lines[1]}" == '|- c' ]
}
