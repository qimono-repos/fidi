# ZUMI-005: Wear OS module (Galaxy Watch 5, 6)

Status: draft
Milestone: M3
Depends on: ZUMI-004, ZUMI-011 (spike)

## Why

Bridged notifications are free but generic. A watch app gives ZUMI its own
surfaces: a glance without opening anything, and the haptic grammar under our
control.

## Language and toolchain

- **ClojureDart** on Flutter, same toolchain as ZUMI-004.
- Watch UI: `wear_plus` (round screens, ambient mode).
- Tile and complication: `wear_os_tiles` (layouts described from Dart,
  rendered by the plugin's bundled Kotlin services with ProtoLayout).
- Haptics: `haptic_kit` (composition primitives, ZUMI-006).
- Development and testing on the physical watches only (ZUMI-011).

## Starting point (ZUMI-011, 2026-12-17)

The spike proved the app itself: a ClojureDart app (`baza/`) runs on a
physical Galaxy Watch5 Pro, installed from the Mac mini over wireless ADB, no
Kotlin written. It did **not** build the Tile or the complication, and found a
relaunch problem. So this spec starts with three feasibility tasks, in this
order, before the real screens:

1. **Relaunch:** after closing the app, reopening it from the watch's app list
   starts it. First try a release build (`flutter run --release`), then read
   `adb logcat` while opening it. Fix before building anything else: ZUMI must
   survive being closed.
2. **Tile feasibility:** one static Tile from ClojureDart through
   `wear_os_tiles`, added on the watch.
3. **Complication feasibility:** one short-text complication from ClojureDart,
   added to a watch face.

### How to run task 1 (relaunch)

It runs the same on the Mac mini and on the Windows laptop, where the shell
lives in Arch on WSL2 (`docs/wsl-arch-setup.md`; keep an Arch terminal open).

**Use the machine that installed the app last** (the Windows laptop, since
2026-12-18 23:48). Each machine signs with its own debug key, so `adb install
-r` from the other one fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. To
switch machines, first run `adb uninstall com.example.cljd_baza`, then install
the debug build again.

Inside the ZUMI shell, watch connected, in `android/`:

```sh
clojure -M relaunch_check.clj          # the debug build already on the watch

cd ../baza
clj -M:cljd compile
flutter build apk --release --target-platform android-arm
adb install -r build/app/outputs/flutter-apk/app-release.apk
cd ../android
clojure -M relaunch_check.clj          # same check, release build
```

The script closes the app in two ways (back, force-stop), starts it again in
two ways (a launcher intent, your tap in the app list) and names each result:
`started`, `crashed`, `running-but-not-in-front` or `no-process`. Logs and
screenshots go to `baza/build/relaunch/` (ignored by git). `started` means
Android put the app in front; check the screenshot for the text.

How to read it:

| Result | Likely direction |
|---|---|
| debug fails, release starts | debug build only; release is what users get, record it |
| intent starts, tap does not | the launcher side: manifest or a stale launcher entry |
| `crashed` in both builds | read the exception the script prints |
| everything `started` | probably a slow cold start; compare the times |

### Known before task 2 (2026-12-19, read from the code and plugin docs)

`baza/` still has the phone manifest from `flutter create`. The
`wear_os_tiles` documentation asks for `uses-feature
android.hardware.type.watch`, the `com.google.android.wearable.standalone`
metadata and `minSdk = 30`. It also ships one ready-made Tile and one
complication (id `default`), so the first static Tile should need no Kotlin.
The manifest is left unchanged until the relaunch check has run once, so that
the check tests one change at a time.

If 2 or 3 cannot be done from ClojureDart, record why here and reopen the
FUNDAMENTO P1 use case for ZUMI for that surface only.

## Scope

- A **Tile**: "31 of 37 post-quantum, last probe 2 days ago, 0 alerts" plus
  the most severe firing alert.
- A **complication** (ranged value or short text): number of firing alerts,
  post-quantum share.
- The ZUMADO toggle on the watch (ZUMI-007), synced with the phone through
  the Wearable Data Layer (plugin).
- Phase 1 reads through the phone; standalone fetching (watch Wi-Fi/LTE with
  `zumi-core`) is phase 2.

## Known limits (accepted for the PoC)

`wear_os_tiles`: no Tile animations, images only from bundled drawables,
three complication types, one manifest-declared service per Tile ID, and the
plugin is young. Flutter on the watch starts slower and uses more battery than
native Compose.

## Acceptance criteria

- [ ] AC0 Relaunch: closing the app and reopening it from the app list
      starts it, on every test watch (debug and release builds).
- [ ] AC1 The Tile is readable on the small Galaxy Watch 5 without
      truncating the alert count.
- [ ] AC2 The complication updates within one poll cycle of a change.
- [ ] AC3 Toggling ZUMADO on the watch is reflected on the phone within
      seconds, and the reverse.
- [ ] AC4 Tested on Galaxy Watch 5 (small), Galaxy Watch 5, Galaxy Watch5 Pro
      (the spike watch) and Galaxy Watch 6.
- [ ] AC5 All application code is ClojureDart; Kotlin appears only inside
      third-party plugins.
