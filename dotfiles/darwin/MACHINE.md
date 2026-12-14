# MACHINE.md — the 2026 Apple Silicon fleet (`darwin`)

> This pack is **herd-wide**: one pack, one current confirmed host —
> **"the neo"** (MacBook Neo, A18 Pro). There is **no MacBook Air** in the
> Qimono fleet. The previous Air/Mini draft was wrong; corrected 2026-12-13.

Snapshot captured with `darwin/scripts/machine-discovery.sh` on 2026-12-13.
Refresh after major changes. **Never commit the serial number, hardware UUID,
or provisioning UDID — this repo is public.** Only the shared model facts below.

## Fleet facts

| Item | Value |
|------|-------|
| Role | general laptop (imaging/compute), NOT a server |
| Setup cadence | n/a (single confirmed Mac) |
| Guarantee | Apple Container requires **macOS 26 "Tahoe"** (not Sequoia/GoldenGate) |
| CPU | Apple Silicon **A18 Pro** — arm64 (6-core: 2P + 4E) |
| Shell | zsh + oh-my-posh (catppuccin) + tmux, same as Linux boxes |
| Dev Linux env | `container machine qi-dev` — Debian + systemd, `$HOME` mirrored |
| Guix | foreign-distro mode inside the machine (**no native macOS Guix**) |

## Host 1 — "the neo" (MacBook Neo)

| Item | Detail |
|------|--------|
| **Captured** | 2026-12-13 (`./scripts/machine-discovery.sh`) |
| Marketing name | **MacBook Neo** |
| hw.model | **`Mac17,5`** |
| Model No. | `MHFF4LL/A` |
| Chip | **Apple A18 Pro** (6 cores: 2 Performance + 4 Efficiency) |
| RAM | **8 GiB** |
| Storage | 228 GiB total — **~25 GiB free** ⚠️ (tight; disk audit before container/Guix.) |
| macOS | **26.5.2 (Tahoe, build 25F84)** ✅ gate passed |
| Virtualization | `hv_support: yes`; Rosetta (`oahd`) running |
| brew / container / podman | brew 7.0.21; container + podman **not installed** (container layer suspended 2026-12-13) |
| Shell | stock `/bin/zsh` 5.9; `~/.zshrc` **stow-managed** (darwin pack) |

> ⚠️ **8 GiB RAM + ~25 GiB free disk** make this the tightest box in the fleet.
> A Debian+systemd container machine plus a Guix store will not fit comfortably
> until disk is reclaimed (`./scripts/disk-audit.sh`).

## Not in the fleet

| Host | Status |
|------|--------|
| MacBook Air (any) | **Not owned / not planned.** Do not add it back. |
| Mac mini | Unconfirmed — do not assert specs unless discovery output is captured. |

If a second Mac ever joins, add a new `## Host N` section **with real
`machine-discovery.sh` output** (redacted serial/UUID), not guesses.

## Container machines

| Machine | Base image | Purpose | Notes |
|---------|-----------|---------|-------|
| `qi-dev` | `qimono/debian-qi` (Debian + systemd) | the persistent dev env; Guix lives here | `$HOME` mirrored; don't migrate state — recreate |

**Status 2026-12-13:** the container layer is **suspended** on the neo. The
host shell + Homebrew are bootstrapped; `container`, `podman`, and `qi-dev`
are not set up yet. Guix is therefore **not** running on this host (see
`../fleet/` and the Guix note below).

## Guix on this host — do not attempt natively

GNU Guix does **not** run on macOS/XNU and ships **no** `aarch64-darwin`
binary (only `*-linux` and Hurd). On the neo, Guix only works **inside** the
Linux container machine `qi-dev` (the pack's designed path). There is no
native-macOS fallback; do not add one.

<!-- serial number, hardware UUID and provisioning UDID intentionally omitted:
     this repository is public. -->
