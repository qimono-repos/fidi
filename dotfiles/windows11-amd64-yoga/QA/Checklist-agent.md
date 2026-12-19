# QA — Agent checklist (windows11-amd64-yoga)

Anti false-victory: record **evidence** (real command output), not intent. Run
in order; tick only what actually passes.

## P0 — Ground truth (current gate)

- [ ] `Get-CimInstance Win32_Processor` reports an **AMD64** CPU (Ryzen 5 8640HS)
- [ ] `Get-CimInstance Win32_OperatingSystem` reports build `10.0.26300`
- [ ] `Get-ComputerInfo`/CIM reports model `83DK`, RAM ≈ 7.3 GiB
- [ ] `Get-Partition -DiskNumber 0` shows p3 NTFS ≈318.8 GB and p5 ≈156.2 GB
- [ ] `scripts/machine-discovery.ps1` runs read-only and exits cleanly
- [ ] `git status --short` shows only intended docs, no host config changes

## P1 — Decisions recorded

- [x] D1 profile strategy recorded — symlink; live link applied 2026-12-02
- [x] D2 Python source + `UV_PYTHON` decision recorded — python.org 3.14
- [x] D3 JDK / Android policy recorded — install Android Studio + SDK
- [x] D4 WSL2 decision recorded — stay native
- [ ] D5 quantum workspace path chosen and exists (or explicitly deferred)
- [x] D6 LLM pull decision recorded — smaller China-based model, no `gemma4:e2b`; tag TBD

## Profile link (D1 evidence)

- [ ] `(Get-Item $PROFILE -Force).LinkTarget` is this pack's `profile-source\Microsoft.PowerShell_profile.ps1`
- [ ] Fresh `pwsh` reports `$Error.Count == 0`
- [ ] `Get-Alias qq` resolves to `qimono-quantum`
- [ ] After a repo edit to a snippet, a fresh shell sees the change without copying
- [ ] Backup restore path exists under `~/.qimono-backups/`

## P2 — Tier-1 tools (only after approval)

For each: record version and source.

- [ ] `rg --version`
- [ ] `fd --version`
- [ ] `fzf --version`
- [ ] `nvim --version | Select-Object -First 1`
- [ ] `emacs --version | Select-Object -First 1`
- [ ] `fastfetch --version`
- [ ] `oh-my-posh --version` → fresh shell renders Catppuccin prompt
- [ ] Caskaydia Cove Nerd Font present in per-user fonts
- [ ] `uv --version`; `$env:UV_PYTHON` points at a real python.org build
- [ ] `python --version` is not the WindowsApps alias

## P3 — Profile / prompt

- [ ] `$PROFILE` points at the intended file (copy or symlink — per P1)
- [ ] `Profile.d/` contains `00·15·20·25·30·40·42·50` snippets
- [ ] Missing tools cause **no errors** in a fresh shell
- [ ] `QIMONO_QUANTUM_HOME` is unset or points at an existing directory
- [ ] `too` / `powerofff` (if shipped) behave as documented

## P4 — Python / uv policy

- [ ] `$env:UV_PYTHON_PREFERENCE` = `only-system`
- [ ] `$env:UV_PYTHON_DOWNLOADS` = `never`
- [ ] `Test-Path $env:UV_PYTHON` = True
- [ ] `uv run python -c "import sys; print(sys.executable)"` uses the pin

## P5 — Quantum (x64)

- [ ] Workspace has `pyproject.toml` and locks with `uv`
- [ ] Base deps resolve (`numpy`, `matplotlib`, `jupyterlab`, `notebook`, `ipykernel`)
- [ ] `uv run pytest tests/smoke-tests` → base PASS; optional quantum tests skip cleanly
- [ ] Qiskit imports from a **`win_amd64`** wheel (evidence: package path / filename)
- [ ] No `win_arm64` wheels and no ARM64 bootstrap logic used

## P6 — Jupyter (if enabled)

- [ ] Server binds `127.0.0.1:5005` only
- [ ] Scheduled Task (if used) is named/documented and removable
- [ ] No LAN/`0.0.0.0` exposure

## P7 — Local LLM / ops

- [ ] `ollama list` recorded before/after (currently empty)
- [ ] Any model pull was explicitly approved and disk cost recorded
- [ ] No public bind; tailnet-only if exposed
- [ ] Free space checked before/after large downloads

## Reboot-persistence

- [ ] R1: fresh pwsh renders prompt; env policy persists
- [ ] R2: smokes pass again; winget package list semantically unchanged

## Frozen / guardrail flags

- [ ] Did **not** run `../../windows11/install.ps1`
- [ ] Did **not** run `../../windows11/quantum-win/bootstrap-quantum-win-offline.ps1`
- [ ] Did **not** mount or modify partition 5
- [ ] Execution policy not globally set to `Bypass`
- [ ] No secrets/tokens committed or printed
