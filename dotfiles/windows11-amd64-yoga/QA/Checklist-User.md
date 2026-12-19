# QA — User checklist (windows11-amd64-yoga)

Human-owned gates: approvals, elevation, reboots (R1/R2), GUI, pen ticks.

## Pre-flight (current scaffold gate)

- [ ] Confirmed this laptop is the **x64 / AMD64** Yoga (`83DK`, Ryzen 5 8640HS)
- [ ] Confirmed this is **not** the Snapdragon ARM64 "Yin" host
- [ ] Read [`../MACHINE.md`](../MACHINE.md) and [`../docs/PARITY-PLAN.md`](../docs/PARITY-PLAN.md)
- [ ] Approved scope: **docs + read-only probe + profile symlink** (no software installs yet)
- [ ] Confirmed Developer Mode is on for the profile symlink
- [ ] Confirmed the backup path under `~/.qimono-backups/` exists
- [ ] Confirmed no large model pull (`gemma4:e2b`, ~7.2 GB) will be triggered

## Before any future install phase

- [ ] Chose profile strategy: keep copied `Profile.d` **or** switch to symlinks
- [ ] Approved Python source and `UV_PYTHON` pin
- [ ] Approved JDK / Android policy (do not inherit ARM64 freeze blindly)
- [ ] Decided WSL2: stay native PowerShell, or add a distro
- [ ] Approved each winget elevation prompt individually
- [ ] Confirmed the exact quantum workspace path

## During install

- [ ] Watched the actual command output (no silent success)
- [ ] Confirmed no global `ExecutionPolicy Bypass`
- [ ] Confirmed no changes to disk partition 5 (Ubuntu ext4)
- [ ] Confirmed no secrets/tokens were printed or committed

## Post-install (R1 = fresh shell, R2 = after reboot)

- [ ] R1: open a **NEW** PowerShell — prompt renders, no errors
- [ ] R1: expected tools resolve on PATH (`rg`, `fd`, `fzf`, `nvim`, `uv`, …)
- [ ] R1: `cls` behavior is acceptable (fastfetch only if intended)
- [ ] R2: same checks pass after reboot
- [ ] R2: `ollama list` unchanged unless a pull was explicitly approved
- [ ] R2: Jupyter (if configured) still binds `127.0.0.1:5005` only

## Blocker escalation

- [ ] Any installer FAIL / exit code ≠ 0 → agent recorded it; decide retry vs defer
- [ ] Any ARM64-only requirement discovered on this x64 host → stop and re-plan
