# android/: ZUMI for Android and Wear OS

**ClojureDart on Flutter** (FUNDAMENTO P1: Clojure by default, ClojureDart
for mobile and watches). No Kotlin of our own: Tiles, complications, haptics
and background work come from Flutter plugins.

Nothing builds here yet: the first code is the spike
[ZUMI-011](../specs/zumi/ZUMI-011-spike-watch.md).

## Toolchain

| Piece | From | Why |
|---|---|---|
| JDK, Clojure, Rust | Guix (from source) | the trusted layer |
| Flutter, Dart, Android SDK command-line tools | pinned Nix shell (flake here) | not in Guix; binary layer, labelled as such |
| Gradle, Kotlin plugin | fetched by Flutter's Android build | binary layer, never committed |

No Android Studio. On macOS (the Mac mini) the whole toolchain comes from
Nix, since Guix does not run there. On Windows the same flake runs in Arch
Linux on WSL2, next to Guix ([docs/wsl-arch-setup.md](../docs/wsl-arch-setup.md));
`windows-native/` is a fallback without WSL
([docs/windows-zumi-setup.md](../docs/windows-zumi-setup.md)).

## Devices

Physical devices only, no emulators: Galaxy Watch 5 (small) for the spike,
then Galaxy Watch 5 and 6, and the Pixel. The watch is paired once with the
Pixel, then reached from the Mac over wireless ADB.

Planned layout:

```
android/
  flake.nix   pinned development shell
  phone/      phone app (ZUMI-004)
  wear/       Wear OS app: Tile, complication, ZUMADO toggle (ZUMI-005, ZUMI-007)
```
