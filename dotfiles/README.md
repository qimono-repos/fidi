# dotfiles

Configuration files for macOS, Linux, and Windows.

![imge](./assets/monkey-dotfiles.jpeg)

## Linux machine packs

| Pack | Machine | Notes |
|------|---------|-------|
| [`ubuntu-len-yog-AMD64/`](./ubuntu-len-yog-AMD64/) | Lenovo Yoga 7 14AHP9 (Ryzen / x86_64) | Stow + Guix-first + Qiskit/PennyLane/Q# · [**QA/**](./ubuntu-len-yog-AMD64/QA/) |
| [`ubuntu-len-yog-ARM64/`](./ubuntu-len-yog-ARM64/) | Lenovo Yoga Slim 7 14Q8X9 (Snapdragon X Elite / aarch64) | Guix-first ARM64 sibling; no x86_64 blobs · JupyterLab via uv · [**QA/**](./ubuntu-len-yog-ARM64/QA/) |
| [`ubuntu-hp-pro/`](./ubuntu-hp-pro/) | HP ProBook (Intel x86_64) | bootstrap Guix + Epiphany + Firefox · [**QA/**](./ubuntu-hp-pro/QA/) |
| [`ubuntu-mini-pc/`](./ubuntu-mini-pc/) | `qi-mini-pc-ubu-rr` (Ryzen 7 7730U) | quantum workstation: Guix python/uv/jupyter + 127.0.0.1:5005 · [**QA/**](./ubuntu-mini-pc/QA/) |
| `ubuntu/` | Generic Ubuntu / VPS | apt lists, nginx, server scripts (archive; not this mini-PC’s live pack) |
| `gnu-guix/` | Guix recipes & channels | shared across Guix hosts |
| `fedora/` | Fedora host history | |
| [`fedora/vi-wendy/`](./fedora/vi-wendy/) | `vi-wendy` (EXO Smart E16Plus / Intel Atom x5-Z8350) | legacy Fedora lab host · GitHub SSH verified · battery monitor · `too` bash port · Guix 1.5 ISO staged · [install runbook](./fedora/vi-wendy/INSTALL-GUIX.md) · destructive migration authorized |

## Windows machine packs

One folder per computer, matching the Ubuntu pack for the other OS on that chassis.

| Pack | Machine | Notes |
|------|---------|-------|
| [`windows-len-yog-ARM64/`](./windows-len-yog-ARM64/) | This Snapdragon Yoga, Windows 11 | Same computer as [`ubuntu-len-yog-ARM64/`](./ubuntu-len-yog-ARM64/) |
| [`windows-len-yog-AMD64/`](./windows-len-yog-AMD64/) | AMD Yoga 7 14AHP9, Windows 11 | Same computer as [`ubuntu-len-yog-AMD64/`](./ubuntu-len-yog-AMD64/). README only for now |

**Package manager ranking (Linux laptops):** 1 **guix** · 2 **apt** · 3 **snap** · 4 **podman** · 5 **nix**

## Windows machine packs

| Pack | Machine | Notes |
|------|---------|-------|
| [`windows11/`](./windows11/) | Snapdragon X / **ARM64** "Yin" | ARM64 template: vendored `win_arm64` wheels · Do **not** run on x64 · [**QA/**](./windows11/QA/) |
| [`windows11-amd64-yoga/`](./windows11-amd64-yoga/) | Lenovo Yoga 7 14AHP9 / Ryzen 5 8640HS (**AMD64**) | Native pack kept. Active branch since 2026-12-19: WSL Arch · [**WSL phase**](./windows11-amd64-yoga/docs/WSL-PHASE.md) · [**QA/**](./windows11-amd64-yoga/QA/) |

- **Package manager ranking (Windows laptops):** 1 **winget** · 2 **uv** · 3 **Store/MSIX** · 4 **podman** — no native Guix.
- **Architecture guard:** ARM64 and AMD64 Windows packs are separate. Never copy ARM64 wheels or bootstrap scripts onto an x64 host (or vice versa).

**QA is use-case scoped** (not a repo-root folder): each machine pack has its own `QA/` with **Human + AI** checklists (`- [ ]` / `- [x]`, or print + pen). Born from AppArmor/reboot lessons — Qimono celebrates error → process.

The machine chart for agents is [`AGENTS.md`](./AGENTS.md). The suffix `ARM64` or `AMD64` is the computer. The prefix `ubuntu-` or `windows-` is which OS is booted.

## Continuity journal (P3–P5)

| File | Purpose |
|------|---------|
| [`JOURNAL-P3-P5.md`](./JOURNAL-P3-P5.md) | Pending work, session log, resume checklist |
| [`SD-CARD-README.md`](./SD-CARD-README.md) | Portable home on SD (mount → bootstrap → stow) |
| [`ubuntu-len-yog-AMD64/scripts/machine-discovery.sh`](./ubuntu-len-yog-AMD64/scripts/machine-discovery.sh) | Read-only host probe for new chassis / nomad |

**Guix install policy:** preferred `guix package -m …/profile-full.scm` (full list).  
Last resort: `ubuntu-len-yog-AMD64/scripts/installing-daily-use-apps.sh` (`guix install …`).  
**Warning:** a *partial* `-m` manifest **replaces** the profile and can wipe other apps.
