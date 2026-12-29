#!/usr/bin/env bash
# Install the Debian trixie base package set, then the Gems bootc stack.
# Order matters: Debian tooling first so Gems backports (higher versions
# than trixie for libostree/composefs/etc.) only enter as dependencies of
# bootc/bootupd/uupd. --no-install-recommends throughout: uupd Recommends
# flatpak/distrobox/fwupd, which base must not ship (issue #5).
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
CTX="${CTX:-/ctx}"

# --- Debian sources: trixie + updates + security, with contrib and
# non-free-firmware for firmware/microcode (and NVIDIA later).
rm -f /etc/apt/sources.list /etc/apt/sources.list.d/debian.sources
cat >/etc/apt/sources.list.d/debian.sources <<'SOURCES'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: http://deb.debian.org/debian-security
Suites: trixie-security
Components: main contrib non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
SOURCES

apt-get update

# --- Debian package set (batteries-included substrate, no desktop).
# dracut (not dracut-core): every Debian bootc reference installs dracut;
# the crypt/dm/bash modules need its full module set.
apt-get install -y --no-install-recommends \
    systemd systemd-boot systemd-boot-efi systemd-boot-efi-amd64-signed \
    shim-signed dracut linux-image-amd64 \
    firmware-linux-free firmware-misc-nonfree \
    intel-microcode amd64-microcode \
    btrfs-progs e2fsprogs xfsprogs dosfstools fdisk \
    cryptsetup systemd-cryptsetup tpm2-tools \
    podman skopeo buildah fuse-overlayfs \
    just gum fzf jq sudo curl git vim tmux btop ripgrep fd-find \
    bash-completion ca-certificates gnupg rsync unzip zstd \
    network-manager systemd-resolved openssh-server \
    dbus polkitd efibootmgr erofs-utils squashfs-tools \
    locales tzdata kmod

# Signed systemd-boot must actually be present; naming systemd-boot alone
# lets apt satisfy the alternative with the unsigned package.
test -s /usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed

# --- Gems apt repo: vendored keyring (base64 because snapshot pushes are
# UTF-8 only), fingerprint + checksum asserted before use.
install -d -m 0755 /etc/apt/keyrings
base64 -d "${CTX}/build/gems-keyring.gpg.b64" >/etc/apt/keyrings/gems.gpg
echo "6ad4ec91da46e78052a7f206f4a4e1bf327a1e5bd8ed410fc49e3bcf287376d4  /etc/apt/keyrings/gems.gpg" \
    | sha256sum -c -
fpr="$(gpg --show-keys --with-colons /etc/apt/keyrings/gems.gpg \
    | awk -F: '$1 == "fpr" { print $10; exit }')"
if [[ "${fpr}" != "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7" ]]; then
    echo "ERROR: Gems key fingerprint mismatch: ${fpr}" >&2
    exit 1
fi

cat >/etc/apt/sources.list.d/gems.sources <<'SOURCES'
Types: deb
URIs: https://edward.tarxz.zip/gems
Suites: stable
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/gems.gpg
Enabled: yes
SOURCES

apt-get update

# Gems `stable` is a moving alias; refuse to build if it no longer means
# trixie (suite rollover guard).
if ! grep -Rqs "^Codename: trixie$" /var/lib/apt/lists/*edward*InRelease; then
    echo "ERROR: Gems stable suite is not Codename trixie" >&2
    exit 1
fi

# --- Bootc stack from Gems.
apt-get install -y --no-install-recommends bootc bootupd uupd

# Disable the Gems source in the final image: upgrades come from bootc
# image updates only. Keyring and source file stay for audit/re-enable.
sed -i 's/^Enabled: yes$/Enabled: no/' /etc/apt/sources.list.d/gems.sources
grep -q '^Enabled: no$' /etc/apt/sources.list.d/gems.sources

# --- Services: networking, SSH, container socket. uupd timer preset is
# an open blocker in issue #5 (base vs per-variant); enable the timer in
# base for now and revisit when variants diverge — documented in PR.
systemctl enable NetworkManager.service systemd-resolved.service \
    ssh.service podman.socket || true
if systemctl list-unit-files uupd.timer >/dev/null 2>&1; then
    systemctl enable uupd.timer || true
fi

# Locale defaults so first boot is not locale-less.
if [[ ! -e /etc/locale.conf ]]; then
    echo "LANG=C.UTF-8" >/etc/locale.conf
fi
