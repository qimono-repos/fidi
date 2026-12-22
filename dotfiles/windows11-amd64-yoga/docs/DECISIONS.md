# DECISIONS — windows11-amd64-yoga

Architecture and policy decisions for this pack. **Status values:** `proposed` ·
`accepted` · `rejected` · `superseded`.

> Current bundle status: **D1–D6 accepted 2026-12-02; D7, D8 still proposed.**
> **D9 accepted 2026-12-19:** native phase halted, WSL Arch is the active branch.
> D4 stays in the record. It is superseded, not deleted.
> Accepted decisions authorize the corresponding phase work, not a blanket
> install. Large downloads and elevation still need an explicit go-ahead.

## D1 — Profile strategy: symlink to the repo (accepted)

**Context**

- EPIC-01 asks for `$PROFILE` to be a symlink to the repo.
- On this host `$PROFILE` is
  `C:\Users\qi\OneDrive\Documents\PowerShell\Microsoft.PowerShell_profile.ps1`
  — **inside OneDrive**.
- Developer Mode was off when first probed; the user enabled it on 2026-12-02.
  Symlink creation was then verified with a temporary probe.
- The existing ARM64 pack `setup-profile.ps1` **copies** files, which drifts from
  the repo.

**Decision (accepted):** the live `$PROFILE` is a symlink to
`windows11-amd64-yoga/profile-source/Microsoft.PowerShell_profile.ps1`. The
profile resolves its own link target to find `Profile.d/`, so the repo remains
the single source of truth. The live OneDrive `Profile.d/` copies are left in
place but unused; the pre-change profile and snippets were backed up to
`C:\Users\qi\.qimono-backups\profile-20261202-123219`.

**Why:** repo files stay the source of truth, edits apply immediately, and it
matches EPIC-01 literally. Developer Mode is now enabled.

**Caveats:** OneDrive may not preserve a symlink indefinitely. If the live
profile stops pointing at the repo, re-run
[`../scripts/link-profile.ps1`](../scripts/link-profile.ps1) (dry-run by
default) and restore from the backup path if needed.

**Alternatives:** loader shim (works without Developer Mode, but not what was
chosen); keep copying (drift, rejected).

## D2 — Python: python.org 3.14, pinned with `UV_PYTHON` (accepted)

**Context:** only the WindowsApps/MSIX alias is on PATH. `UV_PYTHON_PREFERENCE`
and `UV_PYTHON_DOWNLOADS` are already restrictive, but `UV_PYTHON` is unset, so
the policy cannot be enforced. The Ubuntu sibling uses **3.14.4**; winget offers
`Python.Python.3.13` (3.13.17) and should also carry a 3.14 package.

**Decision (accepted):** install **python.org 3.14** (`Python.Python.3.14`,
3.14.10 at time of writing; per-user if winget allows), then set `UV_PYTHON` to
that `python.exe`. Keep `only-system` + `never`.

**Why:** exact version parity with the Ubuntu sibling was requested. The
trade-off is that some scientific/quantum wheels may lag 3.14; if a required
wheel is missing, fall back to 3.13 and record the exception rather than mixing
interpreters.

**Alternatives:** 3.13.17 (best wheel coverage); keep the alias (rejected);
defer Python until the quantum phase.

## D3 — Android Studio + SDK: install (accepted)

**Context:** no `java`, no `JAVA_HOME`, no Android SDK. The ARM64 host freezes
JBR 25.0.3 for its own reasons; that freeze is **not** a fleet-wide rule.

**Decision (accepted):** install **Android Studio + Android SDK** on this x64
host (`Google.AndroidStudio` 2026.2.2.11; `Google.PlatformTools` 37.0.3 at time
of writing). Use Android Studio's bundled JBR rather than adding a separate
system JDK unless a tool explicitly needs one; record the actual JBR version and
any `JAVA_HOME` value. Install build-tools and the emulator as needed through
SDK Manager.

**Why:** the user selected Android tooling as a real use case for this host.
x64 is the easiest Android emulator platform; no ARM64 workarounds apply.

**Guardrails:** multi-GB download and possible elevation — approve before the
install, record disk use, and do not touch the Ubuntu partition. Do not inherit
the ARM64 JBR freeze.

## D4 — WSL2: stay native PowerShell (accepted)

**Context:** WSL is present with **no distributions**. EPIC-01 explicitly targets
"Windows 11 Native (No WSL)". Fleet default is native PowerShell. Podman Desktop
may want a WSL2 backend.

**Decision (accepted):** stay native. Do not add a distro. If Podman cannot run
without WSL2, revisit with a dedicated decision and record the disk cost.

**Why:** fewer moving parts, no duplicated Linux toolchain, matches the EPIC.
Guix parity is already covered by the real Ubuntu sibling on the same disk.

## D5 — Quantum workspace path: `$HOME\quantum` (accepted)

