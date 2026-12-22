# PARITY-PLAN — windows11-amd64-yoga

Phased plan to bring the Windows x64 side of this Yoga as close as practical to
[`../../ubuntu-len-yog-AMD64/`](../../ubuntu-len-yog-AMD64/), without violating
Qimono fleet rules:

- one pack per machine / chassis / architecture;
- **winget rank 1**, `uv` rank 2, Store/MSIX rank 3 — no native Guix on Windows;
- thin, idempotent, non-destructive scripts;
- read-only discovery before any install;
- Human + AI QA with evidence and R1/R2 reboot checks;
- public repo, **no secrets**; LLM endpoints tailnet-only;
- large downloads (especially models) are explicit, human-approved actions.

> **Status: planning only.** This pack has not installed or changed anything on
> the host. `README.md` and `MACHINE.md` are the current ground truth.

## Reference machines

| Machine | Role |
|---------|------|
| [`ubuntu-len-yog-AMD64`](../../ubuntu-len-yog-AMD64/) | Same chassis/CPU, Linux. Parity reference for **tool list and use cases**, not package manager. |
| [`windows11`](../../windows11/) | **Different machine**: Snapdragon/X ARM64 "Yin". Do not run its scripts here; its wheels are `win_arm64` and its bootstrap hard-fails on non-`Arm64`. |

## Phases

### P0 — Ground truth (done)

- [x] Read-only host probe recorded in [`../MACHINE.md`](../MACHINE.md).
- [x] Disk map confirmed against the Ubuntu sibling (`p3` NTFS, `p5` ext4).
- [x] Architecture confirmed **AMD64**, not ARM64.
- [x] Missing tools and broken profile assumptions documented.

### P1 — Decisions before install (mostly done)

Full evidence and approval record: [`DECISIONS.md`](./DECISIONS.md).

- [x] D1 profile strategy — **accepted:** symlink `$PROFILE` → repo `profile-source` (live link applied 2026-12-02)
- [x] D2 Python source — **accepted:** python.org 3.14 + `UV_PYTHON` pin
- [x] D3 JDK / Android — **accepted:** install Android Studio + SDK (bundled JBR; no ARM64 freeze)
- [x] D4 WSL2 — **accepted:** stay native, no distro
- [x] D5 quantum workspace path — **accepted:** `$HOME\quantum` (env updated)
- [x] D6 LLM — **accepted:** `qwen3:4b`, no `gemma4:e2b`
- [ ] D7 elevation / package scope — proposed: per-user, scoped
- [ ] D8 package source ranking — proposed: winget → uv → Store → podman

### P2 — Tier-1 CLI and editors

Target parity with the Linux pack's daily tools:

| Tool | Preferred source | Notes |
|------|------------------|-------|
| `rg` (ripgrep) | winget | `BurntSushi.ripgrep.MSVC` |
| `fd` | winget | `sharkdp.fd` |
| `fzf` | winget | `junegunn.fzf` |
| `nvim` | winget | `Neovim.Neovim` |
| `emacs` | winget | confirm package id on x64 |
| `fastfetch` | winget | `Fastfetch-cli.Fastfetch` |
| `oh-my-posh` | winget | `JanDeDobbeleer.OhMyPosh` |
| Caskaydia Cove Nerd Font | per-user TTF | no admin if installed per-user |
| `uv` | winget or official installer | prefer winget; verify signature/source |
| Node | already present (`v26.2.0`) | do not replace without reason |
| Bun | already present (`1.3.14`) | winget package |

Rules:

- One command per tool, visible output, no silent chaining.
- Re-run must be a no-op (winget `--id --exact --accept-*` semantics).
- Record actual versions in QA; "installed" is not evidence.

### P3 — Shell profile and prompt (in progress)

- [x] Copy the numbered snippets into this pack's `profile-source/` (from the ARM64 pack, then adapted).
- [x] Make missing-tool paths quiet: `Get-Command -ErrorAction Ignore`; no SSPI/agent start when disabled; fresh shell reports `$Error.Count == 0`.
- [x] Create [`../scripts/link-profile.ps1`](../scripts/link-profile.ps1) (dry-run default, backup + verify).
- [x] Link live `$PROFILE` → `profile-source/Microsoft.PowerShell_profile.ps1` (2026-12-02).
- [ ] Ship a Catppuccin theme for Oh My Posh and verify it renders on a **fresh** PowerShell (R1) after install.
- [ ] Keep `cls` / `clear` fastfetch behavior only if it does not slow startup.
- [ ] Decide whether to remove or keep the now-unused OneDrive `Profile.d/` copies.
- [ ] `ssh-agent` is currently disabled; enabling it is a separate decision
      (security + convenience trade-off).

