# Pair the watch, debug, and reload a text change

How the Galaxy Watch5 Pro (SM-R920) showed **Say Hello to Qimono**, and then
a changed line, from Arch Linux on WSL2 (ARM, `yin-arch`) on 2026-12-23.
The person read both sentences on the watch.

The menu taps are the same as [pair-wear-os-watch.md](pair-wear-os-watch.md).
This page is the path that worked on this machine: the shell, the network,
the Flutter commands, the file to edit, and the VS Code profile.

## Shell

On this ARM box the shell is `qdev` (the pack's flake). It puts a native
`adb` on `PATH`. The `adb` inside `fidi/android`'s SDK is an x86_64 binary
and does not start a server here.

On the Mac, and on x86_64 WSL, the shell is still:

```sh
cd ~/source/repos/qimono-repos/fidi/android
nix develop
```

Open the shell before `adb`, `flutter`, `clojure`, or `code`. They have to
inherit that `PATH`.

## 0. Pair the watch

The watch and this PC must be on a network where they can exchange packets.
Being on the same SSID is not enough. On 2026-12-23 the laptop was on
**shell vetvel** at 5 GHz (`192.168.1.238`) and the watch reported
`192.168.1.236` with a strong signal. Windows marked that address
Unreachable, so pairing never started. Both devices then joined the iPhone
hotspot **Hotspot-Qimono** (2.4 GHz). The laptop was `172.20.10.9`, the
watch `172.20.10.2`, and pairing worked.

On the watch, developer mode is already on. Then:

1. Settings, Developer options. Turn on **ADB debugging**, then **Wireless
   debugging**.
2. On the Wireless debugging screen, note the IP address and the **connect
   port**.
3. Tap **Pair new device**. Note the **pairing code** and the **pairing
   port**. Leave that screen open. The code dies when the screen closes.
   The pairing port and the connect port are different numbers. A TCP port
   stops at 65535.

From the shell:

```sh
adb pair <watch-ip>:<pairing-port> <code>
adb connect <watch-ip>:<connect-port>
adb devices -l
```

Expected: `Successfully paired to <ip>:<port> [guid=adb-…]`, then a line
like:

```text
172.20.10.2:40049  device product:projectxblue model:SM_R920 device:projectxbl
```

This WSL is NAT, not mirrored, so `adb mdns` inside Linux does not see the
watch. Read the connect port on the watch. On the Mac, and on a WSL with
mirrored networking, `adb devices` often connects by itself after pairing
([wsl-arch-setup.md](wsl-arch-setup.md)).

A second machine's debug build is signed with a different key. The first
install then fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE` for
`com.example.cljd_baza`. `flutter run` uninstalls that copy and installs
again. By hand:

```sh
adb uninstall com.example.cljd_baza
```

## 1. Debug, then live reload

In `baza/`, with the watch still connected:

```sh
cd ~/source/repos/qimono-repos/fidi/baza
clojure -M:cljd compile
flutter run -d <watch-ip>:<connect-port>
```

`clojure -M:cljd compile` writes Dart under `lib/cljd-out/` (gitignored).
`flutter run` builds the debug APK, installs it, and stays attached. Success
is **Tap to read the Iron Pair** in white on black, and a line
`Syncing files to device SM R920`.

One command does the compile, the run, and the reload on save:

```sh
clojure -M:cljd flutter -d <watch-ip>:<connect-port>
```

That is the same watcher as [bootstrap-clojuredart.md](bootstrap-clojuredart.md).
Use it when you want the next edit to reload by itself.

Run with no terminal (an agent in the background), it prints a
`NullPointerException` from `cljd.build` (`build.clj:712`). Only the thread
that passes the keyboard to Flutter dies; the app still installs and runs
([2026-12-28](journal/2026-12-28T2343-iron-pair-on-the-watch.md)).

### The file to change

Edit the string in `baza/src/qimono/baza.cljd`:

```clojure
(m/Text "Tap to read\nthe Iron Pair"
```

On 2026-12-23 the string was `Say Hello to Qimono`. It became
`Say Hello to Qimono, live`, and the person read the new line on the watch.
Put your test words here, then put the committed text back.

If you started `flutter run` yourself, the running process does not watch
the Clojure file. After the edit:

```sh
clojure -M:cljd compile
```

Then, in the `flutter run` terminal, press `r` (hot reload). `R` is a hot
restart: the app restarts, the APK is not built again. If that process has
no keyboard, hot reload is `kill -USR1` on the `flutter` process, and hot
restart is `kill -USR2`.

The reload that was read on the watch reported
`Reloaded 5 of 762 libraries`. Keep the watch awake and on the app. A
reload while the screen is off still lands, and the new text shows when
the app is in front.

`flutter run` later printed `Lost connection to device` and exited. The
watch stayed paired (`adb devices` still listed it). Another reload needs
a new `flutter run`.

## VS Code

The profile is `ZUMI`: Dart, Flutter, Calva, Vim. Install it once with
`vscode/install-profile.sh` (Windows: `vscode/install-profile.ps1`). Details
are in [../vscode/README.md](../vscode/README.md).

Every day, quit VS Code fully, enter the shell, and open the Flutter
project (`baza/` has `pubspec.yaml`; the device shows up only then):

```sh
cd ~/source/repos/qimono-repos/fidi/baza
code --profile ZUMI .
```

On this ARM box, run that `code` line from inside `qdev`, so the window
inherits `adb` and `flutter`. On the Mac, run it from `nix develop` in
`android/`.
