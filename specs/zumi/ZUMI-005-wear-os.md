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

- [ ] AC1 The Tile is readable on the small Galaxy Watch 5 without
      truncating the alert count.
- [ ] AC2 The complication updates within one poll cycle of a change.
- [ ] AC3 Toggling ZUMADO on the watch is reflected on the phone within
      seconds, and the reverse.
- [ ] AC4 Tested on Galaxy Watch 5 (small), Galaxy Watch 5, Galaxy Watch 6.
- [ ] AC5 All application code is ClojureDart; Kotlin appears only inside
      third-party plugins.
