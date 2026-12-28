#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "sbom: dpkg cataloger everywhere, sbom-base default" {
    ! grep -rq 'rpm-db-cataloger' "${REPO_ROOT}/Justfile" "${REPO_ROOT}/.github/workflows"
    grep -q 'default: sbom-base' "${REPO_ROOT}/.github/workflows/release-from-build.yml"
}
