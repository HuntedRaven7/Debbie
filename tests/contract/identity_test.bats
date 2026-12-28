#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "identity: image name is base everywhere it is restated" {
    grep -q 'ARG IMAGE_NAME="base"' "${REPO_ROOT}/Containerfile"
    grep -q 'env("IMAGE_NAME", "base")' "${REPO_ROOT}/Justfile"
    grep -q 'IMAGE_NAME: "base"' "${REPO_ROOT}/.github/workflows/pr-build.yml"
}
