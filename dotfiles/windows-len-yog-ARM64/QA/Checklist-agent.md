# QA — Agent checklist (windows-len-yog-ARM64)

Anti false-victory: record **evidence** (real command output), not intent. Run
in order; tick only what actually passes.

## Tier-1 CLI / editors

- [ ] `rg --version` → 1 byte match on a test string (evidence: output saved)
- [ ] `fd --version`
- [ ] `fzf --version`
- [ ] `fastfetch --version` → single-shot run OK in-prompt
- [ ] `nvim --version | Select-Object -First 1`
- [ ] `emacs --version | Select-Object -First 1`
- [ ] `oh-my-posh --version` → fresh shell renders Catppuccin prompt
- [ ] `node --version` ≥ 24; `uv --version`; `python --version` is 3.13 real build (not Store stub)

## Python / uv policy

- [ ] `$env:UV_PYTHON_PREFERENCE` = `only-system`
- [ ] `$env:UV_PYTHON_DOWNLOADS` = `never`
- [ ] `$env:UV_PYTHON` resolves to python.org build (Test-Path true)
- [ ] `uv run python` in workspace uses the pinned python

## Profile (stow analog)

- [ ] `$PROFILE` exists and is the pack copy
- [ ] Profile.d/ has 00·15·20·25·30·40·42·50 snippets
- [ ] New shell launches fastfetch once; `cls` reprints it
- [ ] `too` / `powerofff` functions defined

## Quantum (INSTALLED 2026-09-17 — qiskit 2.5.2 + rustworkx 0.18.1 win_arm64)

- [ ] `QIMONO_QUANTUM_HOME` workspace exists with pyproject.toml (qiskit under `quantum` extra)
- [ ] `uv lock` + `uv sync --extra dev` resolved (base deps: numpy/matplotlib/jupyterlab/notebook/ipykernel)
- [ ] `uv run pytest tests/smoke-tests` → **python (base) PASS; qiskit/pennylane auto-skipped** (not errors)
- [ ] `uv run python -c "import numpy, matplotlib"` (evidence) — qiskit import NOT expected until resume
- [ ] Resume gate: `scripts/install-build-toolchain.ps1` env block applies; then `uv sync --extra quantum --extra dev`

## Reboot-persistence

- [ ] After R1: fresh pwsh still renders prompt; uv policy envs persist
- [ ] After R2: smokes pass again; winget package list unchanged semantically

## SSH client (post-quantum key agreement)

Run [`../scripts/install-openssh-pqc.ps1`](../scripts/install-openssh-pqc.ps1) elevated, then a **new** shell. Evidence is command output. See [`../doc/SSH-POST-QUANTUM.md`](../doc/SSH-POST-QUANTUM.md).

- [ ] `Get-Command ssh.exe` source is `C:\Program Files\OpenSSH\ssh.exe`
- [ ] `ssh -V` is OpenSSH 10 or newer
- [ ] `ssh -G example.invalid` first `kexalgorithms` entry is `mlkem768x25519-sha256`
- [ ] No new `sshd` service was left running
- [ ] User keys under `~\.ssh` were not regenerated

## Budget/frozen flags

- [ ] `java -version` still 25.0.3 (JBR) — Java untouched
- [ ] No `gemma4:e2b` auto-pull happened (~7.2 GB) — stays deferred/manual


