# 2026-12-18: ZUMI works on Windows + WSL2 (Arch, Nix, Guix)

Evening of Friday 2026-12-18, Paramaribo time. Albert Gruning with Claude
Code (Opus 5.5) on a Windows 11 laptop.

## Result

**"Say Hello to Qimono" was read on the screen of the Galaxy Watch5 Pro
(SM-R920)**, built and installed from **Arch Linux on WSL2** with the pinned
Nix toolchain (`android/flake.nix`), the same `flake.lock` as the Mac mini.
ZUMI-011's result now holds on a second machine and a second OS: the
toolchain is reproducible, not a property of one Mac.

## The machine

Windows 11 Home 26H2 (build 26300), WSL 3.0.5, AMD Ryzen 5 8640HS, **7.3 GB
RAM**, about 120 GB free disk after Albert uninstalled programs during the
session. Windows Smart App Control on.

## Timeline (approximate, UTC-3)

| Time | What |
|---|---|
| 21:00 | Repo studied: AGENTS.md, ZUMI specs, the Mac's bootstrap and pairing docs. The memory folder on this machine was empty, so the repo was the shared memory. |
| 21:15 | First route: a **native Windows** toolchain (no WSL; 20 GB free disk then). `android/windows-native/zumi-setup.ps1` pins Flutter 3.50.1, JDK 17, Clojure CLI 1.12.6.1673, SDK 35/36, NDK 28.2 with checksums. |
| 21:54 | ClojureDart compiled `baza` natively on Windows. |
| 22:10 | Native debug APK built, after working around Smart App Control (unsigned aapt2). |
| 22:15 | **Decision (Albert): reproducibility first.** The toolchain moves to Arch on WSL2 with Nix and Guix; the native scripts stay as a fallback, renamed `windows-native/`. |
| 22:20 | `.wslconfig` (RAM cap, swap 32 GB by Albert's choice, mirrored networking); `wsl --install archlinux`. |
| 22:30 | Arch upgraded with pacman; user `qi`; Nix 2.36.1 from pacman; Guix 1.5.0 from the official installer. |
| 23:15 | `nix develop` in `android/` finished: 28 min the first time, `/nix` 12 GB. Same versions as the Mac. |
| 23:25 | ClojureDart compile (60 s) and first Gradle build (4 min 52 s) inside Arch, after a memory incident (below). |
| 23:45 | Watch found by mDNS from Arch; paired with `adb pair`. |
| 23:48 | `flutter run` installed and started the app; Albert read "Say Hello to Qimono" on the watch. |

## What we learned

Details, with exact error messages, are in the docs:

- [wiki/wsl-arch-setup.md](../wsl-arch-setup.md): the WSL route, step by
  step (apt to pacman table, `.wslconfig`, Nix and Guix on Arch, the watch,
  memory).
- [wiki/windows-zumi-setup.md](../windows-zumi-setup.md): the native
  Windows fallback.

The short list:

1. **Memory is the constraint on a 7.3 GB laptop.** With the VM at 5 GB a
   build was killed when Windows fell to 555 MB free. The Flutter template
   asks Gradle for `-Xmx8G`, more than the whole VM. Now: VM 4 GB, swap
   32 GB, Gradle capped at 2 GB in Arch's `~/.gradle/gradle.properties`.
   The first Gradle build then took 4 min 52 s, faster than native Windows
   (about 7 min).
2. **WSL stops Arch when its last terminal closes**, killing builds and the
   adb server. Keep a terminal open.
3. **Mirrored networking works for the watch**: Arch has the laptop's LAN
   address and adb finds the watch by mDNS, including the pairing port.
4. **Each machine has its own debug signing key**: installing over the
   Mac's build fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`; `flutter
   run` reinstalls by itself.
5. **A wrong guess, corrected**: an adb start-up hang was first blamed on
   `ADB_LIBUSB=1` (the Mac fix in the flake). Tested both ways: not the
   cause. `flake.nix` was left unchanged.
6. Native Windows only: Smart App Control blocks Gradle's unsigned aapt2
   (use the Google-signed one from build-tools); `sdkmanager.bat` splits
   package names at `;` and still exits 0; a ClojureTools module in OneDrive
   was missing its jar.

7. **Swap size and free disk are planning inputs, not afterthoughts**
   (Albert, end of session): measured sizes and per-platform rules for
   Linux, macOS and Windows reinstalls are in
   [wiki/machine-budget.md](../machine-budget.md). The lab took about
   19 GB inside Linux; the WSL swap was set to 32 GB.

## Not done

- **Relaunch from the watch's app list** (ZUMI-005 AC0, open since ZUMI-011)
  was not tested tonight.
- `guix pull` and the FIDI channel on this machine: Guix is installed, not
  yet used.
- The tests in AGENTS.md (`cargo test`, Guile tests) were not run on this
  machine.
- Release APK size and start-up time: still not measured.

## Next platform

**Ubuntu Linux** (Albert, 2026-12-19). Goal: Windows 11, macOS and Linux
machines end up with similar work laboratories, driven by the same Nix
flake and Guix. On Ubuntu, Nix and Guix install natively (no WSL layer),
so most of `wsl-arch-setup.md` reduces to its Nix, Guix, repository and
watch steps; note there that apt replaces pacman for the base system, and
check whether Ubuntu's AppArmor needs the Guix installer's AppArmor profile.

## HANDOFF

- **Task:** set up the Windows laptop for FIDI and ZUMI, reproducibly, and
  run the hello-world app on the physical watch.
- **Completed:** native Windows toolchain (now the fallback); Arch on WSL2
  with Nix 2.36.1 and Guix 1.5.0; `nix develop` gives the Mac's versions;
  `baza` built in Arch; watch paired over mDNS; app ran, text confirmed on
  the watch by Albert.
- **Files changed:** PR #16 (`wiki/wsl-arch-setup.md`,
  `wiki/windows-zumi-setup.md`, `android/windows-native/`, `wiki/journal/`,
  `wiki/plan.md` D16 and D17, `AGENTS.md`, `android/README.md`, ZUMI-011
  findings). Outside the repo: `%USERPROFILE%\.wslconfig`,
  `~/.gradle/gradle.properties` on Windows and in Arch, `/etc/wsl.conf` and
  sudoers in Arch.
- **Commands run and results:** `nix develop` OK (28 min first time);
  `clj -M:cljd compile` OK (60 s); `flutter build apk --debug` OK (4 min
  52 s); `adb pair` OK; `flutter run --no-resident` OK, app started on the
  watch. Not run: `cargo test`, Guile tests.
- **Decisions:** D16 (Windows: Nix flake in Arch on WSL2, `windows-native/`
  kept as fallback); D17 (journal: one file per session, named by start
  time); swap 32 GB and WSL RAM cap 4 GB; Gradle capped per user, not in
  the repo; `flake.nix` unchanged after the libusb guess was disproved.
- **Open questions:** none from this session.
- **Next step:** relaunch test on the watch with `adb logcat` (ZUMI-005
  AC0); then the Ubuntu machine.
