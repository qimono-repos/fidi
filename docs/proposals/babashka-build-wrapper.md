# Proposal: a Babashka wrapper around the ZUMI build commands

Status: **proposed**, 2026-12-17. Albert proposed it after the first
ClojureDart run on the watch (ZUMI-011). Nothing here is a decision until it
moves to `docs/plan.md`.

## Summary

Wrap the commands of `docs/bootstrap-clojuredart.md` (`nix develop`,
`clj -M:cljd init|compile|flutter`, `flutter devices`) in one
[Babashka](https://babashka.org) script, for example `bb zumi run`. Before
each step the script checks that the step can succeed, and it turns the known
silent failures into one clear message saying what to do.

## Why

On 2026-12-17, getting "Say Hello to Qimono" onto the watch took several
retries. Most failures had a basic cause and a confusing symptom:

| What happened | What we saw | What a check could have said |
|---|---|---|
| ClojureDart release too old for Dart 3.14 | `Compiling cljd.core to Dart 3`, then nothing for minutes, 0% CPU | "analyzer 6.x found: pin ClojureDart main (Step 3b)" |
| Disk almost full (734 MB free) | `symlink error`, `do not know how to unpack source archive` | "Only 0.7 GB free; the first build needs about 8 GB" |
| Flutter wants NDK 28.2, the Nix SDK has 27 | `sdkmanager … non-zero exit value 1` | "flutter.ndkVersion is 28.2.13676358; add it to android/flake.nix" |
| `nix develop` failed, so we were not in the shell | `command not found: flutter`, `Unable to locate a Java Runtime` | "You are not in the ZUMI shell: cd android && nix develop" |
| `:main` did not match the file's `ns` | (would have been `No such namespace`) | "deps.edn :main is qimono.baza but no src/qimono/baza.cljd" |
| Old dev shell still open in another tab | `nix-collect-garbage` left the old SDK (3.2 GB) | "The old SDK is still in use by an open shell" |
| `sed -i ''` inside the shell (GNU sed) | `sed: can't read : No such file or directory` | not needed if the script edits files itself |

Out of the box, Flutter and Gradle print a lot, but they don't say which of
these it was.

## What the script would check (first version)

1. We are inside the ZUMI shell (`ZUMI` environment marker, `flutter` and
   `java` on `PATH`).
2. Free disk space is above a threshold (start with 8 GB, adjust it from
   measurements).
3. `deps.edn`: the ClojureDart sha is known to support the shell's Dart
   version; `:main` matches a file under `src/`.
4. The NDK and build-tools versions Flutter asks for (`FlutterExtension.kt`)
   are in the Nix SDK.
5. The watch is listed by `adb devices` (and not `offline`).
6. While running: a watchdog warns when `java` and `dartvm` stay at 0% CPU
   for more than a minute.

## Why Babashka

- It is Clojure, so the team uses one language, and the scripts can read
  `deps.edn` as data (EDN) instead of parsing text.
- It starts in milliseconds and is a single binary. It would be added to
  `android/flake.nix`.

## Open questions

- Is the language rule (`docs/proposals/language-rule.md`) fine with
  Babashka for tooling? It is Clojure, but a separate runtime.
- Where does it live: `android/bb.edn` with tasks, or `scripts/`?
- Do we keep the plain commands documented as well? (Recommended: yes, the
  docs teach what the script automates.)
- The disk threshold and the 0%-CPU timeout should come from measurements,
  not guesses.
