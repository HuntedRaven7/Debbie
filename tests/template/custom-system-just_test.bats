#!/usr/bin/env bats
# Template test for custom-system-just removed in Phase 1: the finpilot template
# wiring it asserted no longer exists. Debbie contract coverage is in
# tests/contract/debbie-base_test.bats.
@test "custom-system-just: template subject removed, see contract tests" {
    [ -f "${BATS_TEST_DIRNAME}/../contract/debbie-base_test.bats" ]
}
