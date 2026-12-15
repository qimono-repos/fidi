# ZUMI-005: Wear OS module (Galaxy Watch 5, 6)

Status: draft
Milestone: M3
Depends on: ZUMI-004

## Why

Bridged notifications are free but generic. A watch module gives ZUMI its own
surfaces: a glance without opening anything, and the haptic grammar under our
control.

## Scope

- Gradle module `android/wear`, Compose for Wear OS.
- A **Tile**: "31 of 37 post-quantum, last probe 2 days ago, 0 alerts" plus
  the most severe firing alert.
- A **complication**: number of firing alerts (and the post-quantum share as
  a ranged value).
- The ZUMADO toggle on the watch (ZUMI-007), synced with the phone through
  the Wearable Data Layer.
- Phase 1 reads through the phone; standalone fetching (watch Wi-Fi/LTE with
  `zumi-core` for `armv7`/`arm64`) is phase 2.

## Acceptance criteria

- [ ] AC1 The Tile is readable on the small Galaxy Watch 5 without
      truncating the alert count.
- [ ] AC2 The complication updates within one poll cycle of a change.
- [ ] AC3 Toggling ZUMADO on the watch is reflected on the phone within
      seconds, and the reverse.
- [ ] AC4 Tested on Galaxy Watch 5 (small), Galaxy Watch 5, Galaxy Watch 6.
