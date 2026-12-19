# wsl-arch: WSL2 Arch Linux ARM dev box on the Snapdragon Yoga

**WSL-first** dev environment for this computer (Lenovo Yoga Slim 7 14Q8X9,
Snapdragon X Elite, ARM64, host "Yin"). Added 2026-12-19.

This is a direction change for *this pack only*: `fleet/` stays "Windows,
no WSL" for the generic bootstrap. Windows itself keeps its own pack
([`../README.md`](../README.md)); the Windows Java (Android Studio JBR 25.0.3)
stays **frozen** and is never used by the box.

| Field | Value |
|-------|-------|
| Distro | `arch`: **Arch Linux ARM** aarch64 rootfs (`wsl --import`; the official Arch WSL image is x86_64-only) |
| WSL | 2 (WSL 3.0.5, kernel 6.18), `.wslconfig` from [`wslconfig`](wslconfig) (10 GB cap), systemd on, user `qi` (passwordless sudo, root locked) |
| Sealed | `appendWindowsPath=false`: no Windows java/flutter/adb leaks in |
| pacman | base system only (like apt on the Ubuntu packs) |
| Guix (rank 1) | 1.5.0 + `guix pull` pinned by [`guix/channels-lock.scm`](guix/channels-lock.scm); profile [`guix/manifest.scm`](guix/manifest.scm): OpenJDK 25.0.2, Clojure 1.12.6 + CLI |
| Nix (rank 5, escape hatch) | multi-user 2.36, flakes; [`nix/flake.nix`](nix/flake.nix) + `flake.lock`: Flutter 3.50.3 (Dart 3.14.3), Android SDK 36 + NDK 28.2, native adb, babashka 1.13, box64, Chromium |
| Shell + editors | zsh (pacman, login shell), Oh My Posh Catppuccin (Nix `shell-tools`), LazyVim on Guix Neovim, Evil Emacs (Guix); dotfiles via stow from [`stow-source/`](stow-source/), adapted from `windows11-amd64-yoga/wsl/stow-source` |
| x86_64 shim | `box64` via `binfmt_misc` (Google ships Linux Android SDK binaries for x86_64 only) |

## Rebuild from zero (reproducible)

```powershell
cd dotfiles\windows-len-yog-ARM64\wsl-arch
pwsh -File .\install-wsl-arch.ps1            # idempotent; -Force wipes + rebuilds
```

Reproducibility verified 2026-12-19: a second box (`-Distro arch-verify`)
built from zero by this script alone (exit 0) reached the same Guix commit
`b51fd17`, OpenJDK 25.0.2, Clojure 1.12.6, Flutter 3.50.3, and built the same
43.1 MB release APK.

It downloads and **GPG-verifies** the ALARM rootfs, imports it, then runs:

| Script | As | What |
|--------|----|------|
| `scripts/01-base.sh` | root | keyring, upgrade, base tools, locale, user, masks networkd/resolved, `/etc/wsl.conf` |
| `scripts/02-guix.sh` | root | upstream `guix-install.sh` (verifies tarball signature), guix-daemon unit |
| `scripts/03-nix.sh` | root | upstream multi-user Nix installer, flakes on |
| `scripts/04-box64-binfmt.sh` | root | box64 from the flake lock → `/nix/var/nix/profiles/qimono-box64`, `/etc/binfmt.d` rule |
| `scripts/05-dev-profile.sh` | qi | `guix pull -C channels-lock.scm`, `guix package -m manifest.scm`, GC-rooted devShell + `shell-tools`, stow `shell nvim emacs`, LazyVim plugins from `lazy-lock.json` |

## Daily use

```bash
wsl                  # from Windows (arch is the default distro); from your
                     # Windows home it starts in ~ (.zshrc.d/05-start-home.zsh)
qdev                 # enter the pinned Flutter/Android/babashka shell
java -version        # Guix JDK (also outside qdev)
clojure -M -e '(println (clojure-version))'
bb -e '(+ 1 2)'      # babashka (inside qdev)
nvim                 # LazyVim  (alias vi)
emacs -nw            # Evil Emacs (alias e)
```

Shell config is zsh only: `~/.zshrc` sources `~/.zshrc.d/*.zsh` (stow links
into this repo; edit here, then `stow -d stow-source -t ~ --restow --no-folding shell`).

Keep projects on the Linux filesystem (`~/src`), not `/mnt/c`: 10× faster
builds and no CRLF trouble.

## Updating (deliberate, like `guix pull` on the Ubuntu packs)

```bash
guix pull && guix describe -f channels > <pack>/guix/channels-lock.scm
guix package -m <pack>/guix/manifest.scm
cd <pack>/nix && nix flake update && qdev -c flutter --version
```

Commit the changed lock files.

## Android inside the box: how and limits

Verified 2026-12-19 in `~/src/hello_qi` (`flutter create`): **`flutter build apk
--release` (43 MB, AOT for arm, arm64, x64) and `--debug`, `flutter build linux`,
`flutter build web`** all pass inside the box. `flutter doctor`: all green
except a cosmetic "Some Android licenses not accepted" (the Nix SDK is
pre-accepted via `android_sdk.accept_license`; the builds prove it).

How the aarch64 box builds Android (all in [`nix/flake.nix`](nix/flake.nix)):

| Problem | Fix |
|---------|-----|
| Google ships Linux SDK/NDK binaries (aapt2, zipalign, llvm-strip, gen_snapshot) **x86_64 only** | `box64` via `binfmt_misc` (`scripts/04-box64-binfmt.sh`); `BOX64_LD_LIBRARY_PATH` = SDK `lib64`, NDK `lib`, x86_64 `libgcc_s`/`libz` from the same nixpkgs lock |
| x86_64 `adb` cannot start its server under box64 | SDK overlay `androidsdk-qimono`: `platform-tools/adb` + `fastboot` = native aarch64 `android-tools` |
| nixpkgs Flutter omits the Android target on aarch64 hosts | `flutter.override { supportedTargetFlutterPlatforms = [ ... "android" ]; }` + `linux-arm64 -> linux-x64` link for `gen_snapshot` |
| nixpkgs flutter_tools passes `-Pandroid.aapt2FromMavenOverride=$NIX_AAPT2_BINARY_PATH` | devShell sets `NIX_AAPT2_BINARY_PATH` to the pinned SDK aapt2 |
| Nix SDK is read-only; AGP auto-install fails | declare what Flutter/AGP want: build-tools **36.0.0** (AGP 9.3), platforms 35/36, NDK **28.2.13676358** (`flutter.ndkVersion`). Bump these with Flutter |
| Gradle 9.5 on JDK 25 | works (Guix `openjdk@25:jdk`) |

Limits:

- **No emulator**: no aarch64-linux build exists. Use a phone over Wi-Fi
  (`adb pair` / `adb connect`) or `usbipd-win`, or the Linux desktop/web targets.
- After changing the flake, stop old Gradle daemons (`pkill -f GradleDaemon`):
  they keep the previous environment.

See [`doc/TROUBLESHOOTING.md`](doc/TROUBLESHOOTING.md) and [`QA/`](QA/).
