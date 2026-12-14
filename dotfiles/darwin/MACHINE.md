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
| Dev Linux env | `container machine qi-dev` — **Arch Linux ARM + systemd**, `$HOME` mirrored |
| Guix | **working inside `qi-dev`** (foreign-distro mode; **no native macOS Guix**) |

## Host 1 — "the neo" (MacBook Neo)

| Item | Detail |
|------|--------|
| **Captured** | 2026-12-13 (`./scripts/machine-discovery.sh`) |
| Marketing name | **MacBook Neo** |
| hw.model | **`Mac17,5`** |
| Model No. | `MHFF4LL/A` |
| Chip | **Apple A18 Pro** (6 cores: 2 Performance + 4 Efficiency) |
| RAM | **8 GiB** |
| Storage | 228 GiB total — **~39 GiB free** (reclaimed 2026-12-13; was ~25 GiB) |
| macOS | **26.5.2 (Tahoe, build 25F84)** ✅ gate passed |
| Virtualization | `hv_support: yes`; Rosetta (`oahd`) running |
| brew / container | brew 7.0.21; container **1.7.1 installed, kernel + service running** |
| Shell | stock `/bin/zsh` 5.9; `~/.zshrc` **stow-managed** (darwin pack) |

> ⚠️ **8 GiB RAM** is the tightest box in the fleet; the Arch `qi-dev` machine is
> capped at 4 GiB. Disk is now ~39 GiB free (homebrew/VS Code/sim caches cleaned,
> iOS 26.5 sim runtime deleted, watchOS 26.5 kept).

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
| `qi-dev` | `qimono/arch-qi` (**Arch Linux ARM** + systemd) | the persistent dev env; **Guix lives here** | 4 CPU / 4 GiB / 504 GiB sparse disk; `$HOME` mirrored via VirtioFS; don't migrate state — recreate |

**Status 2026-12-13:** the container layer is **live**. `container` 1.7.1 is
running; `qi-dev` was built from `menci/archlinuxarm` + systemd (2027 protocol:
Arch-on-container) and **GNU Guix 1.5.0 is installed and verified inside it**
(`guix install hello` → `Hello, world!`, 491 store packages). Rebuild with
`./scripts/container-machine-create.sh`; bootstrap Guix with
`./scripts/gen-guix-in-container.sh` then the two `~/.qimono/` scripts.

## Guix on this host — do not attempt natively

GNU Guix does **not** run on macOS/XNU and ships **no** `aarch64-darwin`
binary (only `*-linux` and Hurd). On the neo, Guix runs **inside** the Linux
container machine `qi-dev` (the pack's designed path) and is **working there**.
There is no native-macOS fallback; do not add one.

<!-- serial number, hardware UUID and provisioning UDID intentionally omitted:
     this repository is public. -->
