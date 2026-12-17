# ZUMI-004: Android phone app

Status: draft
Milestone: M2
Depends on: ZUMI-003, ZUMI-011 (spike)

## Why

The phone is the hub: it polls the mailbox, posts notifications, and Android
mirrors them to paired Wear OS watches for free (notification bridging).

## Language and toolchain

- **ClojureDart** on Flutter (FUNDAMENTO P1: Clojure by default, ClojureDart
  for mobile and watches). No Kotlin of our own: Android APIs are reached
  through Flutter plugins; their Kotlin is plugin code.
- Rust core (`rust/zumi-core`) called from Dart through `flutter_rust_bridge`
  (replaces UniFFI for this platform).
- Toolchain: Guix (JDK, Clojure, Rust) plus a pinned Nix development shell
  (Flutter, Dart, Android SDK command-line tools). No Android Studio. Gradle
  runs only as Flutter's Android build step.
- Development on physical devices only (see ZUMI-011): the Pixel, over
  `adb` wireless debugging. No emulators.

## Starting point (ZUMI-011, 2026-12-17)

Proven by the spike on the watch, and reused here: the toolchain
(`android/flake.nix`: Flutter 3.50.1, Dart 3.14.0, JDK 17, Gradle 9.5.0),
ClojureDart pinned to `main` 8f9787e until a release supports Dart 3.14, and
the bootstrap steps in `docs/bootstrap-clojuredart.md`. Also measure what the
spike did not: release APK size, Gradle build time and start-up time.

## Scope

- Package `online.qimono.zumi`.
- Polling every 15 minutes (Android minimum) with the `workmanager` plugin,
  network required; plus a "Check now" button.
- Notification channels `critical`, `warning`, `info` with
  `flutter_local_notifications`; runtime permission `POST_NOTIFICATIONS`
  requested on first launch with a one-line reason.
- Local state (device token, last cursor, already-notified alert IDs).
- Screens: inbox (firing and recently resolved), status (last check, last
  error from ZUMI-003 shown verbatim), settings (token, ZUMADO toggle).

## Out of scope

Firebase, Google Play services, analytics, ads, crash reporters that phone
home. These also keep ZUMI eligible for F-Droid (ZUMI-009).

## Acceptance criteria

- [ ] AC1 A firing alert in the mailbox becomes exactly one notification,
      however many polls happen.
- [ ] AC2 A resolved alert updates the existing notification, then clears it.
- [ ] AC3 With the transport refused, the status screen says
      `transport refused` and no notification claims everything is fine.
- [ ] AC4 Notifications appear on a paired Galaxy Watch without watch code.
- [ ] AC5 No dependency on `com.google.firebase` or `com.google.android.gms`
      (checked in CI on the dependency tree).
- [ ] AC6 All application code is ClojureDart (`.cljd`); Kotlin appears only
      inside third-party plugins.
