#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "signing: unverified transport is honest, policy is permissive" {
    grep -q 'ostree-unverified-image' "${REPO_ROOT}/build/00-image-info.sh"
    grep -q 'insecureAcceptAnything' "${REPO_ROOT}/build/10-overlay.sh"
    grep -qi 'not yet signed' "${REPO_ROOT}/README.md"
}
