# Windows laptop: Arch Linux on WSL2 with Nix and Guix

How a Windows 11 laptop becomes a reproducible FIDI and ZUMI workstation:
**Arch Linux in WSL2**, with **Nix** (the ZUMI toolchain, `android/flake.nix`)
and **Guix** (the FIDI channel) inside it. "Like Docker, without Docker": the
OS only carries the base system; each project declares its tools in a locked
file, so the Mac mini and this laptop get the same versions.

First done on 2026-12-18 (Windows 11 Home 26H2, WSL 3.0.5, AMD Ryzen 5,
7.3 GB RAM, about 120 GB free disk).

A native Windows toolchain, without WSL, also exists as a fallback:
[windows-zumi-setup.md](windows-zumi-setup.md) (`android/windows-native/`).

## Why this layout

| Layer | Tool | Holds | Why |
|---|---|---|---|
| Windows | WSL 3 | the Linux VM | Linux tools at near-native speed; the watch over Wi-Fi |
| Base OS | Arch Linux, **pacman** | git, shell, systemd, the Nix and Guix daemons | official WSL image; rolling release, so daemons stay current |
| ZUMI toolchain | **Nix** | Flutter, Dart, JDK 17, Clojure, Android SDK, NDK | the same `flake.nix` and `flake.lock` as the Mac (Guix has no Flutter) |
| FIDI | **Guix** | Guile, sequoia-sq, the channel | Guix-first (AGENTS.md); builds from source |

Rule of thumb: **pacman for the machine, Nix or Guix for the project.**
Nothing a project needs is installed with pacman, and we stay out of the AUR.

## You are in pacman territory

Arch uses `pacman`, not `apt`. The everyday commands:

| apt (Debian, Ubuntu) | pacman (Arch) | What it does |
|---|---|---|
| `apt update && apt upgrade` | `sudo pacman -Syu` | refresh the package lists **and** upgrade everything |
| `apt install foo` | `sudo pacman -S foo` | install |
| `apt remove --purge foo` | `sudo pacman -Rns foo` | remove, with unused dependencies and config |
| `apt search foo` | `pacman -Ss foo` | search the repositories |
| `apt show foo` | `pacman -Si foo` / `pacman -Qi foo` | info (repository / installed) |
| `dpkg -L foo` | `pacman -Ql foo` | files of a package |
| `dpkg -S /path` | `pacman -Qo /path` | which package owns a file |
| PPA, snap | AUR (`yay`, `paru`) | community recipes; **not used here** |

Arch is a **rolling release**: there are no "versions" to upgrade between,
only a stream of updates. So always run `-Syu` as one step. Never `pacman
-Sy foo` (refresh lists but install only one package): that is a *partial
upgrade* and can break shared libraries.

## Step 1: `.wslconfig` (Windows side, once)

`%USERPROFILE%\.wslconfig` sets the VM's limits for all distros:

```ini
[wsl2]
memory=4GB              # RAM cap; leaves ~3.3 GB for Windows on a 7.3 GB laptop (5GB got builds killed, see "Memory")
swap=32GB               # safety net for build peaks (disk is plentiful, RAM is not)
networkingMode=mirrored # Linux shares Windows' Wi-Fi: adb finds the watch directly
dnsTunneling=true
autoProxy=true

[experimental]
autoMemoryReclaim=gradual  # give unused RAM back to Windows
sparseVhd=true             # the virtual disk shrinks when files are deleted
```

Why each one:

- **memory**: WSL2 takes half the RAM by default (3.6 GB here). Gradle, the
  Dart analyzer and the Clojure JVM together need more. 5 GB is the
  compromise; keep few Windows apps open while building.
- **swap**: swap is on the SSD, much slower than RAM, so it does not make
  builds faster; it turns "killed: out of memory" into "slower for a moment".
  The swap file grows only when used.
- **networkingMode=mirrored**: in the default NAT mode Linux sits behind a
  virtual switch with its own address and cannot see the watch's mDNS
  announcements. Mirrored mode gives Linux the laptop's own LAN address.
  Check inside Arch: `ip -4 -br addr` shows the same address as Windows.
- **sparseVhd**: Nix, Guix and Gradle caches grow and shrink; without it the
  virtual disk file only ever grows.

Apply changes with `wsl --shutdown` (in PowerShell), then start Arch again.
Check inside Arch: `free -h` shows about 4.8 GiB total, `swapon --show` 32G.

## Step 2: install Arch (Windows side)

```powershell
wsl --list --online              # "archlinux" is in the list: the official image
wsl --install archlinux --no-launch
wsl -l -v                        # archlinux, VERSION 2
```

The image comes with **systemd** enabled (`/etc/wsl.conf` has
`[boot] systemd=true`), which the Nix and Guix daemons need. It has only the
`root` account.

## Step 3: base system, user, locale (inside Arch, as root)

```sh
wsl -d archlinux -u root          # from PowerShell: a root shell in Arch

pacman-key --init                 # make the local keyring that checks package signatures
pacman-key --populate archlinux   # trust the Arch packagers' keys
pacman -Syu --needed base-devel git sudo vim nano openssh unzip zip which \
  less man-db man-pages bash-completion htop wget curl python python-pip jq
```

