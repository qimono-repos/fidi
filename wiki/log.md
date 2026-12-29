# Log

Append-only. One entry per operation: `## [YYYY-MM-DD] op | title`.

## [2026-12-21] refactor | docs/ becomes wiki/

Renamed with `git mv` and updated the paths that pointed to it, following
FUNDAMENTO P11 and P12. Added README, index and log. Page contents are unchanged.

## [2026-12-21] refactor | FIDI becomes a group monorepo

Asked for by Albert Gruning. ARANGXU, ZUMI, dotfiles merged with full history, one folder each.

## [2026-12-23] merge | trunk into the group monorepo

Merged trunk (watch debug and live reload, artwork, assets, the MCP how-to)
into the monorepo branch. New pages from trunk moved into wiki/, and their
links from docs/ to wiki/. Added watch-debug-live-reload to the index.

- 2026-12-28: first fix record (`fixes/qiskit-2.6-static-tls.md`), and the README explains why there is no QUANTUM-READY.md yet.
- 2026-12-28: the Iron Pair README became linked notes: `iron-pair`, `looking-sideways`, `one-qubit-per-iron`, `python-scripts-with-uv`.
- 2026-12-28: ARANGXU runs with uv and a committed `uv.lock`; `python-scripts-with-uv` covers projects too.
- 2026-12-28: nine linked notes on post-quantum cryptography, starting at `post-quantum-map`, asked for by Albert in the review of pull request 49. The Rust docs link to them.
- 2026-12-29: `pq-memory`: the probe's results are kept in git, with MongoDB as a copy that we can lose. Asked for by Albert.
- 2026-12-29: the first photo of a Qiskit result on our watch, in `iron-pair` and the journal.
