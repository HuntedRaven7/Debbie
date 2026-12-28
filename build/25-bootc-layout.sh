#!/usr/bin/env bash
# Bootc rootfs layout for Debian: dpkg DB relocation, /var aliases,
# composefs prepare-root, sysusers declarations, kernel placement and
# dracut initramfs. Adapted from tuna-os/tunaOS (Containerfile.debian,
# build_scripts/bootc/) and bootcrew/mono (shared/bootc-rootfs.sh);
# ordering and driver probing follow tunaOS. Sealed-boot signing is an
# open blocker (issue #4) and is NOT implemented here: composefs is
# enabled unsealed, as in all references.
set -euo pipefail

# --- Kernel: exactly one modules tree, vmlinuz in place before /boot wipe.
mapfile -t kvers < <(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
if [[ ${#kvers[@]} -ne 1 ]]; then
    echo "ERROR: expected exactly one kernel tree, found: ${kvers[*]:-none}" >&2
    exit 1
fi
kver="${kvers[0]}"
moddir="/usr/lib/modules/${kver}"
if [[ ! -s "${moddir}/vmlinuz" ]]; then
    # Newer Debian kernels may already place vmlinuz in the modules dir;
    # otherwise rescue it from /boot before the layout wipe.
    boot_vmlinuz="$(find /boot -maxdepth 1 -name 'vmlinuz-*' | sort | tail -n1)"
    if [[ -z "${boot_vmlinuz}" ]]; then
        echo "ERROR: no vmlinuz in ${moddir} or /boot" >&2
        exit 1
    fi
    cp -a "${boot_vmlinuz}" "${moddir}/vmlinuz"
fi
test -s "${moddir}/vmlinuz"

# --- dpkg DB relocation to /usr (before /var wipe), tmpfiles link with
# parent declaration, link created immediately for later build layers.
install -d /usr/lib/sysimage
cp -a /var/lib/dpkg /usr/lib/sysimage/dpkg
install -d /usr/lib/tmpfiles.d
cat >/usr/lib/tmpfiles.d/dpkg-sysimage.conf <<'TMPFILES'
d /var/lib 0755 root root -
d /var/log/apt 0755 root root -
L+ /var/lib/dpkg - - - - ../../usr/lib/sysimage/dpkg
TMPFILES

# --- var tmpfiles declarations for package-created dirs (bootc lint
# var-tmpfiles check), captured before the wipe with real modes/owners.
{
    echo "# Generated at build time from package-created /var dirs."
    for d in /var/lib/* /var/log/*; do
        [[ -d "${d}" && ! -L "${d}" ]] || continue
        printf 'd %s %s %s %s -\n' "${d}" \
            "$(stat -c '%a' "${d}")" "$(stat -c '%U' "${d}")" "$(stat -c '%G' "${d}")"
    done
} >/usr/lib/tmpfiles.d/debbie-var.conf

# --- sysusers declarations generated from passwd/group (system accounts
# only; no UID-1000 user ships in base). Membership syntax is m user group.
{
    echo "# Generated at build time; system accounts only."
    while IFS=: read -r name _ uid gid gecos home shell; do
        [[ "${uid}" =~ ^[0-9]+$ ]] || continue
        if [[ "${uid}" -lt 1000 || "${name}" == "nobody" ]]; then
            printf 'u %s %s:%s %s %s %s\n' "${name}" "${uid}" "${gid}" \
                "${gecos:--}" "${home:--}" "${shell:--}"
        fi
    done </etc/passwd
    while IFS=: read -r name _ gid members; do
        [[ "${gid}" =~ ^[0-9]+$ ]] || continue
        if [[ "${gid}" -lt 1000 || "${name}" == "nogroup" ]]; then
            printf 'g %s %s\n' "${name}" "${gid}"
        fi
        if [[ -n "${members}" ]]; then
            IFS=',' read -ra member_list <<<"${members}"
            for member in "${member_list[@]}"; do
                printf 'm %s %s\n' "${member}" "${name}"
            done
        fi
    done </etc/group
} >/usr/lib/sysusers.d/debbie-generated.conf

# Assert UID 1000 is free for first-boot user creation.
if awk -F: '$3 == 1000 { found=1 } END { exit !found }' /etc/passwd; then
    echo "ERROR: UID 1000 is taken in base image" >&2
    exit 1
fi

# --- Layout: wipe /var contents (skipping mounts), alias symlinks,
# /var targets created in-image so later layers don't hit dangling links.
for path in /boot /home /root /srv /opt /mnt; do
    rm -rf "${path}"
done
# shellcheck disable=SC2114 # replaced by /var/usrlocal symlink below
rm -rf /usr/local
find /var -mindepth 1 -maxdepth 1 ! -type d -delete
for d in /var/*; do
    [[ -d "${d}" ]] || continue
    mountpoint -q "${d}" 2>/dev/null || rm -rf "${d}"
done
install -d /sysroot /boot /usr/lib/ostree /etc/skel
install -d -m 0755 /var/home /var/opt /var/srv /var/mnt /var/usrlocal \
    /var/lib /var/log/apt
install -d -m 0700 /var/roothome
install -d -m 1777 /var/tmp
ln -s sysroot/ostree /ostree
ln -s var/roothome /root
ln -s var/home /home
ln -s var/opt /opt
ln -s var/srv /srv
ln -s var/mnt /mnt
ln -s ../var/usrlocal /usr/local
ln -s ../../usr/lib/sysimage/dpkg /var/lib/dpkg
ln -sfn ../run /var/run

cat >/usr/lib/tmpfiles.d/bootc-base-dirs.conf <<'TMPFILES'
d /var/opt 0755 root root -
d /var/home 0755 root root -
d /var/srv 0755 root root -
d /var/mnt 0755 root root -
d /var/usrlocal 0755 root root -
d /var/roothome 0700 root root -
d /var/tmp 1777 root root -
d /run/media 0755 root root -
TMPFILES

if [[ -f /etc/default/useradd ]]; then
    sed -i 's|^HOME=.*|HOME=/var/home|' /etc/default/useradd
    grep -q '^HOME=/var/home' /etc/default/useradd \
        || echo 'HOME=/var/home' >>/etc/default/useradd
fi

# Merge any /usr/etc into /etc (bootc lint rejects shipped /usr/etc).
if [[ -d /usr/etc ]]; then
    cp -a /usr/etc/. /etc/
    rm -rf /usr/etc
fi

# --- composefs prepare-root (before dracut so config can derive drivers).
cat >/usr/lib/ostree/prepare-root.conf <<'CONF'
[composefs]
enabled = yes
[sysroot]
readonly = true
CONF

# --- Dracut config with probed drivers/modules (requested-but-absent
# drivers/modules are fatal in dracut, hence probing).
install -d /usr/lib/dracut/dracut.conf.d
cat >/usr/lib/dracut/dracut.conf.d/30-fix-bootc-module.conf <<'CONF'
systemdsystemconfdir="/etc/systemd/system"
systemdsystemunitdir="/usr/lib/systemd/system"
CONF

drivers=()
for drv in erofs overlay xfs ext4 btrfs; do
    if [[ -n "$(find "${moddir}" -name "${drv}.ko*" -print -quit)" ]]; then
        drivers+=("${drv}")
    fi
done
modules=(bootc crypt dm bash)
if command -v tpm2_pcrread >/dev/null 2>&1; then
    modules+=(tpm2-tss)
fi
{
    echo 'reproducible="yes"'
    echo 'hostonly="no"'
    echo 'compress="zstd"'
    printf 'add_dracutmodules+=" %s "\n' "${modules[*]}"
    if [[ ${#drivers[@]} -gt 0 ]]; then
        printf 'add_drivers+=" %s "\n' "${drivers[*]}"
    fi
    echo 'omit_dracutmodules+=" pcsc "'
} >/usr/lib/dracut/dracut.conf.d/30-bootc-container-build.conf

dracut --force --no-hostonly "${moddir}/initramfs.img" "${kver}"
test -s "${moddir}/initramfs.img"
echo "Layout complete for kernel ${kver}"
