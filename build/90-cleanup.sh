#!/usr/bin/env bash
# Final cleanup: apt caches/lists, /var and /run residue, SSH host keys,
# machine-id, package manifest, and the apt-source gate (no enabled
# non-Debian source may ship; Gems must be disabled).
set -euo pipefail

# Package manifest for audit (before pruning anything dpkg needs).
install -d /usr/share/debbie
dpkg-query -W -f='${binary:Package}=${Version}\n' \
    | sort >/usr/share/debbie/package-manifest.txt
test -s /usr/share/debbie/package-manifest.txt

# Base must not ship Flatpak/Homebrew (issue #5).
for pkg in flatpak homebrew brew-proxy; do
    if dpkg-query -W "${pkg}" >/dev/null 2>&1; then
        echo "ERROR: ${pkg} must not be in base" >&2
        exit 1
    fi
done

# Apt-source gate: gems.sources disabled, no other third-party sources.
grep -q '^Enabled: no$' /etc/apt/sources.list.d/gems.sources
for src in /etc/apt/sources.list.d/*; do
    [[ -e "${src}" ]] || continue
    case "$(basename "${src}")" in
        debian.sources | gems.sources) ;;
        *)
            echo "ERROR: unexpected apt source shipped: ${src}" >&2
            exit 1
            ;;
    esac
done
if [[ -e /etc/apt/sources.list ]] && grep -qE '^\s*deb\s' /etc/apt/sources.list; then
    echo "ERROR: /etc/apt/sources.list must not ship entries" >&2
    exit 1
fi

apt-get clean
rm -rf /var/lib/apt/lists/*
install -d /var/lib/apt/lists/partial

# SSH host keys: per-machine via sshd-keygen drop-in (10-overlay.sh).
rm -f /etc/ssh/ssh_host_*

# Pristine machine-id, no dbus copy.
echo "uninitialized" >/etc/machine-id
rm -f /var/lib/dbus/machine-id

# Prune /var and /run residue, then restore alias targets + dpkg link
# that the layout phase established (every /var wipe must restore them).
find /var/log -type f -delete 2>/dev/null || true
rm -rf /var/cache/* /var/tmp/* 2>/dev/null || true
find /run -mindepth 1 -maxdepth 1 ! -name systemd -exec rm -rf {} + 2>/dev/null || true
install -d -m 0755 /var/home /var/opt /var/srv /var/mnt /var/usrlocal \
    /var/lib /var/log/apt
install -d -m 0700 /var/roothome
install -d -m 1777 /var/tmp
ln -sfn ../../usr/lib/sysimage/dpkg /var/lib/dpkg
ln -sfn ../run /var/run

# Final assertions.
[[ "$(cat /etc/machine-id)" == "uninitialized" ]]
[[ ! -e /etc/ssh/ssh_host_ed25519_key ]]
test -s /usr/lib/sysimage/dpkg/status
echo "Cleanup complete; $(wc -l </usr/share/debbie/package-manifest.txt) packages in manifest"
