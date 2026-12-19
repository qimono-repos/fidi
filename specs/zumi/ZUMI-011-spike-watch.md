# ZUMI-011: Spike, ClojureDart on a physical Galaxy Watch 5

Status: closed 2026-12-17 (accepted by Albert; AC1 met, AC2 to AC4 not built, AC5 partial)
Milestone: M2 (blocks ZUMI-004 and ZUMI-005)
Depends on: nothing

## Why

FUNDAMENTO P1 records ZUMI as ClojureDart "to be confirmed by a spike". No
public ClojureDart-on-a-watch project was found (2026-12-15): this proves the
Lisp route, or tells us early that it does not hold.

## Rules of the spike

- **Physical devices only. No emulators.** The spike is done when the app
  works on the physical watch, not on a simulator.
- Development machine: the Mac mini. The watch is paired once with the Pixel
  (Galaxy Wearable app), then reached directly from the Mac over Wi-Fi:
  Developer options, ADB debugging, Wireless debugging, `adb connect`.
- Toolchain: pinned Nix development shell in `android/` (Flutter, Dart,
  Android SDK command-line tools) plus Clojure. No Android Studio, no Kotlin
  of our own.

## Scope

On the small Galaxy Watch 5:

1. A ClojureDart Flutter app that starts and shows one screen.
2. One Tile (static text from Dart through `wear_os_tiles`).
3. One complication (short text).
4. One haptic pattern from the grammar (warning: two taps) with `haptic_kit`.

## Acceptance criteria

- [x] AC1 `flutter run` from the Mac installs and starts the app on the
      physical watch over wireless ADB.
- [ ] AC2 The Tile can be added on the watch and shows text set from
      ClojureDart.
- [ ] AC3 The complication can be added to a watch face and shows text set
      from ClojureDart.
- [ ] AC4 The haptic pattern plays on the watch; `arePrimitivesSupported`
      result recorded for the Galaxy Watch 5.
- [ ] AC5 Findings written here: build time, APK size, start-up time,
      anything that needed Kotlin.

## If it fails

Record why, and reopen the P1 use case for ZUMI (Kotlin and Compose for the
part that failed).

## Findings (2026-12-17)

Decision: Albert accepted the spike as done on 2026-12-17. The ClojureDart
app runs on the physical watch and can be shown to candidate users and
clients, which proves the Lisp route for ZUMI. **AC2 (Tile), AC3
(complication) and AC4 (haptic) were not built in this spike** and are still
open: they need a follow-up issue, or go into ZUMI-005 and ZUMI-006.

- **Device:** Galaxy Watch5 **Pro** (SM-R920), Android 16 (API 36), not the
  small Galaxy Watch 5 named above. Paired directly from the Mac over
  wireless debugging (`adb pair`), not via the Pixel
  (`docs/pair-wear-os-watch.md`).
- **App:** `baza/` (Esperanto for "basic"), namespace `qimono.baza`, a
  black screen with the text "Say Hello to Qimono". Steps from zero:
  `docs/bootstrap-clojuredart.md`.
- **Toolchain:** Flutter 3.50.1, Dart 3.14.0, JDK 17, Clojure CLI
  1.12.6.1673, Android Gradle plugin 9.3.1, Gradle 9.5.0, from
  `android/flake.nix`.
- **ClojureDart version:** the latest release (0.9.20261002) hangs silently
  with Dart 3.14. We pin `main` at `8f9787e` (2026-12-11, "support for dart
  3.14"). Move back to a release when one newer than 2026-12-11 exists.
- **Nix SDK:** needed NDK `28.2.13676358` (Flutter's `ndkVersion`) and
  build-tools 36.0.0 in the flake; the read-only SDK can't download them.
- **Compile time:** ClojureDart to Dart for this app, about 4 s.
- **APK size:** debug APK 56 MB (`app-debug.apk`, 58,225,181 bytes). A
  debug build includes the JIT and debug symbols; the release size is not
  measured yet.
- **Gradle build time and start-up time:** not measured.
- **Kotlin:** none written. `flutter create` generates a one-line
  `MainActivity.kt`, unchanged.
- **Open issue, relaunch:** after closing the app on the watch, opening it
  again from the app list did not start it (the app shows with the default
  Flutter icon). Not investigated. A first thing to try: a release build
  (`flutter run --release`), to rule out behaviour of debug builds; then
  `adb logcat` while opening the app.
- **Disk space:** the first build needs about 8 GB free on the Mac; with
  less, several failures were silent. See
  `docs/proposals/babashka-build-wrapper.md`.
- **Second machine (2026-12-18):** reproduced on a Windows 11 laptop, in
  Arch Linux on WSL2 with the same `android/flake.nix` and `flake.lock`;
  "Say Hello to Qimono" read on the same watch. ClojureDart compile 60 s,
  first Gradle build 4 min 52 s (VM capped at 4 GB). See
  `docs/journal/2026-12-18T2057-windows-wsl-watch.md`.
