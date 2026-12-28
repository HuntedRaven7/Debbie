#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "cleanup: clean workflow excludes stable and testing only" {
    grep -q 'exclude-tags: stable,testing' "${REPO_ROOT}/.github/workflows/clean.yml"
    grep -q 'DEBBIE_PUBLISH_ENABLED' "${REPO_ROOT}/.github/workflows/clean.yml"
}
