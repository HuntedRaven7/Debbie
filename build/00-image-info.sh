#!/usr/bin/env bash
# Image identity for Debbie: image-info.json under /usr/share/debbie and
# os-release branding. ID/VERSION_ID stay Debian's (sysext/updex matching
# and apt tooling key off them); VARIANT_ID carries the image name.
set -euo pipefail

: "${IMAGE_NAME:?IMAGE_NAME must be set}"
: "${IMAGE_VENDOR:?IMAGE_VENDOR must be set}"
: "${IMAGE_TAG:?IMAGE_TAG must be set}"
: "${BASE_IMAGE_NAME:?BASE_IMAGE_NAME must be set}"

VERSION="${VERSION:-${IMAGE_TAG}}"
ROOT_DIR="${ROOT_DIR:-}"
IMAGE_INFO="${ROOT_DIR}/usr/share/debbie/image-info.json"
OS_RELEASE="${ROOT_DIR}/usr/lib/os-release"
REPO_URL="https://github.com/HuntedRaven7/Debbie"
IMAGE_REF="ostree-unverified-image:docker://ghcr.io/${IMAGE_VENDOR}/${IMAGE_NAME}"

DEBIAN_CODENAME=""
DEBIAN_VERSION=""
if [[ -r "${OS_RELEASE}" ]]; then
    DEBIAN_CODENAME="$(sed -n 's/^VERSION_CODENAME=//p' "${OS_RELEASE}" | tr -d '"')"
    DEBIAN_VERSION="$(sed -n 's/^VERSION_ID=//p' "${OS_RELEASE}" | tr -d '"')"
fi
: "${DEBIAN_CODENAME:?could not read VERSION_CODENAME from os-release}"

json_escape() {
    local value=$1
    value=${value//\\/\\\\}
    value=${value//\"/\\\"}
    printf '%s' "${value}"
}

set_os_release_value() {
    local key=$1 value=$2 escaped
    if grep -q "^${key}=" "${OS_RELEASE}"; then
        escaped=${value//\\/\\\\}
        escaped=${escaped//\"/\\\"}
        escaped=${escaped//&/\\&}
        escaped=${escaped//|/\\|}
        sed -i "s|^${key}=.*|${key}=\"${escaped}\"|" "${OS_RELEASE}"
    else
        printf '%s="%s"\n' "${key}" "${value}" >>"${OS_RELEASE}"
    fi
}

install -d "$(dirname "${IMAGE_INFO}")"
cat >"${IMAGE_INFO}" <<JSON
{
  "image-name": "$(json_escape "${IMAGE_NAME}")",
  "image-vendor": "$(json_escape "${IMAGE_VENDOR}")",
  "image-ref": "$(json_escape "${IMAGE_REF}")",
  "image-tag": "$(json_escape "${IMAGE_TAG}")",
  "base-image-name": "$(json_escape "${BASE_IMAGE_NAME}")",
  "debian-codename": "$(json_escape "${DEBIAN_CODENAME}")",
  "debian-version": "$(json_escape "${DEBIAN_VERSION}")"
}
JSON

if [[ -f "${OS_RELEASE}" ]]; then
    set_os_release_value "NAME" "Debbie"
    set_os_release_value "PRETTY_NAME" "Debbie ${IMAGE_NAME} (Version: ${VERSION})"
    set_os_release_value "VARIANT_ID" "${IMAGE_NAME}"
    set_os_release_value "HOME_URL" "${REPO_URL}"
    set_os_release_value "DOCUMENTATION_URL" "${REPO_URL}/blob/main/README.md"
    set_os_release_value "SUPPORT_URL" "${REPO_URL}/issues"
    set_os_release_value "BUG_REPORT_URL" "${REPO_URL}/issues/new"
    set_os_release_value "OSTREE_VERSION" "${VERSION}"
    set_os_release_value "IMAGE_ID" "${IMAGE_NAME}"
    set_os_release_value "IMAGE_VERSION" "${VERSION}"
fi

printf 'Wrote %s (Debian %s %s)\n' "${IMAGE_INFO}" "${DEBIAN_CODENAME}" "${DEBIAN_VERSION}"
