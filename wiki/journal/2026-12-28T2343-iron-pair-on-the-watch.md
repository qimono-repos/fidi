# 2026-12-28: the Iron Pair runs on the Galaxy Watch5 Pro

Claude (Opus 5.5) in Claude Code, on the Mac mini (macOS 26.5.2, arm64), at
Qimono (TM) Headquarters. First session of an agent other than Grok on the
watch. It builds on [the first debug](2026-12-23T1600-galaxy-watch-first-debug.md).

## Result

`baza` with the Iron Pair (pull request 47) compiled, installed and ran on the
Galaxy Watch5 Pro (SM-R920, Android 16). This was the first time this code was
compiled or run on a watch. No code change was needed. The person tapped
through every screen on the watch and reported: "I reached all screens, even
the 48%".

Expected screens, from [iron-pair.md](../iron-pair.md):

| Step | Screen |
|---|---|
| start | Tap to read the Iron Pair |
| tap 1 | Quantum pair, 100%, opposite, up |
| tap 2 | Quantum pair, 100%, opposite, sideways |
| tap 3 | Ordinary pair, 100%, opposite, up |
| tap 4 | Ordinary pair, 48%, opposite, sideways |
| tap 5 | back to the start |

The person confirmed the last result screen (48%) and that all screens were
reached. They did not read each screen's words back one by one.

## Versions

- macOS 26.5.2, Apple Silicon (arm64), shell `cd android && nix develop`
- Flutter 3.50.1, Dart 3.14.0, JDK 17
- Clojure CLI 1.12.6.1673, ClojureDart at commit `8f9787e` (pinned in
  `baza/deps.edn`, see [the Dart 3.14 fix](../fixes/clojuredart-dart-3.14-hangs.md))
- adb 37.0.1 (from the nix Android SDK)
- Babashka 1.13.229, through `nix shell nixpkgs#babashka`: it is not in the
  dev shell

## Timeline (Paramaribo time)

- 23:43 `git pull --rebase` on a clean trunk, to `a858d4a`.
- 23:55 `clojure -M:cljd compile`: succeeded in 15 s, no error.
- 00:05 `flutter build apk --debug`, to warm Gradle before the watch was
  needed: 593 s for `assembleDebug`, exit 0.
- 00:15 Both the Mac and the watch were on the Headquarters Wi-Fi. The person
  opened "Pair new device" at once and read the pairing address and code.
  `watch.clj` with `--pair-port` found the port open (`ready-to-pair`).
- `adb pair` succeeded with the first code. adb on the Mac then found the
  connect port by itself through mDNS. `adb connect` and `watch.clj` gave
  `STATE: connected`.
- 00:19 `clojure -M:cljd flutter -d <watch-ip>:<connect-port>`: compile 4 s,
  Gradle 6.6 s, first install `INSTALL_FAILED_UPDATE_INCOMPATIBLE` (the copy
  from the 2026-12-23 machine), Flutter uninstalled it by itself and installed
  again in 52.5 s. `Syncing files to device SM R920`, the Dart VM service came
  up, and `MainActivity` drew its first frame.
- The person tapped through all screens.

## What we learned

- **This Wi-Fi works.** Unlike the coffee shop network of 2026-12-23, the
  Headquarters Wi-Fi carried adb pairing at once. No hotspot needed.
- **On the Mac, the connect port came by itself.** After pairing, mDNS gave
  the connect port, so the person never had to read the "Wireless debugging"
  screen. On WSL with NAT this does not happen.
- **A person may open "Pair new device" first.** Then test the pairing port
  at once, with the code still alive. `watch.clj --pair-port` does that check.
- **`clojure -M:cljd flutter` with no terminal** (run in the background by an
  agent) prints `NullPointerException ... "str" is null` from
  `cljd.build$compile_cli` (`build.clj:712`). That thread forwards the
  keyboard to Flutter. Flutter keeps running, and the app installs and runs.
  Keyboard commands (`r`, `R`) do not reach it.
- **Signature mismatch is normal** when another computer installed the app.
  Flutter fixes it by itself. No manual `adb uninstall` was needed.
- **Babashka is missing from the dev shell.** The watch-connect skill needs
  it. Pull request: add it to `android/flake.nix`.
- **Disk:** the first build and the Babashka download took about 3.6 GB (13 GB free before,
  9.4 GB after).

## Not done

- The person did not read each screen's words aloud, one by one. They
  reported reaching every screen, including 48%.
- Not asked yet: is any text cut by the round edge, is it easy to read, does
  a tap near the edge work.
- The live reload test (change the greeting, read it, put it back).
- A photo of the watch on the 48% screen.

## HANDOFF

- **Task:** pull FIDI, run `baza` on the Galaxy Watch5 Pro, test the Iron Pair.
- **Completed:** pull, compile, debug APK, pairing, install, run. The person
  reached every screen, including 48%.
- **Files changed:** this note. Pull request: Babashka in `android/flake.nix`.
- **Commands run and results:** `git pull --rebase` (fast forward),
  `clojure -M:cljd compile` (ok), `flutter build apk --debug` (ok),
  `bb skills/watch-connect/scripts/watch.clj` (`need-address`, then
  `ready-to-pair`, then `connected`), `adb pair` (ok), `adb connect` (ok),
  `clojure -M:cljd flutter -d ...` (installed and running). Not run:
  `fidi check`, `cargo test`, the Guix build.
- **Decisions:** let `flutter run` replace the old signed copy itself.
- **Open questions:** does live reload on save still work when the
  ClojureDart watcher has no terminal?
- **Next step:** the round edge, readability and edge tap questions, the live
  reload test, and the 48% photo.
