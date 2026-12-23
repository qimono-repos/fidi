# ZUMI

![ZUMI, alerts you can feel. By Qimono (TM)](../docs/artwork/zumi-poster-v2.jpg)

**ZUMI is the frontend of FIDI.** FIDI keeps watch: it checks that software
and hosts are post-quantum ready and reports to Prometheus and Grafana.
ZUMI tells you, on your wrist: an alert you can feel before you read it.

The name is the Esperanto verb *zumi*, "to buzz", an infinitive like *fidi*,
"to trust". The mascot is the hummingbird, sibling of FIDI's secretary bird.
Emergency mode is **ZUMADO**, continuous buzzing.

## Where things are

| Path | What |
|---|---|
| [`specs/zumi/`](../specs/zumi/README.md) | the specs, ZUMI-001 to ZUMI-011: what ZUMI does and how we know it works |
| [`baza/`](../baza/) | the first app: "Say Hello to Qimono" in ClojureDart, running on a Galaxy Watch5 Pro |
| [`android/`](../android/README.md) | the pinned toolchain (Nix flake) for Android and Wear OS, and the relaunch check |
| [`apple/`](../apple/README.md) | placeholder for iPhone and Apple Watch (ZUMI-008) |
| [`docs/artwork/`](../docs/artwork/README.md) | the poster above and the prompts that made it |

## Language

ClojureDart on Flutter (FUNDAMENTO P1: Clojure by default, ClojureDart for
mobile and watches). Kotlin only inside third-party Flutter plugins.

## Status (2026-12-23)

- The app runs on the physical watch, built on the Mac mini and on Windows
  (Arch on WSL2), with hot reload.
- Next: the haptic grammar (ZUMI-006), then alerts end to end (ZUMI-001 to
  ZUMI-003).

## Start here

- [docs/bootstrap-clojuredart.md](../docs/bootstrap-clojuredart.md): from an
  empty folder to the app on the watch.
- [docs/watch-debug-live-reload.md](../docs/watch-debug-live-reload.md): pair
  the watch, debug, and change the greeting live.

Licence: AGPL-3.0-or-later, like the rest of FIDI.
