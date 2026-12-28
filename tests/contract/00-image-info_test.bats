#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "image-info: writes Debbie schema with Debian codename" {
    root="$(mktemp -d)"
    mkdir -p "${root}/usr/lib"
    printf 'ID=debian\nVERSION_ID="13"\nVERSION_CODENAME=trixie\n' >"${root}/usr/lib/os-release"
    ROOT_DIR="${root}" IMAGE_NAME=base IMAGE_VENDOR=huntedraven7 \
        IMAGE_TAG=testing BASE_IMAGE_NAME=debian VERSION=testing-trixie.20261227 \
        run bash "${REPO_ROOT}/build/00-image-info.sh"
    [ "${status}" -eq 0 ]
    grep -q '"debian-codename": "trixie"' "${root}/usr/share/debbie/image-info.json"
    grep -q '"image-ref": "ostree-unverified-image:docker://ghcr.io/huntedraven7/base"' \
        "${root}/usr/share/debbie/image-info.json"
    grep -q '^VARIANT_ID="base"' "${root}/usr/lib/os-release"
    grep -q '^ID=debian' "${root}/usr/lib/os-release"
    rm -rf "${root}"
}
