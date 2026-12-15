# ZUMI-011: Spike, ClojureDart on a physical Galaxy Watch 5

Status: draft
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

- [ ] AC1 `flutter run` from the Mac installs and starts the app on the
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
