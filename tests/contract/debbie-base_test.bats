#!/usr/bin/env bats
# Debbie base contract (issue #5 decisions), static checks only.

setup() {
    REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
}

@test "base: Containerfile is staged Debian trixie, digest-pinned, no Common/Brew" {
    grep -qE '^FROM docker\.io/library/debian:trixie@sha256:[a-f0-9]{64} AS base' "${REPO_ROOT}/Containerfile"
    ! grep -q 'projectbluefin/common' "${REPO_ROOT}/Containerfile"
    ! grep -q 'ublue-os/brew' "${REPO_ROOT}/Containerfile"
    ! grep -qi 'silverblue\|fedora' "${REPO_ROOT}/Containerfile"
}

@test "base: bootc lint is a fatal gate in the base stage" {
    grep -q 'bootc container lint --fatal-warnings' "${REPO_ROOT}/Containerfile"
    grep -q 'containers.bootc="1"' "${REPO_ROOT}/Containerfile"
}

@test "base: Gems source is fingerprint-pinned and disabled after build" {
    grep -q '652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7' "${REPO_ROOT}/build/20-packages-and-services.sh"
    grep -q 'Enabled: no' "${REPO_ROOT}/build/20-packages-and-services.sh"
    grep -q 'Codename: trixie' "${REPO_ROOT}/build/20-packages-and-services.sh"
    test -s "${REPO_ROOT}/build/gems-keyring.gpg.b64"
}

@test "base: bootc stack from Gems, no flatpak/homebrew, no-install-recommends" {
    grep -q 'apt-get install -y --no-install-recommends bootc bootupd uupd' \
        "${REPO_ROOT}/build/20-packages-and-services.sh"
    grep -q 'must not be in base' "${REPO_ROOT}/build/90-cleanup.sh"
}

@test "base: layout relocates dpkg, composefs, sysusers, dracut" {
    grep -q '/usr/lib/sysimage/dpkg' "${REPO_ROOT}/build/25-bootc-layout.sh"
    grep -q 'prepare-root.conf' "${REPO_ROOT}/build/25-bootc-layout.sh"
    grep -q 'enabled = yes' "${REPO_ROOT}/build/25-bootc-layout.sh"
    grep -q 'debbie-generated.conf' "${REPO_ROOT}/build/25-bootc-layout.sh"
    grep -q 'initramfs.img' "${REPO_ROOT}/build/25-bootc-layout.sh"
    grep -q 'HOME=/var/home' "${REPO_ROOT}/build/25-bootc-layout.sh"
}

@test "base: cleanup gates apt sources, machine-id, ssh keys, manifest" {
    grep -q 'unexpected apt source' "${REPO_ROOT}/build/90-cleanup.sh"
    grep -q 'uninitialized' "${REPO_ROOT}/build/90-cleanup.sh"
    grep -q 'ssh_host_' "${REPO_ROOT}/build/90-cleanup.sh"
    grep -q 'package-manifest.txt' "${REPO_ROOT}/build/90-cleanup.sh"
}

@test "base: own ujust wrapper and recipes, no Bluefin paths" {
    grep -q '/usr/share/debbie/just' "${REPO_ROOT}/build/ujust.sh"
    ! grep -rq 'ublue-os' "${REPO_ROOT}/build/10-overlay.sh" "${REPO_ROOT}/build/ujust.sh" "${REPO_ROOT}/custom/ujust"
}

@test "ci: pr-build builds base with dpkg SBOM and named-package asserts" {
    grep -q 'IMAGE_NAME: "base"' "${REPO_ROOT}/.github/workflows/pr-build.yml"
    grep -q 'dpkg-db-cataloger' "${REPO_ROOT}/Justfile"
    ! grep -q 'rpm-db-cataloger' "${REPO_ROOT}/Justfile"
    grep -q 'Assert key packages in SBOM' "${REPO_ROOT}/.github/workflows/pr-build.yml"
}

@test "ci: publishing is gated off by default" {
    for f in build-image promote-main-to-stable execute-release clean; do
        grep -q 'DEBBIE_PUBLISH_ENABLED' "${REPO_ROOT}/.github/workflows/${f}.yml"
    done
}

@test "identity: base name and huntedraven7 vendor are consistent" {
    grep -q 'ARG IMAGE_NAME="base"' "${REPO_ROOT}/Containerfile"
    grep -q 'ARG IMAGE_VENDOR="huntedraven7"' "${REPO_ROOT}/Containerfile"
    grep -q 'env("IMAGE_NAME", "base")' "${REPO_ROOT}/Justfile"
    ! grep -rq 'finpilot' "${REPO_ROOT}/Containerfile" "${REPO_ROOT}/Justfile" "${REPO_ROOT}/README.md"
}
