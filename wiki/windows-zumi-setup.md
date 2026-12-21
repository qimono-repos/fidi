# ZUMI on Windows: from a bare laptop to ClojureDart on the watch

> **Fallback.** The chosen Windows setup is Arch Linux on WSL2 with the same
> Nix flake as the Mac: [wsl-arch-setup.md](wsl-arch-setup.md) (decided
> 2026-12-18, for reproducibility). Use this page only where WSL2 is not
> possible. It was tested up to a built debug APK, not on the watch.

The Mac mini builds ZUMI from the pinned Nix shell in `android/flake.nix`.
Nix does not run natively on Windows, so on Windows the **same pinned
versions** come from two PowerShell scripts in `android/windows-native/`. This page
is the Windows counterpart of the first steps of
[bootstrap-clojuredart.md](bootstrap-clojuredart.md); everything after "the
toolchain is ready" is the same on both machines.

First done on 2026-12-18 on a Windows 11 laptop (AMD Ryzen 5, 7.3 GB RAM,
20 GB free disk) with a Galaxy Watch5 Pro.

## Why not WSL2 + Nix

The flake supports `x86_64-linux`, so WSL2 would reuse it unchanged. It was
not chosen for small laptops: WSL2 takes up to half the RAM by default (3.6 GB
of 7.3 GB), the Linux image and Nix store add several GB of disk, and adb in
WSL2's NAT network cannot find the watch by mDNS. ClojureDart's build tool
handles Windows itself (it looks for `flutter.bat`, reads `Path`), so the
native route works. On a machine with 16 GB RAM or more, WSL2 + Nix is a
fine alternative and keeps one toolchain definition.

## What gets installed, and where

Everything goes into `%LOCALAPPDATA%\qimono\zumi` (no admin rights, nothing
global, no PATH change outside the ZUMI terminal):

| Piece | Version | Same as the flake? |
|---|---|---|
| Flutter (brings Dart) | 3.50.1 (Dart 3.14.0) | yes (Mac ran 3.50.1) |
| JDK | Temurin 17.0.21.1 | JDK 17, yes |
| Clojure CLI | 1.12.6.1673 (PowerShell module) | yes |
| Android SDK | platforms 35 and 36, build-tools 35.0.0 and 36.0.0, platform-tools | yes |
| NDK | 28.2.13676358 (`flutter.ndkVersion`) | yes |
| Gradle setting | `android.aapt2FromMavenOverride` in `%USERPROFILE%\.gradle\gradle.properties` | Windows only (Smart App Control, see Lessons) |

Size after install: about 6 GB. The first Gradle build adds about 2 to 3 GB
in `%USERPROFILE%\.gradle`, ClojureDart and Maven add a few hundred MB in
`%USERPROFILE%\.gitlibs` and `.m2`.

Each download is checked against a pinned SHA-256 (SHA-1 for the Android
command-line tools, the only hash Google publishes); a mismatch stops the
script. The SDK packages are checked by the Android tool itself.

## Step 1: prerequisites (once)

1. **Developer Mode on** (Settings, System, For developers). Flutter needs it
   for the symlinks it makes for plugins. Check:
   `reg query HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock`
   shows `AllowDevelopmentWithoutDevLicense 0x1`.
2. **PowerShell 7** (`pwsh`). Windows PowerShell 5.1 blocks scripts by
   default; `pwsh -File …` runs ours without changing the execution policy.
3. **Git** (for ClojureDart, which comes from git).
4. **12 GB free disk.** Check: `Get-PSDrive C`.

## Step 2: install the toolchain

From the repo root:

```powershell
pwsh -NoProfile -File android/windows-native/zumi-setup.ps1
```

About 3 GB of downloads; 10 to 20 minutes. It ends with `flutter --version`
showing `Flutter 3.50.1` and `Dart 3.14.0`, then `done.` Run it again any
time: finished parts are skipped.

## Step 3: enter the ZUMI shell (every new terminal)

```powershell
. android/windows-native/zumi-env.ps1
```

Note the leading dot and space: the script must run *in* your session to
change its environment. Success:

```
ZUMI shell: Flutter 3.50.1 …, openjdk version "17.0.21.1" …, Clojure CLI version 1.12.6.1673
```

