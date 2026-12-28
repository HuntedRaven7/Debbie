#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "promotion: gated off until publishing is enabled" {
    grep -q 'DEBBIE_PUBLISH_ENABLED' "${REPO_ROOT}/.github/workflows/promote-main-to-stable.yml"
    grep -q 'DEBBIE_PUBLISH_ENABLED' "${REPO_ROOT}/.github/workflows/execute-release.yml"
}
