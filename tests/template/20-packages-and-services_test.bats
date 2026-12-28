#!/usr/bin/env bats
# Template test for 20-packages-and-services removed in Phase 1: the finpilot template
# wiring it asserted no longer exists. Debbie contract coverage is in
# tests/contract/debbie-base_test.bats.
@test "20-packages-and-services: template subject removed, see contract tests" {
    [ -f "${BATS_TEST_DIRNAME}/../contract/debbie-base_test.bats" ]
}
