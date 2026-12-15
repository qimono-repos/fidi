# android/: ZUMI for Android and Wear OS

Kotlin because the platform mandates it: Wear OS Tiles, haptic primitives and
foreground services have no Lisp route (FUNDAMENTO P1, exception proposed as
D-ZUMI-2).

**Nothing builds here yet, by design.** This folder is a placeholder until:

1. D-ZUMI-1 is decided (Gradle in FIDI; `AGENTS.md` currently forbids it
   because Guix cannot build modern Kotlin; ZUMI would ship through F-Droid,
   never through the Guix channel), and
2. the specs in [specs/zumi/](../specs/zumi/README.md) are accepted.

Planned layout:

```
android/
  app/     phone app (ZUMI-004)
  wear/    Wear OS module: Tile, complication, ZUMADO toggle (ZUMI-005, ZUMI-007)
  core/    Kotlin wrapper of the UniFFI bindings to rust/zumi-core (ZUMI-003)
```

Test devices at HQ: Galaxy Watch 6, Galaxy Watch 5, Galaxy Watch 5 (small
screen), a Pixel.
