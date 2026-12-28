# build/

Image build phases, run in Containerfile order:

| Script | Phase |
| --- | --- |
| `20-packages-and-services.sh` | Debian trixie packages, then Gems bootc stack; Gems source disabled after |
| `00-image-info.sh` | image-info.json + os-release identity |
| `25-bootc-layout.sh` | dpkg relocation, /var aliases, composefs, sysusers, kernel + dracut |
| `10-overlay.sh` | ujust wrapper/recipes, custom seams, containers policy, sshd-keygen drop-in |
| `90-cleanup.sh` | apt/var/run cleanup, SSH keys, machine-id, manifest, apt-source gate |

`gems-keyring.gpg.b64` is the vendored Gems repo key (base64; fingerprint
asserted in the package phase). `ujust.sh` is installed as `/usr/bin/ujust`.

Rules: apt only (no dnf/COPR), `--no-install-recommends`, shellcheck-clean,
no package installs after cleanup.
