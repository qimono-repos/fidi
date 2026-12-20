# 2026-12-19: WSL box pushes over post-quantum SSH; all fidi tests and the baza APK pass inside the box

Claude Code (Claude_at_Qimono), Arch Linux ARM on WSL2, Snapdragon Yoga
(`yin-arch`), working from the handoff of the Windows session
([2026-12-18T2057](2026-12-18T2057-windows-wsl-watch.md)).

## Result

- Git push works from the box: SSH key on GitHub, gh logged in, git-pq all
  PASS, github.com negotiated `mlkem768x25519-sha256`.
- Git 2.55.1 (the 2026-11-10 fixes) comes from Guix via `--with-version`,
  with no `guix pull`. Guix is still at the pinned `b51fd17`.
- Repos live on ext4 at `~/source/repos/qimono-repos`. Stow links and
  `QIMONO_WSL_PACK` follow that clone, and nothing points into `/mnt/c`.
- `manifest.scm` gives every fidi test dependency (PR #19). Results: MCP 7/7,
  ARANGXU 31/31, Rust 13/13, and sq-pqc smoke 11/11 (sq 1.5.1 built with
  cargo, OpenSSL 3.5.9 backend).
- `baza` built inside `qdev` (the pack's flake, Flutter 3.50.3):
  `clojure -M:cljd compile` took 61 s and `flutter build apk --debug` 70 s.
  The output was `app-debug.apk` (151 MB). The flake needed no change.
  ClojureDart came over SSH through the `insteadOf` rewrite.

## What we learned

- GnuPG 2.4 on Arch uses keyboxd, which ignores `--keyring`. Guix then
  fails on the git tarball with "No public key". The fix (a throwaway
  GNUPGHOME) is in dotfiles `scripts/git-pq/git-quantum-ready.sh` and in the
  pack's `doc/TROUBLESHOOTING.md`.
- If git-pq runs while Guix offers an older git, it runs an unpinned
  `guix pull`. Pin git in the manifest first (see the pack README, "Git push
  from the box").
- `gh ssh-key add` needs the `admin:public_key` scope:
  `gh auth refresh -h github.com -s admin:public_key`.

## Not done

- `fidi check` (builds sequoia-sq from source, hours).
- The APK was not installed on the watch this session.
- The review findings (substring PQ check in `pqc-certificate?`, MCP
  `sq_verify` without PQ enforcement, `--no-substitutes` timeout) were not
  filed as issues yet.

## HANDOFF

- **Task:** handoff from the Windows session: git push auth and identity in
  the box, ext4 clone for stow and the pack, ClojureDart APK inside `qdev`,
  plus the missing guile-json, numpy, cargo and sq.
- **Completed:** all four.
- **Files changed:** dotfiles `a70647e` on `main` (pack `guix/manifest.scm`,
  `README.md`, `doc/TROUBLESHOOTING.md`, `QA/Checklist-agent.md`,
  `scripts/git-pq/git-quantum-ready.sh`); fidi PR #19 (`manifest.scm`,
  `AGENTS.md`, this entry). Outside the repos: `~/.ssh/id_ed25519`, global
  git identity, `~/.config/guix/gpg/trustedkeys.kbx`, gh login, stow links
  restowed from ext4, sq at `~/.local/state/qimono/sq-pqc`.
- **Commands run and results:** `guix package -m` OK (git 2.55.1, gh);
  git-pq all PASS; `guix shell -m manifest.scm` with the four test suites
  all pass; `cargo install sequoia-sq 1.5.1 --features crypto-openssl` OK
  (6 min 55 s); `nix develop ... -c` cljd compile and `flutter build apk
  --debug` OK (150 s total).
- **Decisions:** keep `~/source/repos/qimono-repos` (no `~/src`); SSH key
  and gh for auth; fidi dev shell is a Guix manifest; sq through cargo
  until `sequoia-sq-pqc` is in the channel.
- **Open questions:** whether to file the review findings as issues.
- **Next step:** install the APK on the watch from the box (`adb pair`,
  `flutter run`), then ZUMI-005 AC0 relaunch test.
