#!/usr/bin/env bats
# Template test for justfile-rootful-load removed in Phase 1: the finpilot template
# wiring it asserted no longer exists. Debbie contract coverage is in
# tests/contract/debbie-base_test.bats.
@test "justfile-rootful-load: template subject removed, see contract tests" {
    [ -f "${BATS_TEST_DIRNAME}/../contract/debbie-base_test.bats" ]
}