**Context:** `QIMONO_QUANTUM_HOME` previously pointed at
`C:\Users\qi\source\repos\qimono-repos\quantum-workspace`, which did not exist.

**Decision (accepted):** use **`C:\Users\qi\quantum`** (`$HOME\quantum`). The
user-level environment variable and the profile fallback were updated on
2026-12-02. Create the workspace there in P5, outside the `dotfiles` repo so
environments are not committed.

**Why:** short path, clear separation from the repo, and one convention only.

**Alternatives:** keep the old `source\repos\...\quantum-workspace` path
(rejected).

## D6 — Local LLM: smaller China-based model, not `gemma4:e2b` (accepted, model TBD)

**Context:** Ollama **0.40.19** is installed with **no models**. The fleet
standard model is `gemma4:e2b` (~7.2 GB). This host has **~7.3 GiB RAM** and
**~69.9 GB free** on `C:`. The user asked for a smaller China-based model,
naming **Kimi**.

**Research on Ollama (2026-12-02):**

- `kimi-k2` was retired on 2026-06-16; Kimi K2.6/K2.7/K3/K3.1 are **cloud**
  models (`$$$$`), not local weights.
- The smallest local Kimi-family option found is a community
  `Kimi-VL-A3B-Thinking` build; at usable quantization it is still likely to
  exceed this host's comfortable RAM budget.
- Therefore "Kimi" cannot be satisfied as a small local model on 7.3 GiB RAM
  without an aggressive/quality-losing quantization.

**Decision (accepted):** do **not** pull `gemma4:e2b`. Use **`qwen3:4b`**
(Alibaba Qwen 3 4B, roughly 2.5 GB) as the small China-based local model. Kimi
remains preferred in spirit, but no local Kimi variant fits this host's RAM
budget at usable quality. **No pull until the install phase explicitly approves
it.**

**Why:** 7.3 GiB RAM is tight for a model plus quantum work; 4B leaves room for
a simulator. A 7.2 GB fleet model pull is a bandwidth/disk event. Cloud Kimi is
possible but is not local and may require an account/payment.

## D7 — Elevation and package scope (proposed)

**Decision (proposed):**

- Prefer per-user installs (`winget --scope user`) for Python, uv, Oh My Posh,
  and per-user fonts.
- Elevate **only** for packages that genuinely require machine scope; approve
  each one, one at a time.
- Never set `ExecutionPolicy` to `Bypass` globally. Use a process-scoped
  `-ExecutionPolicy Bypass` only if a trusted script requires it.
- Log the exact `winget` id, scope, version, and exit code for every install.

## D8 — Package source ranking on Windows (proposed)

1. **winget** — system/CLI/GUI packages.
2. **uv** — Python tools and project environments (after P4).
3. **Store/MSIX** — only when winget has no good package.
4. **podman** — disposable heavy environments, not a general installer.

No native Guix on Windows; Guix stays on the Ubuntu sibling.

## D9 — WSL Arch phase (accepted, supersedes D4)

**Context:** On 2026-12-19 the host already runs WSL2 with an `archlinux`
distro, user `qi`, systemd, Guix 1.5.0, and Nix 2.36.1. The native Windows
toolchain was not finished. The user directed that maximum effort move to WSL,
without deleting or undoing the native pack.

**Decision (accepted):** halt the native phase and branch. Keep every native
file and decision. Make Arch WSL the place where this machine reaches fleet
parity: Guix userland, LazyVim, Oh My Posh, Emacs Evil, Qiskit, and Jupyter on
localhost. Details and tasks: [`WSL-PHASE.md`](./WSL-PHASE.md).

**Why:** the Ubuntu sibling needs a reboot. WSL gives a Linux userland on the
running Windows session. D4's reason, that Guix parity lived only on the Ubuntu
partition, no longer matches the host.

**Caveats:** WSL RAM stays capped at 4 GB unless a measurement says otherwise.
Resize the Arch disk only to grow it. Do not touch the Ubuntu partition.

## Approval record

| ID | Decision | Status | Approved by / date |
|----|----------|--------|--------------------|
| D1 | Symlink `$PROFILE` → repo profile-source | **accepted** | user / 2026-12-02 |
| D2 | python.org 3.14 + `UV_PYTHON` pin | **accepted** | user / 2026-12-02 |
| D3 | Install Android Studio + SDK | **accepted** | user / 2026-12-02 |
| D4 | Stay native, no WSL distro | **accepted** | user / 2026-12-02 |
| D5 | Quantum workspace at `$HOME\quantum` | **accepted** | user / 2026-12-02 |
| D6 | `qwen3:4b`; no `gemma4:e2b` | **accepted** | user / 2026-12-02 |
| D7 | Per-user installs, scoped elevation | proposed | |
| D8 | winget → uv → Store → podman | proposed | |
| D9 | WSL Arch phase; native pack kept | **accepted** | user / 2026-12-19 |
