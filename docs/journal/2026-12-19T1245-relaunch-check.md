# 2026-12-19: a relaunch check for the watch app, not yet run on a watch

Claude (Opus 5.5) in a cloud chat, for Albert Gruning. No watch and no
Flutter toolchain in that workspace.

## Result

`android/relaunch_check.clj` closes and restarts the app on the watch and
names what happened. **The relaunch bug itself is still open**: nobody has run
the check on the Galaxy Watch5 Pro yet.

## What we learned

- `baza/` has a phone manifest, with no watch declaration. Whether that
  matters for relaunch is unknown; the Tile plugin asks for it
  ([ZUMI-005](../../specs/zumi/ZUMI-005-wear-os.md)).

## Not done

- No build and no device test.
- Tile, complication and haptic: not started.

## HANDOFF
- Task: ZUMI-005 task 1, relaunch.
- Completed: the check script, and how to run and read it in the spec.
- Files changed: `android/relaunch_check.clj`,
  `specs/zumi/ZUMI-005-wear-os.md`, this entry.
- Commands run and results: the script against a fake `adb` (Clojure 1.11,
  Linux): started, crashed, no process, running behind, no watch and app not
  installed were each reported correctly. Nothing ran on a real watch.
- Decisions: the manifest stays unchanged until the first run.
- Open questions: why the app does not start from the app list.
- Next step: on the Windows laptop (Arch on WSL2), which installed the app
  last ([previous entry](2026-12-18T2057-windows-wsl-watch.md)), run the check
  with the debug build, then the release build, and fix what it names.
