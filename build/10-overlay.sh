#!/usr/bin/env bash
# Overlay phase: own ujust wrapper + recipes, custom/files mirror,
# custom/config skel seeds, containers policy. No Bluefin Common or
# UBlue Brew content (issue #5).
set -euo pipefail

CTX="${CTX:-/ctx}"

# ujust wrapper + recipes
install -d /usr/share/debbie/just
install -m 0755 "${CTX}/build/ujust.sh" /usr/bin/ujust
for recipe in "${CTX}"/custom/ujust/*.just; do
    [[ -e "${recipe}" ]] || continue
    install -m 0644 "${recipe}" "/usr/share/debbie/just/$(basename "${recipe}")"
done

# custom/files mirror (README excluded)
if [[ -d "${CTX}/custom/files" ]]; then
    find "${CTX}/custom/files" -mindepth 1 -maxdepth 1 ! -name README.md \
        -exec cp -a {} / \;
fi

# custom/config -> /etc/skel/.config
if [[ -d "${CTX}/custom/config" ]]; then
    install -d /etc/skel/.config
    find "${CTX}/custom/config" -mindepth 1 -maxdepth 1 ! -name README.md \
        -exec cp -a {} /etc/skel/.config/ \;
fi

# Containers policy: bootc install needs a parseable policy.json.
# Default is deliberately permissive until image signing policy lands
# (later phase); do not claim verification that does not happen.
install -d /etc/containers
if [[ ! -e /etc/containers/policy.json ]]; then
    cat >/etc/containers/policy.json <<'JSON'
{
  "default": [{ "type": "insecureAcceptAnything" }],
  "transports": {
    "docker-daemon": { "": [{ "type": "insecureAcceptAnything" }] }
  }
}
JSON
fi

# SSH host keys are generated per-machine, never baked: clear the
# first-boot-only condition so missing keys regenerate after upgrades too.
install -d /usr/lib/systemd/system/sshd-keygen.service.d
cat >/usr/lib/systemd/system/sshd-keygen.service.d/debbie.conf <<'CONF'
[Unit]
ConditionFirstBoot=
ConditionPathExists=|!/etc/ssh/ssh_host_ed25519_key
ConditionPathExists=|!/etc/ssh/ssh_host_ecdsa_key
ConditionPathExists=|!/etc/ssh/ssh_host_rsa_key
CONF
