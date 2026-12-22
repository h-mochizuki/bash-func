#!/usr/bin/env bats
# =====================================
#             ネットワーク調査テスト
# =====================================

setup() {
  load $BATS_TEST_DIRNAME/../lib/net
}

# 環境に依存しないよう、受け取った引数を表示する代役を使う
__stub_ss() {
  ss() { echo "ss $*"; }
}

# -p を付けると失敗する代役（権限やバージョンの都合で使えない環境を想定）
__stub_ss_without_p() {
  ss() {
    [[ "$1" == *p* ]] && return 1
    echo "ss $*"
  }
}

# ss がない環境で実行する
__without_ss() {
  PATH=/nonexistent
  "$@"
}

__assert_output() {
  local expected="$1";shift
  run "$@"
  echo "args: $*"
  echo "status: ${status}"
  echo "output: ${output}"
  [ "$status" -eq 0 ]
  [ "${output}" == "${expected}" ]
}

@test "net.ports : オプションに応じたプロトコルを表示する" {
  __stub_ss
  __assert_output 'ss -ltnp' net.ports
  __assert_output 'ss -ltnp' net.ports -t
  __assert_output 'ss -lunp' net.ports -u
  __assert_output $'ss -ltnp\nss -lunp' net.ports -a
}

@test "net.ports : プロセス情報を取得できなければ除いて表示する" {
  __stub_ss_without_p
  __assert_output 'ss -ltn' net.ports -t
  __assert_output 'ss -lun' net.ports -u
  __assert_output $'ss -ltn\nss -lun' net.ports -a
}

@test "net.connections : 確立済みまたは全ての接続を表示する" {
  __stub_ss
  __assert_output 'ss -tnp state established' net.connections
  __assert_output 'ss -tanp' net.connections -a
}

@test "net.connections : プロセス情報を取得できなければ除いて表示する" {
  __stub_ss_without_p
  __assert_output 'ss -tn state established' net.connections
  __assert_output 'ss -tan' net.connections -a
}

@test "net.* : 不明なオプションなら何も実行せずエラー" {
  __stub_ss
  run net.ports -x
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
  run net.connections -x
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "net.* : ss がなければエラー" {
  run __without_ss net.ports
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
  run __without_ss net.connections
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "net.* : 実際の ss で実行できる" {
  command -v ss >/dev/null 2>&1 || skip "ss is unavailable"
  local args
  for args in 'net.ports -t' 'net.ports -u' 'net.ports -a' 'net.connections' 'net.connections -a'; do
    run $args
    echo "args: ${args} status: ${status} output: ${output}"
    [ "$status" -eq 0 ]
    # 見出しは必ず表示される
    [ -n "$output" ]
  done
}