### P4 — Python and `uv`

- Install a real python.org CPython; never rely on the WindowsApps alias.
- Set `UV_PYTHON` to that interpreter and keep:
  - `UV_PYTHON_PREFERENCE=only-system`
  - `UV_PYTHON_DOWNLOADS=never`
- Create project-local envs only; no global `pip install` sprawl.
- Verify `uv run python -c "import sys; print(sys.executable)"` points at the pin.

### P5 — Quantum stack (x64 advantage)

- Create the workspace at **`C:\Users\qi\quantum`** (see D5).
- Use stock **`win_amd64`** wheels for Qiskit / rustworkx / PennyLane.
- No vendored ARM64 wheels, no llvm-mingw/gnullvm build toolchain, no Rust
  source rescue unless a specific package actually lacks an x64 wheel.
- Smoke tests: base deps first, then quantum extras; auto-skip missing optional
  stacks rather than erroring.
- Q# / .NET: only if a concrete use case needs it; record SDK version.

### P6 — Jupyter

- Preferred: project-local `uv run jupyter lab`.
- Bind `127.0.0.1:5005` only.
- If a Scheduled Task is used, make it idempotent and easy to remove; document
  the exact task name.
- Never expose Jupyter on `0.0.0.0` or the LAN.

### P7 — Local LLM / ops

- Ollama runtime is present; **no models**. Pulling `gemma4:e2b` is a manual,
  budget-approved step.
- Tailnet-only exposure; no public bind.
- Record disk cost and free space before/after any pull.
- Optional: network budget monitor (local copy of the Linux pack's approach).

### P8 — Docs and fleet CI

- Keep this pack's docs consistent with reality after each phase.
- Separately fix [`../../windows11/`](../../windows11/) drift: its README/MACHINE/
  QA claim Qiskit is installed while build docs, `install-quantum.ps1` and smoke
  tests still say deferred; `pyproject.toml` name (`quantum-win`) disagrees with
  `install-quantum.ps1` (`quantum-workspace-win`).
- Add a lightweight CI/doc check so Windows packs cannot silently drift.

## Open decisions (blockers for install)

| # | Decision | Why it blocks |
|---|----------|---------------|
| 1 | Symlink vs copy for `$PROFILE` / `Profile.d` | Determines whether repo edits reach the live shell |
| 2 | Real Python source + `UV_PYTHON` pin | `uv` policy is currently unenforceable |
| 3 | JDK / Android policy | Avoid inheriting an ARM64-only frozen choice |
| 4 | WSL2: stay native or add a distro | Affects Guix parity and Podman/virtualization |
| 5 | Quantum workspace path | `QIMONO_QUANTUM_HOME` points at a missing directory |
| 6 | LLM model pull approval | ~7.2 GB and RAM pressure on a 7.3 GiB host |
| 7 | Elevation policy for winget packages | Some installers require admin |

## Definition of done (per phase)

A phase is done only when:

1. the human-approved commands ran with visible output;
2. the agent recorded **real evidence** (versions, paths, exit codes);
3. a **fresh** PowerShell still behaves correctly (R1);
4. after reboot, the same checks pass again (R2) where persistence matters;
5. docs (`README.md`, `MACHINE.md`, this plan) match the host;
6. no secrets, tokens, or private hostnames were committed.

## Guardrails

- Do **not** run `../windows11/install.ps1` here: it is admin/WSL2-oriented and
  can trigger a large Ollama model pull.
- Do **not** run `../windows11/quantum-win/bootstrap-quantum-win-offline.ps1`:
  it hard-fails on non-`Arm64` and vendors ARM64 wheels.
- Do **not** mount or modify disk partition 5 (Ubuntu ext4) from Windows.
- Do **not** change `ExecutionPolicy` to `Bypass` globally; scope it per process
  if a script truly needs it.
