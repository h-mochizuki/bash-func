#!/usr/bin/env bats
# =====================================
#             プロセス調査テスト
# =====================================

setup() {
  load $BATS_TEST_DIRNAME/../lib/proc
}

@test "proc.search : empty lists processes" {
  command -v ps >/dev/null 2>&1 || skip "ps is unavailable"
  run proc.search
  [ "$status" -eq 0 ]
  [ -n "$output" ]
}

@test "proc.search : searches command name or arguments" {
  command -v ps >/dev/null 2>&1 || skip "ps is unavailable"
  run proc.search "bash"
  [ "$status" -eq 0 ]
  [[ "$output" == *"bash"* ]]
}

@test "proc.search : no match returns failure" {
  command -v ps >/dev/null 2>&1 || skip "ps is unavailable"
  run proc.search "definitely-no-such-process-84ac7c48"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "proc.tree : current process" {
  command -v pstree >/dev/null 2>&1 || command -v ps >/dev/null 2>&1 || skip "process tree commands are unavailable"
  run proc.tree "$$"
  [ "$status" -eq 0 ]
  [ -n "$output" ]
}

@test "proc.tree : invalid PID" {
  run proc.tree "not-a-pid"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "proc.openFiles : unavailable target returns failure" {
  command -v lsof >/dev/null 2>&1 || skip "lsof is unavailable"
  run proc.openFiles "/definitely/not-found/84ac7c48"
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "proc.search : awk の種類によらず大文字と小文字を区別しない" {
  local awk
  for awk in gawk mawk; do
    command -v "$awk" >/dev/null || continue
    mkdir "${BATS_TEST_TMPDIR}/${awk}"
    ln -s "$(command -v "$awk")" "${BATS_TEST_TMPDIR}/${awk}/awk"
    ps() { echo '1 0 user cmd /bin/BashFuncTarget'; }
    PATH="${BATS_TEST_TMPDIR}/${awk}:$PATH" run proc.search bashfunctarget
    echo "awk: ${awk} status: ${status} output: ${output}"
    [ "$status" -eq 0 ]
  done
}
