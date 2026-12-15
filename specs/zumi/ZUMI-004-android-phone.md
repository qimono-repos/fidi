# ZUMI-004: Android phone app

Status: draft
Milestone: M2
Depends on: ZUMI-003, D-ZUMI-1, D-ZUMI-2

## Why

The phone is the hub: it polls the mailbox, posts notifications, and Android
mirrors them to paired Wear OS watches for free (notification bridging).

## Scope

- Kotlin, Jetpack Compose, minimum SDK chosen to match the Galaxy watches'
  companion phones (decided at M2 start).
- Package `online.qimono.zumi`.
- WorkManager periodic work every 15 minutes (the Android minimum), network
  required; plus a "Check now" button.
- Notification channels: `critical`, `warning`, `info`. Runtime permission
  `POST_NOTIFICATIONS` requested on first launch with a one-line reason.
- DataStore: device token, last cursor, already-notified alert IDs.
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

## Decisions needed

D-ZUMI-1 and D-ZUMI-2 (see README) before the first Gradle file lands.
