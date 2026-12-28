#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "tags: publishing gated, no stable-testing in Justfile/README" {
    grep -q 'DEBBIE_PUBLISH_ENABLED' "${REPO_ROOT}/.github/workflows/build-image.yml"
    ! grep -q 'stable-testing' "${REPO_ROOT}/Justfile"
    ! grep -q 'stable-testing' "${REPO_ROOT}/README.md"
}
