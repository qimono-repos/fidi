# AGENTS.md — working on FIDI

Rules for any AI agent or human contributor (Claude, ChatGPT, Gemini, Grok,
local models, people). `CLAUDE.md` points here.

This repository is the **quantum-ready libre suite** by Qimono (TM)
(FIDI = Esperanto *fidi*, "to trust"). It is a monorepo on branch `trunk`:
the Guix channel and FIDI's Guile runtime at the root, suite members in
subfolders (today: `arangxu/`, which has its own `AGENTS.md` for its code,
and the Rust workspace `rust/`).

## The FIDI group

This repository is the FIDI group monorepo ([Linear initiative](https://linear.app/qimono-workspace/initiative/fidi-06de30204be3)).
Members live in their own folders: `arangxu/` (ARANGXU), `specs/zumi/` (ZUMI), `dotfiles/` (dotfiles).
GitHub only runs workflows in the root `.github/workflows/`; a member's own
`.github/` folder is inert. No submodules, no subtrees.

## Qimono (TM) rules

This repository follows [FUNDAMENTO](https://github.com/qimono-repos/fundamento),
the policies of Qimono (TM). Read its `AGENTS.md` first.
If the human says "TS" or "troubleshooting", follow policy P10 at once.
Project knowledge: [wiki/index.md](wiki/index.md).
Work is tracked in Linear, team QIM, initiative FIDI (policy P13).

## Core principles

1. **Hard fail.** If the post-quantum signature does not verify, the build must fail.
2. **Declarative.** Adding the package or channel is enough; no extra manual commands.
3. **Composable.** Expose utilities (`pqc-verified-origin`) so other developers can join the Qimono (TM) quantum-ready badge with minimal effort.
4. **Full CLI.** Use the full `sequoia-sq` CLI so MCP tools can expose its commands.
5. **Guix-first.** The primary delivery vehicle is the Guix channel `qimono-guix-channel`.
6. **Honest status.** "Quantum-ready" is always computed, never a constant string. Quantum-safe (signatures) and quantum-capable (runs quantum algorithms) are different claims and are never mixed up.
7. **Build from signed releases.** Guix packages use signed release tarballs, not the channel tree, because channel authentication is classical only.
8. **Q-day game.** Design as if a quantum computer exists today and every harvestable session is harvested (`wiki/threat-model-qday.md`). Classical signatures and classical key exchange count for nothing.
9. **Fail fast, never fall back.** Never add a classical fallback (key exchange group, signature, substitute, skipped check). Missing post-quantum support is an error.

## Languages

- FIDI's own code (channel, utilities, runtime, MCP server) is **Guile**.
- Suite members may use other languages where the ecosystem requires it
  (ARANGXU uses Python for NumPy and SciPy). The proposed Qimono (TM)
  language rule is in `wiki/proposals/language-rule.md` (not yet adopted).
- Everything shipped through the Guix channel builds from source in Guix
  (so no JVM/Gradle there: Guix cannot build modern Kotlin from source).
  Other parts of the repo (CI, `lab/`, wiki, specs, and `android/`, shipped
  through F-Droid) are outside the channel and never become Guix packages.
  Never commit build outputs (APK, AAB, jars, `build/`).

## Key files

- `.guix-channel`, `.guix/modules/fidi/packages/*.scm`: channel, packages, `pqc-verified-origin`, pinned certificate
- `guile/fidi/check.scm`: computed suite status; `guile/fidi/mcp.scm`: MCP server
- `bin/fidi`: `fidi check [--json]`, `fidi mcp`, `fidi version`
- `Qimono-quantum-ready-badge.md`: badge level 1 criteria
- `wiki/plan.md`: agreed decisions and phases; `wiki/proposals/`: ideas not adopted yet
- `wiki/journal/`: dated session logs (what happened); how-to pages stay in `wiki/`
- `wiki/machine-budget.md`: disk and swap to plan before setting up or reinstalling a machine
- ZUMI toolchain: `android/flake.nix` on the Mac and on Windows in Arch on WSL2 (`wiki/wsl-arch-setup.md`); native Windows fallback `android/windows-native/` (`wiki/windows-zumi-setup.md`)
- `wiki/key-policy.md`, `wiki/release.md`, `wiki/licensing.md`
- `wiki/threat-model-qday.md` (design basis), `wiki/attestation.md`, `wiki/howto-package-sequoia-sq-pqc.md`
- Qimono (TM) startup policies: `qimono-repos/fundamento`

## Style

- Scheme / Guile for Guix and FIDI code. Prefer the word **utility** over "helper".
- Comments explain *why* a phase or procedure exists.
- Small, focused modules. Standard output of `fidi mcp` is protocol data only; logs go to stderr.
- Write "Qimono (TM)" in prose. Do not name people other than Albert Gruning; use roles or `[NAME]`.
- No em dashes or double dashes in new prose (existing branding text by Albert stays as he wrote it).
- Dates and times in Paramaribo time (UTC-3).
- Images belong to their product, not to `wiki/`: FIDI's in `assets/`, ZUMI's
  in `zumi/assets/`. Each has `components/` (one file per element: bird,
  background, wordmark, logotype) and `compositions/` (finished pictures with
  a `.layers.md`). A `.prompt.txt` or `.pending.md` with no image is a
  pending asset (`assets/README.md`). Never generate the Qimono (TM)
  logotype: copy the official file.

## Security

- Never commit secret keys, revocation certificates, `*.key`, or local `*.sig` experiments. Only the public certificate goes in `keys/`.
- The release secret key never touches a networked machine (wiki/key-policy.md).

## Commits and verification

- Agent commits use the author `Claude_at_Qimono <claude@qimono.vip>` unless the human committing says otherwise.
- Dev shell with every test dependency: `guix shell -m manifest.scm` (Guile, guile-json, NumPy, SciPy, Rust, and the inputs to build a post-quantum `sq`; the file says how, until `sequoia-sq-pqc` is in the channel).
- Tests: `bash tests/test-fleet-install.sh` (fleet installer, offline), `cd rust && cargo test` (Rust workspace, offline TLS servers), `guile -L guile tests/test-mcp.scm`, `guile -L guile tests/sq-pqc-smoke.scm` (needs a PQ-capable sq) and, for ARANGXU, `cd arangxu && python3 -m unittest discover -s tests`.
- Report exactly what ran. Say plainly what could not be verified (for example Guix package definitions when no `guix` is available).
- Finish substantial work with a HANDOFF block (Task, Completed, Files changed, Commands run and results, Decisions, Open questions, Next step), written into a new session file in `wiki/journal/` named by the session's start time (`YYYY-MM-DDTHHMM-topic.md`, Paramaribo time; rules in `wiki/journal/README.md`).
