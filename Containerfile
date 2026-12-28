###############################################################################
# Debbie — Debian Stable bootc images
#
# Staged build: `base` is the batteries-included Debian trixie substrate;
# workstation / workstation-nvidia / server stages derive from it in later
# phases. Build a stage with: podman build --target base .
# Plan: https://github.com/HuntedRaven7/Debbie/issues/4 and /issues/5
###############################################################################

# Context stage: build scripts and custom seams only. No Bluefin Common,
# no UBlue Brew (decision: issue #5).
FROM scratch AS ctx
COPY build /build
COPY custom /custom

# Base image: Debian trixie, digest-pinned (Renovate updates the digest).
FROM docker.io/library/debian:trixie@sha256:db311a288aef4e4e0a3c2c1de9a948150774c7a16ac449fc117c899faff8902c AS base

ARG IMAGE_NAME="base"
ARG IMAGE_VENDOR="huntedraven7"
ARG IMAGE_TAG="testing"
ARG BASE_IMAGE_NAME="debian"
ARG VERSION=""

ENV DEBIAN_FRONTEND=noninteractive

### PACKAGES
## Debian tooling first, then the Gems bootc stack (bootc/bootupd/uupd),
## so Gems backports only enter as bootc-stack dependencies. The Gems
## source is disabled in the final image (upgrades via bootc only).
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/apt \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/20-packages-and-services.sh

### IMAGE IDENTITY
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    IMAGE_NAME="${IMAGE_NAME}" IMAGE_VENDOR="${IMAGE_VENDOR}" \
    IMAGE_TAG="${IMAGE_TAG}" BASE_IMAGE_NAME="${BASE_IMAGE_NAME}" \
    VERSION="${VERSION}" /ctx/build/00-image-info.sh

### BOOTC ROOTFS LAYOUT + INITRAMFS
## dpkg DB relocation, /var aliases, composefs prepare-root, sysusers,
## kernel placement, dracut initramfs. Adapted from tuna-os/tunaOS and
## bootcrew/mono Debian bootc layouts (see script header).
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/25-bootc-layout.sh

### OVERLAYS
## Own ujust wrapper/recipes, custom/files mirror, custom/config skel,
## containers policy. No Common/Brew overlays.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build/10-overlay.sh

### CLEANUP
## Apt caches/lists, /var and /run residue, SSH host keys, machine-id,
## package manifest, apt-source gate.
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/90-cleanup.sh

### IMAGE METADATA
ARG IMAGE_DESC="Debbie base: Debian Stable bootc substrate"
ARG IMAGE_CREATED=""
ARG IMAGE_KEYWORDS="bootc,debian"
ARG IMAGE_REF="main"
ARG SHA_HEAD_SHORT=""

LABEL org.opencontainers.image.title="${IMAGE_NAME}" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${SHA_HEAD_SHORT}" \
      org.opencontainers.image.description="${IMAGE_DESC}" \
      org.opencontainers.image.source="https://github.com/HuntedRaven7/Debbie/blob/${IMAGE_REF}/Containerfile" \
      org.opencontainers.image.url="https://github.com/HuntedRaven7/Debbie" \
      org.opencontainers.image.vendor="${IMAGE_VENDOR}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0" \
      containers.bootc="1" \
      io.bootc="1" \
      ostree.bootable="1"

CMD ["/sbin/init"]

### LINTING
## Fatal gate per issue #5.
RUN bootc container lint --fatal-warnings
