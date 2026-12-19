# windows11-amd64-yoga

Machine pack for the **Qimono Windows 11 x64 host on the Lenovo Yoga 7 14AHP9** —
the Windows sibling of [`ubuntu-len-yog-AMD64/`](../ubuntu-len-yog-AMD64/).

> **This is a different machine from `windows11/`.**
> `windows11/` targets the Snapdragon/X ARM64 host "Yin". Do **not** run its
> scripts here: `windows11/quantum-win/bootstrap-quantum-win-offline.ps1:11–14`
> hard-fails on non-`Arm64`, and its vendored wheels are `win_arm64`.
> On this AMD host, Qiskit/Rustworkx should use ordinary `win_amd64` wheels.

| Field | Value |
|-------|-------|
| Host | `DESKTOP-2LIJ1AP` (Windows user `qi`) |
| Chassis | Lenovo Yoga 7 2-in-1 14AHP9, model `83DK` |
| CPU | AMD Ryzen 5 8640HS w/ Radeon 760M — **x64 / AMD64** |
| OS | Windows 11 Home Single Language, build `10.0.26300` |
| Disk | `C:` ≈318.8 GB NTFS + unlettered ≈156.2 GB partition (Ubuntu ext4, see sibling pack) |
| Shell | PowerShell 7 (`pwsh` 7.6.10) |
| Package manager ranking | 1 **winget** · 2 **uv** · 3 **Store/msix** — no native Guix |
| Status | **Native phase halted 2026-12-19.** Active branch: WSL Arch. Native pack kept. See [`docs/WSL-PHASE.md`](docs/WSL-PHASE.md) |

## Goal

Bring the Windows side of this dual-boot laptop as close as practical to the
`ubuntu-len-yog-AMD64` pack, while respecting the Qimono rules:

- one pack per machine/chassis/arch;
- thin, idempotent, non-destructive scripts;
- read-only discovery before any install;
- Human + AI QA with evidence and R1/R2 reboot checks;
- public repo with no secrets;
- approve big downloads (especially models) explicitly.

## Parity map (mirrored from `ubuntu-len-yog-AMD64`)

| Linux AMD64 item | Windows x64 target | Status here |
|------------------|--------------------|-------------|
| Guix profile / `profile-full.scm` | winget manifest + project-local `uv` envs | planned; no Guix on Windows |
| `stow-source/` + `.zshrc.d/*.zsh` | `Profile.d/*.ps1` loaded by a thin `$PROFILE` | ✅ `$PROFILE` symlinked to this pack; snippets quiet when tools are absent |
| `rg` · `fd` · `fzf` · `nvim` · `emacs` · `fastfetch` | winget | **MISS** on this host |
| Oh My Posh + Catppuccin | winget `JanDeDobbeleer.OhMyPosh` | **MISS**; theme not found |
| Caskaydia Cove Nerd Font | per-user TTFs | not verified |
| Python + `uv` policy | real python.org CPython + `UV_PYTHON` pin | **MISS**; only WindowsApps/MSIX alias |
| Jupyter on `127.0.0.1:5005` | Scheduled Task + `uv run jupyter lab` | planned, not registered |
| Qiskit / PennyLane / Q# | `uv` + stock `win_amd64` wheels | no workspace yet; easy path on x64 |
| Ollama + local model | Ollama runtime present, model absent | planned `qwen3:4b` (~2.5 GB); no `gemma4:e2b` |
| `machine-discovery.sh` | [`scripts/machine-discovery.ps1`](scripts/machine-discovery.ps1) | ✅ read-only probe |
| Per-pack Human + AI QA | [`QA/`](QA/) | ✅ scaffolded |
| Network budget monitor | planned local copy | not yet created here |

## What is deliberately different from the ARM64 Windows pack

- **No vendored `win_arm64` wheels**, no llvm-mingw/gnullvm source builds, no
  Rust toolchain rescue — x64 has upstream wheels.
- **No inherited Java freeze.** The ARM64 host is the reference for JBR 25.0.3;
  this host has no `JAVA_HOME` and no Android SDK. Decide policy explicitly
  before installing any JDK (see [`docs/PARITY-PLAN.md`](docs/PARITY-PLAN.md)).
- **WSL2 is installed but has no distro.** The fleet default is native
  PowerShell, "no WSL"; using WSL for Guix parity is an open decision, not a
  default.
- **Fleet bootstrap baseline only so far:** Git, Terminal, Bun, opencode,
  VS Code/Insiders, Ollama and Podman Desktop are present; the tier-1 parity
  tools are not.

## Quick start (read-only)

```powershell
cd dotfiles/windows11-amd64-yoga
pwsh -NoProfile -File .\scripts\machine-discovery.ps1
```

Then read [`MACHINE.md`](MACHINE.md), [`docs/PARITY-PLAN.md`](docs/PARITY-PLAN.md)
and the checklists in [`QA/`](QA/). **Nothing in this pack installs software yet.**

## Documentation index

| Doc | Purpose |
|-----|---------|
| [`MACHINE.md`](MACHINE.md) | Live host snapshot and refresh commands |
| [`docs/PARITY-PLAN.md`](docs/PARITY-PLAN.md) | Phased plan, open decisions, definition of done |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | P1 decision record (proposed → accepted) |
| [`QA/`](QA/) | Human + AI checklists (R1 fresh shell, R2 reboot) |
| [`../ubuntu-len-yog-AMD64/`](../ubuntu-len-yog-AMD64/) | Linux sibling on the same chassis |
| [`../windows11/`](../windows11/) | Separate ARM64 "Yin" pack — do not mix |
