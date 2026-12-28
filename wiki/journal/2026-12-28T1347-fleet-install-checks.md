# 2026-12-28: the fleet installer checks what it runs

Claude, cloud workspace (Ubuntu, x86_64). Asked for by Albert, part of QIM-72.

## Result

`dotfiles/fleet/install` refuses `sh` with a clear message, checks a pinned
SHA-256 for each kit file before running anything, and does nothing when the
download is cut. The 404 on qimono.online has a one-command fix that still has
to run on the VPS.

## What we learned

- `curl | sh -- --dry-run`, the documented form, never worked: `sh` takes
  `--dry-run` for a file name. The right form is `| bash -s -- --dry-run`.
- Wrapping everything in `main` is not quite enough. A last line `main "$@"`
  cut after `main` still runs, without its options, so a dry run could become a
  real one. Inside braces, `{ main "$@"; }`, every cut is a syntax error.
- The installer fetched its kit from the old `dotfiles` repository. It now
  fetches it from this monorepo, next to itself.

## Not done

- Not run for real on a clean machine: dry runs and offline tests only.
- `install.ps1` still checks nothing.
- `guix.sh` unpacks the Guix tarball as root with no hash or signature check,
  and clones the old `dotfiles` repository. `brew.sh` runs Homebrew's installer
  unpinned. The generic `ubuntu` pack has no Guix scripts, so a stranger's clean
  Ubuntu ends with a warning, not a working machine.
- The old `dotfiles` repository got commits on 2026-12-26 and 2026-12-27 that
  this monorepo does not have.

## HANDOFF

- Task: fix the three problems of `fleet/install` (QIM-72).
- Completed: bash guard, pins, cut-download safety, tests, CI job on Ubuntu and
  macOS, docs, `publish-installer.sh`.
- Files changed: `dotfiles/fleet/` (`install`, `README.md`, `QA/`, a comment in
  `install.ps1`), `dotfiles/darwin/QA/Checklist-User.md`,
  `dotfiles/vps-ubuntu/scripts/publish-installer.sh`,
  `tests/test-fleet-install.sh`, `.github/workflows/ci.yml`, `AGENTS.md`.
- Commands run and results: `bash tests/test-fleet-install.sh`, all passed;
  `shellcheck -S warning`, clean; dry run against the real GitHub URLs, exit 0.
  `publish-installer.sh` got a syntax check only: no VPS access from here.
- Decisions: none taken for Albert. The public address is still open.
- Open questions: may the installer live on GitHub as an exception to P3?
- Next step: merge, then on the VPS `sudo bash vps-ubuntu/scripts/publish-installer.sh`.
