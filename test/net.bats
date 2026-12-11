#!/usr/bin/env bats
# =====================================
#             ネットワーク調査テスト
# =====================================

setup() {
  load $BATS_TEST_DIRNAME/../lib/net
}

@test "net.ports : TCP" {
  command -v ss >/dev/null 2>&1 || skip "ss is unavailable"
  run net.ports -t
  [ "$status" -eq 0 ]
  [[ "$output" == *"State"* || "$output" == *"LISTEN"* ]]
}

@test "net.ports : UDP" {
  command -v ss >/dev/null 2>&1 || skip "ss is unavailable"
  run net.ports -u
  [ "$status" -eq 0 ]
  [[ "$output" == *"State"* || "$output" == *"UNCONN"* ]]
}

@test "net.ports : TCP and UDP" {
  command -v ss >/dev/null 2>&1 || skip "ss is unavailable"
  run net.ports -a
  [ "$status" -eq 0 ]
  [ -n "$output" ]
}

@test "net.ports : invalid option" {
  run net.ports -x
  [ "$status" -eq 1 ]
  [ "$output" = '' ]
}

@test "net.connections : established" {
  command -v ss >/dev/null 2>&1 || skip "ss is unavailable"
  run net.connections
  [ "$status" -eq 0 ]
}

@test "net.connections : all" {
  command -v ss >/dev/null 2>&1 || skip "ss is unavailable"
  run net.connections -a
  [ "$status" -eq 0 ]
  [[ "$output" == *"State"* || "$output" == *"LISTEN"* || "$output" == '' ]]
}