Check with `flutter doctor`: "Android toolchain" must be `[✓]` with "All
Android licenses accepted". The `[✗] Visual Studio` line is only for Windows
desktop apps; ignore it.

## Step 4: compile and run

From here on, follow [bootstrap-clojuredart.md](bootstrap-clojuredart.md)
from Step 7, in the ZUMI terminal. The commands are the same in PowerShell:

```powershell
cd baza
clj -M:cljd compile          # ClojureDart to Dart; first run ~60 s (downloads)
flutter devices              # the watch must be listed
clj -M:cljd flutter -d <watch-id>
```

Pair the watch first: [pair-wear-os-watch.md](pair-wear-os-watch.md); the
`adb pair` and `adb connect` commands are the same on Windows.

## Lessons from the first Windows run (2026-12-18)

- **Smart App Control blocks Gradle's aapt2.** With Windows 11 Smart App
  Control on, the first `flutter build apk` failed after 7 minutes with
  `AAPT2 aapt2-9.3.1-…-windows Daemon #0: Daemon startup failed. Please check
  if you installed the Windows Universal C Runtime`. The C runtime hint is
  wrong. The real cause shows when you run the file by hand: `An Application
  Control policy has blocked this file`; the event log
  `Microsoft-Windows-CodeIntegrity/Operational` has the block (events 3033,
  3077). The aapt2.exe that the Android Gradle plugin downloads from Maven
  is **not code-signed**; the one in the SDK's `build-tools` **is** (Google
  LLC). The setup script writes
  `android.aapt2FromMavenOverride=<sdk>/build-tools/36.0.0/aapt2.exe` into
  `%USERPROFILE%\.gradle\gradle.properties` (per user, outside the repo).
  Smart App Control stays on. Setting the same property as an
  `ORG_GRADLE_PROJECT_…` environment variable did **not** work; the plugin
  reads it only from a properties file or `-P`.
  To check what else is signed: `Get-AuthenticodeSignature <file.exe>`.
  Signed by Google: adb, aapt2/aapt/zipalign in build-tools, the NDK's clang.
  `dart.exe` is not signed but Smart App Control lets it run (reputation).
- **Debug APK sizes differ by command.** `flutter build apk --debug` makes a
  151 MB APK with all three CPU types (arm, arm64, x64); `flutter run -d
  <watch>` builds only the watch's one (the Mac measured 56 MB).

- **`sdkmanager.bat` silently installs nothing.** It is a batch file, and
  cmd splits arguments at `;`: `platforms;android-36` became two unknown
  packages, `platforms` and `android-36`. It printed `Package … not found`
  and **still exited 0**. Also, sdkmanager is now deprecated and hands over
  to the new Android CLI, `cmdline-tools\latest\bin\android.exe`, which names
  packages with `/` (`platforms/android-36`, `ndk/28.2.13676358`). The setup
  script calls `android.exe` directly and then checks that every package
  folder exists.
- **`clj` fails with `Could not find or load main class clojure.main`** and
  an empty `.cpcache`: the ClojureTools PowerShell module (in
  `OneDrive\Documents\PowerShell\Modules`) was missing its
  `clojure-tools-<version>.jar`, likely an incomplete install or OneDrive
  "files on demand". The setup script installs a pinned module in the ZUMI
  folder and `zumi-env.ps1` imports it ahead of any other. If you see this
  error elsewhere, check that the jar is next to `ClojureTools.psm1`.
- **Generated plugin files show as modified** (`baza/*/flutter/generated_*`)
  after a Flutter build: Flutter writes them with LF line endings, and Git on
  Windows (`core.autocrlf=true`) compares them with CRLF. `git diff` shows no
  content change; they are not real changes. `git checkout -- baza/linux
  baza/macos baza/windows` clears them.
- **Two adb versions.** An adb from winget (`Google.PlatformTools`) was
  already on PATH. Two different adb versions restart each other's server
  ("adb server version doesn't match this client"), so `zumi-env.ps1` puts
  the SDK's adb first. Use adb from the ZUMI terminal.
- **The Dart 3.14 hang (Step 3b of the bootstrap) did not happen**: the
  package list showed `analyzer 14.7.0`, the fixed helper, because `baza`
  already pins ClojureDart `main` at `8f9787e`.
