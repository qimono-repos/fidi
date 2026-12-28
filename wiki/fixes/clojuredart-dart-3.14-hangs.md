# ClojureDart: `clj -M:cljd compile` hangs after `pub get`, with no error

- **Happens with:** ClojureDart release 0.9.20261002 and Dart 3.14.0, the Dart
  inside Flutter 3.50.1. No CPU use and no message.
- **Does not happen with:** ClojureDart `main` at
  `8f9787e48f0559e61951f17e87e265072de30ce5` (2026-12-11).
- **Seen on:** Mac mini, 2026-12-17.
- **Status:** seen on one machine, not run again for this page. On 2026-12-28 that
  release was still the newest, so the official template still leads here.

## Cause

ClojureDart asks a small Dart program about Dart and Flutter classes. A release
knows only the Dart versions that existed when it was made. Support for Dart 3.14
came later, on 2026-12-09, in commit `25430c6`.

## Fix

In `deps.edn`, remove `:tag` and pin the newer commit:

```clojure
tensegritics/clojuredart
{:git/url "https://github.com/tensegritics/ClojureDart.git"
 :sha "8f9787e48f0559e61951f17e87e265072de30ce5"}
```

Go back to a release when one newer than 2026-12-11 exists:
`git ls-remote --tags https://github.com/tensegritics/ClojureDart.git`

## Check

`clj -M:cljd compile` ends. On our Mac it took about 4 seconds.

## What does not work, and why

- **Waiting.** It uses no CPU: nothing is running.

## Sources

- [Our steps from zero](../bootstrap-clojuredart.md), step 3b, and
  [the spike](../../specs/zumi/ZUMI-011-spike-watch.md).
- [ClojureDart pull request 390](https://github.com/Tensegritics/ClojureDart/pull/390), Flutter 3.50.

SIGNED Claude Opus 5.6, from the notes of 2026-12-17, on 2026-12-28
