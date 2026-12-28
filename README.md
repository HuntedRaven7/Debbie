# Debbie

Debian Stable **bootc** images, built in stages from one Containerfile:

| Image | Purpose | Status |
| --- | --- | --- |
| `ghcr.io/huntedraven7/base` | Batteries-included Debian trixie bootc substrate | Phase 1 (this branch) |
| `ghcr.io/huntedraven7/server` | Docker-first server, opt-in k3s/Dokploy, nftables, no swap | Planned (#6, #9) |
| `ghcr.io/huntedraven7/workstation` | KDE Plasma from Debian Experimental, Testing kernel | Planned (#10, #11) |
| `ghcr.io/huntedraven7/workstation-nvidia` | Workstation + upstream NVIDIA drivers | Planned (#10) |

Tags are `:testing` (from `main`) and `:stable` (promoted exact digest),
plus a date/version tag per image. Publishing is currently **gated off**
(`DEBBIE_PUBLISH_ENABLED` repo variable) until `base` is boot-tested and
the GHCR packages exist with write permission.

## How base is built

- Digest-pinned `docker.io/library/debian:trixie`, explicit apt sources
  (`main contrib non-free-firmware`).
- Debian tooling first, then the bootc stack (`bootc`, `bootupd`, `uupd`)
  from the [Gems](https://github.com/HuntedRaven7/Gems) apt repo with a
  vendored, fingerprint-pinned keyring. The Gems source is disabled in
  the final image; upgrades arrive as bootc image updates only.
- Composefs root (`prepare-root.conf`), dpkg DB relocated to
  `/usr/lib/sysimage/dpkg`, `/var` alias layout, dracut initramfs,
  signed systemd-boot, own `ujust` wrapper and recipes.
- No Bluefin Common, no UBlue Brew, no Homebrew/Flatpak in `base`.
- Package manifest baked in at `/usr/share/debbie/package-manifest.txt`.
- Gate: `bootc container lint --fatal-warnings`.

Build locally:

```bash
just build base testing
just sbom base testing
```

## Image signing

Images are not yet signed for device-side verification; the shipped
containers policy is deliberately permissive rather than claiming
verification that does not happen. Signing policy lands with the CI
matrix/promotion phase (#12).

## Plan

The plan lives in issues [#4](https://github.com/HuntedRaven7/Debbie/issues/4)–[#13](https://github.com/HuntedRaven7/Debbie/issues/13).
Decisions sections there are authoritative.
