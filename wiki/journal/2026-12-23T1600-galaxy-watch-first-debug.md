# 2026-12-23: first debug of baza on the Galaxy Watch5 Pro

Grok, Arch Linux ARM on WSL2, Snapdragon Yoga (`yin-arch`). The first
recorded action this session was the debug APK build at 16:08. The watch
was already in developer mode.

## Result

`baza` is installed and running on the Galaxy Watch5 Pro (SM-R920,
`RFAW202ZP7L`) over the iPhone hotspot **Hotspot-Qimono**. `flutter run`
is attached. The activity `com.example.cljd_baza/.MainActivity` drew its
first frame and was brought to the front. The screen text is **Say Hello
to Qimono**. The person read that sentence on the watch once. A later
edit of `baza/src/qimono/baza.cljd` changed the line to "Say Hello to
Qimono, live". `clojure -M:cljd compile` took about 8 s, then `SIGUSR1`
hot-reloaded 5 libraries. A screenshot of the watch showed the new line,
and the person read it on the watch. `flutter run` later printed
"Lost connection to device" and exited 0. `adb devices` still listed the
watch on port `40049`.

## Path

`shell vetvel` could not carry adb. The laptop was on the 5 GHz radio of
that SSID (`192.168.1.238`, BSSID `22:6a:1b:7e:2c:1f`). The watch reported
`192.168.1.236` with a strong signal, and Windows marked that address
Unreachable. The same SSID has a 2.4 GHz radio (`22:6a:1b:7d:2c:1f`, three
stations). Switching the laptop to 2.4 GHz needed an administrator prompt
and was refused. Pairing codes `074967`, `750352`, and `424002` never
reached the watch. Port `430041` is not a TCP port.

Both devices then joined **Hotspot-Qimono** (2.4 GHz). The laptop was
`172.20.10.9/28`, the iPhone `172.20.10.1`, the watch `172.20.10.2`.

- Pair `172.20.10.2:37577` code `097393` succeeded,
  guid `adb-RFAW202ZP7L-vz1qTe`.
- The connect port from mDNS was `40049` (`api=36`, `SM-R920`).
  `adb connect` showed `device`.
- A mistyped code `876613` was rejected. The corrected code `874613` on
  port `38521` paired again. The existing connection on `40049` stayed up.

## Install

`flutter run -d 172.20.10.2:40049` built `app-debug.apk` in 26 s. The first
install failed with `INSTALL_FAILED_UPDATE_INCOMPATIBLE` because
`com.example.cljd_baza` was already signed by another debug key. Flutter
uninstalled that copy and installed this machine's build (74 s). The Dart
VM service came up at `http://127.0.0.1:42677/`. The watch had been showing
developer options; `am start` brought `MainActivity` to the front.

Toolchain was `qdev` (Flutter 3.50.3, native `adb` 37.0.1). The x86_64
`adb` inside `fidi/android`'s SDK does not run here. `aapt2` runs through
box64 with `BOX64_LD_LIBRARY_PATH` from `qdev`.

## Files changed

- `wiki/journal/2026-12-23T1600-galaxy-watch-first-debug.md` (this note).
- `~/.gradle/gradle.properties` on this machine only. The WSL VM is 10 GB,
  so the user file caps the Gradle heap at 3 GB. The repo file is
  unchanged.

## Commands and results

- `qdev` shell: `adb` 37.0.1 native, `aapt2` 36.0.0 via box64, Flutter 3.50.3.
- `clojure -M:cljd compile` then `flutter build apk --debug`: exit 0.
- `adb pair` / `adb connect` / `adb shell echo`: as above, watch answered
  `WATCH_OK`.
- `flutter run -d 172.20.10.2:40049`: launched after the signature uninstall.
- Not run: `fidi check`, the Guix channel build, `cargo test`.

## Decisions

- Pair by the address and port on the watch. This WSL is NAT, not mirrored,
  so `adb mdns` inside Linux does not see the watch. mDNS was queried from
  Windows on the hotspot, where the watch answered.
- Do not change `baza/android/gradle.properties`. The heap cap stays in the
  user Gradle file.

## Open questions

- `shell vetvel` still cannot pass packets from this laptop to the watch.
  Likely the watch is on the 2.4 GHz radio and the laptop stays on 5 GHz,
  or that access point isolates wireless clients. An administrator can set
  `StaPreferredBand` to `2.4Ghz Band Preferred`.

## Next step

The greeting in git is `Say Hello to Qimono` again. The test words were only
for the reload. The steps are in `wiki/watch-debug-live-reload.md`. A later
install from another machine still hits the signature mismatch until that
copy is uninstalled. `shell vetvel` still cannot pass packets from this
laptop to the watch. The relaunch check on trunk
(`android/relaunch_check.clj`) was not run on the watch.
