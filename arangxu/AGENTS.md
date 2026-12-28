# AGENTS.md

Rules for any AI agent or human contributor working in this repository
(Claude, ChatGPT, Gemini, Grok, local models, people).

## Project purpose

ARANGXU lives in `arangxu/` of the FIDI monorepo (`qimono-repos/fidi`, branch
`trunk`). The repository-wide rules in `../AGENTS.md` apply too; this file adds
the rules for ARANGXU's Python code.


ARANGXU by Qimono (TM) finds lowest-energy arrangements (molecular ground
states, robot-fleet routes) with classical and quantum solvers side by side.
Read `README.md` and `SPEC.md` first. For implementation work, read the task
spec you were given in `specs/` and follow it. If the task spec and `SPEC.md`
disagree, stop and report the conflict instead of choosing silently.

## Workflow

- Spec-driven: Claude writes specs, a local model or a person implements them.
  Implement one task spec at a time and keep changes inside its scope.
- Inspect the working tree, the relevant code, tests and specs before editing.
- Small, focused changes. No unrelated refactors.
- No new runtime dependency beyond Python >= 3.11, NumPy and SciPy unless a
  spec explicitly adds it. Optional SDKs go into extras and are imported lazily.
- Default branch is `trunk` (FIDI monorepo).

## Commits

- Author identity for agent commits: `Claude_at_Qimono <claude@qimono.vip>`
  (as the author, not only as a co-author), unless the human committing says otherwise.
- Do not commit unless the task asks for it.
- Never commit private keys, tokens or `*.sig*` files from local experiments.

## Writing rules for docs, comments and messages

- Write "Qimono (TM)" whenever Qimono is mentioned in prose.
- Do not name people other than Albert Gruning in this repository, in issues
  or in commit messages. Use roles ("a reviewer", "a teammate") or `[NAME]`.
- No em dashes or double dashes in prose; use commas, colons or parentheses.
- Dates and times use Paramaribo time (America/Paramaribo, UTC-3).
- Plain, direct English. Keep Albert's own wording when editing his text.

## Correctness rules

- Follow the conventions in `SPEC.md` section 3 exactly (qubit order, Pauli
  label order, units, seeds). Tests must pin them.
- Never type reference numbers from memory into tests or docs. Compare against
  the engine's exact solver or fixture provenance.
- Distinguish exact statevector values, finite-shot estimates, simulators and
  hardware in every output.
- No claims of quantum advantage.
- JSON output never contains NaN or Infinity.
- Standard output of `bridge` and `mcp` is protocol data only; logs go to stderr.

## Environment

- Guix fleet: `guix shell -m manifest.scm` gives Python, NumPy and SciPy built
  by Guix. Do not install NumPy or SciPy wheels with pip on Guix; do not export
  `LD_LIBRARY_PATH=$GUIX_PROFILE/lib`; do not hard-code `/gnu/store` paths.
- Other systems: `uv run <command>`. Versions are in `uv.lock`; after changing
  `pyproject.toml`, run `uv lock` and commit both.
- Tests use the standard library `unittest`:
  `uv run python -m unittest discover -s tests -v` (on Guix, `python3 -m unittest ...`)
- Post-quantum steps need OpenSSL >= 3.5 (`openssl version`) and, for RFC 9980,
  Sequoia `sq`/`sqv` built with an OpenSSL >= 3.5 backend.

## Verification and final report

Run the most relevant tests for what you changed and report exactly what ran.
Do not claim a command passed unless it actually ran and passed. If a
prerequisite is missing, say what remains unverified.

Finish every task with a handoff:

```
HANDOFF
Task:
Completed:
Files changed:
Commands run and results:
Decisions:
Open questions:
Next step:
```