`--needed` skips what is already installed. `base-devel` is gcc, make and
friends (Arch's `build-essential`).

Make your user and give it sudo:

```sh
useradd -m -G wheel -s /bin/bash qi          # -m home dir, -G wheel = may use sudo
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel
visudo -c                                    # check the sudoers syntax: "parsed OK"
passwd qi                                    # choose a password (you type it)
printf '\n[user]\ndefault=qi\n' >> /etc/wsl.conf   # log in as qi, not root
```

On Arch, `sudo` rights come from the `wheel` group, but only after the
`%wheel` line is enabled; Ubuntu does this for you with the `sudo` group.

Locale and time (Paramaribo, as AGENTS.md asks):

```sh
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen
echo LANG=en_US.UTF-8 > /etc/locale.conf
ln -sf /usr/share/zoneinfo/America/Paramaribo /etc/localtime
```

## Step 4: Nix (from pacman)

```sh
pacman -S nix
printf 'experimental-features = nix-command flakes\nmax-jobs = auto\n' >> /etc/nix/nix.conf
systemctl enable --now nix-daemon.socket
mkdir -p /nix/store && chown root:nixbld /nix/store && chmod 1775 /nix/store
```

Then as `qi`: `nix run nixpkgs#hello` prints `Hello, world!`.

Why pacman and not the `curl | sh` installer: pacman upgrades Nix with the
rest of the system and ships the systemd units. Two surprises with the Arch
package (2026-12-18, Nix 2.36.1):

- There is **no `nix-users` group** any more; the daemon accepts every local
  user (`allowed-users = *`). Older guides say `usermod -aG nix-users`; skip it.
- **`/nix/store` is not created** until first use, but the client checks for
  it first: `error: opening file "/nix/store": No such file or directory`.
  Create it as above (the standard multi-user owner and mode).

## Step 5: Guix (official binary installer)

Guix is not in Arch's repositories (the AUR one compiles for hours). The
Guix project's installer downloads a signed binary tarball:

```sh
cd /root
curl -fsSL -o guix-install.sh https://guix.gnu.org/guix-install.sh
less guix-install.sh                  # read what you run
yes '' | bash guix-install.sh         # answers "yes" (the default) to every question
```

What it does, and what to look for in its output:

- imports the release signing keys and checks the tarball:
  `[ PASS ] Signature is valid.`
- unpacks `/gnu/store` and `/var/guix`, creates the build users
- `installing guix-daemon to run as an unprivileged user`, and
  `[ PASS ] enabled Guix daemon via systemd`
- `Authorized public key for bordeaux.guix.gnu.org` and `ci.guix.gnu.org`:
  substitutes (pre-built binaries) allowed, so installs do not compile
  everything from source

`yes ''` is the automation the script itself recommends. Check as `qi` after
logging in again: `guix --version` (1.5.0 on 2026-12-18),
`systemctl is-active guix-daemon`.

Not done yet: `guix pull` (20 to 40 minutes, heavy on RAM). Do it when
working on the FIDI channel, with few Windows apps open.

## Step 6: the repository, inside Linux

```sh
git config --global credential.helper \
  "/mnt/c/Program\ Files/Git/mingw64/bin/git-credential-manager.exe"
git config --global core.autocrlf input
mkdir -p ~/source/repos/qimono-repos && cd ~/source/repos/qimono-repos
git clone https://github.com/qimono-repos/fidi.git
```

- **Clone into the Linux home, not `/mnt/c/…`**: Linux programs reach the
  Windows disk through a file-sharing layer that is many times slower for
  the thousands of small files of Gradle, Dart and git.
- **Windows' Git Credential Manager** does the GitHub login, so the login
  you already have on Windows works; no new token or SSH key.
- `core.autocrlf input`: commit LF, never CRLF. On Windows git
  (`autocrlf=true`) Flutter's generated files kept showing as modified.
- From Windows, the clone is at
  `\\wsl.localhost\archlinux\home\qi\source\repos\qimono-repos\fidi`; VS Code
  opens it with the WSL extension (`code .` inside Arch).

## Step 7: the ZUMI toolchain

```sh
cd ~/source/repos/qimono-repos/fidi/android
nix develop
```

The same flake as the Mac (`x86_64-linux` is in its systems list).

The **first** `nix develop` took **28 minutes** on 2026-12-18 and filled
`/nix` to **12 GB**. Flutter, clang and the JDK come pre-built from
`cache.nixos.org`; the Android SDK parts (build-tools, NDK, platforms) are
unfree, so Hydra does not build them and Nix assembles them locally from
Google's zips (`building '…android-sdk-ndk-28.2.13676358.drv'`). Later runs
start in seconds. Success: `ZUMI shell: Flutter 3.50.1 …, JDK 17, Clojure CLI
version 1.12.6.1673`, the same line as on the Mac.

Then follow [bootstrap-clojuredart.md](bootstrap-clojuredart.md) and
[pair-wear-os-watch.md](pair-wear-os-watch.md). On the ARM box the shell is
`qdev`, not this `nix develop`, and the watch may be unreachable from the
5 GHz radio of the same SSID. The path that was read on the watch is
[watch-debug-live-reload.md](watch-debug-live-reload.md).

## Step 8: the watch, from Arch

Same as [pair-wear-os-watch.md](pair-wear-os-watch.md), inside `nix develop`.
With mirrored networking adb in Arch finds the watch by mDNS:

```sh
adb mdns services
```

```
adb-RFAW202ZP7L-vz1qTe  _adb-tls-connect._tcp  192.168.1.137:42263   <- always, while Wireless debugging is on
adb-RFAW202ZP7L-vz1qTe  _adb-tls-pairing._tcp  192.168.1.137:38549   <- only while "Pair new device" is open
```

So you do not need to read the pairing port off the watch: open **Pair new
device**, then

```sh
adb pair 192.168.1.137:38549 <code>   # the port from the _adb-tls-pairing line
```

Expected: `Successfully paired to … [guid=adb-RFAW202ZP7L-vz1qTe]`. Arch is a
new computer for the watch (its own key in `~/.android/adbkey`), so it pairs
once even if the Mac already did. A moment later `adb devices -l` shows the
watch as `device` (first `offline` for a few seconds while TLS comes up), and
`flutter devices` lists `SM R920 (wireless) • … • android-arm • Android 16
(API 36)`.

Then, in `baza/`: `clj -M:cljd flutter -d adb-RFAW202ZP7L-vz1qTe._adb-tls-connect._tcp`.

First run on 2026-12-18: install over Wi-Fi 94 s, the whole `flutter run`
5 min 45 s (warm Gradle cache); Flutter started with the Impeller (Vulkan)
renderer and Albert read "Say Hello to Qimono" on the watch.

What tripped us, so you can skip it:

- **`Failure [INSTALL_FAILED_UPDATE_INCOMPATIBLE: … signatures do not
  match]`**: the app on the watch was installed from the Mac, signed with
  the Mac's debug key (each machine makes its own `~/.android/debug.keystore`).
  `flutter run` uninstalls the old one and goes on by itself. Expect this
  every time you switch machines.
- **A pairing code works only while its "Pair new device" screen is open.**
  A stale code fails with `Error: protocol fault (couldn't read status
  message): Success`, adb's message for a wrong code.
- **Arch stops when its last terminal closes, and the adb server with it**
  (every new command then prints `daemon not running; starting now`). Keep
  a terminal open; an agent keeps one with a hidden `wsl.exe -d archlinux --
  sleep infinity`.
- **`wsl.exe` expands `$VARIABLES` itself** before Linux sees the command:
  `wsl -- bash -lc 'A=1; echo $A'` prints an empty line. Put commands with
  variables in a script file and run that.
- **adb seemed to hang at start; libusb was not the cause.** We first
  suspected `ADB_LIBUSB=1` from the flake (the Mac fix), but with Arch kept
  alive adb starts with both values. The hangs came with Arch being stopped
  under running commands. If `adb start-server` hangs anyway, check that a
  terminal is open, then `pkill -x adb` (exact name: `pkill -f adb` also
  kills the shell whose command line contains "adb") and try again.

## Memory on a 7.3 GB laptop

Disk and swap sizes for every platform, measured on this laptop:
[machine-budget.md](machine-budget.md).

What happened on 2026-12-18, and the settings that came out of it:

- With `memory=5GB`, the first Gradle build inside Arch left Windows with
  555 MB free, and the build was killed. The VM's RAM is taken from
  Windows, which then compresses its own memory ("Memory Compression" in
  Task Manager, 1.8 GB). Now `memory=4GB`: about 3.3 GB stays with Windows.
  Keep few Windows apps open while building (browser tabs, Spotify).
- **Gradle asked for more than the whole VM.** The Flutter template's
  `baza/android/gradle.properties` says
  `org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G`. On this laptop a
  per-user `~/.gradle/gradle.properties` (inside Arch) overrides it, because
  the user file wins over the project file:

  ```properties
  org.gradle.jvmargs=-Xmx2g -XX:MaxMetaspaceSize=768m -XX:ReservedCodeCacheSize=256m -XX:+UseParallelGC
  kotlin.daemon.jvmargs=-Xmx768m
  org.gradle.workers.max=2
  org.gradle.daemon.idletimeout=600000
  ```

  The repo's file stays as it is for the Mac. `idletimeout` makes idle
  Gradle daemons exit after 10 minutes and return their RAM;
  `./gradlew --stop` (in `baza/android`) frees it at once.
- **WSL stops Arch when its last terminal closes**, a few seconds later,
  killing anything still running there, even under `nohup`. Keep a terminal
  open during long builds. (An agent can keep the session alive with a
  hidden `wsl.exe`: `Start-Process -WindowStyle Hidden wsl.exe …`.)
- Check memory: in Arch `free -h`; in Windows, Task Manager → Memory, where
  the VM shows as `vmmemWSL`.
