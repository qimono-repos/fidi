# Disk and swap budget for a work lab

Read this **before** setting up or reinstalling a machine (Linux, macOS,
Windows). Two lessons cost us the most time: a disk that was too full (the
Mac, 2026-12-17) and too little memory for Gradle (the Windows laptop,
2026-12-18). Both fail silently or with misleading errors, so plan for them
up front.

## Measured on 2026-12-18 (Arch on WSL2, after the first watch build)

| What | Size | Notes |
|---|---|---|
| `/nix` (the ZUMI toolchain from `android/flake.nix`) | 12 GB | Flutter, JDK, Clojure, Android SDK with NDK 28.2 |
| `~/.gradle` | 3.7 GB | after two builds; grows with plugins and AGP versions |
| `baza/build` + `.dart_tool` | 1 GB | per Flutter app |
| `/gnu` (Guix) | 0.9 GB | fresh install, **before** `guix pull` |
| pub, gitlibs, Maven, caches | 0.3 GB | |
| **Total in Linux** | **about 19 GB** | |
| Arch disk image on Windows (`ext4.vhdx`) | 21 GB | the Linux total plus the base system |

Other measurements:

- Native Windows fallback (`%LOCALAPPDATA%\qimono\zumi`): 8.1 GB, plus 3.4 GB
  in `%USERPROFILE%\.gradle`.
- Mac mini (`bootstrap-clojuredart.md`): the first build needs about 8 GB
  free; with 0.7 GB free it failed with `symlink error`, `do not know how to
  unpack`.
- Not measured yet: `guix pull` and building the FIDI channel. Expect a
  few more GB in `/gnu`.

## Disk: how much to keep free

**Plan 40 GB free for one lab, plus the swap file if it is on the same
disk.** That is about twice the measured 19 GB, because the stores only
grow until collected: every `flake.lock` update adds a new toolchain next to
the old one, Gradle keeps old plugin versions, and a second app adds its own
build folder.

| Platform | Reserve | Why |
|---|---|---|
| Linux (Ubuntu, native) | 40 GB **+ swap file size** | on Linux a swap file takes its full size on disk at once (see below) |
| macOS | 40 GB **+ 20 GB headroom** | macOS swaps into free disk space; a full disk also means no swap |
| Windows + WSL2 | 40 GB for the Arch image **+ up to the WSL swap size** + 22 GB pagefile | three files on `C:` grow independently (see below) |
| Windows native fallback | 15 GB | if kept next to WSL, add it to the above |

Check before starting, and before every first build:

```sh
df -h /                          # Linux, macOS, inside WSL: column "Avail"
```
```powershell
Get-PSDrive C                    # Windows: column "Free"
```

Getting space back: `nix-collect-garbage -d` (after `exit`ing every old
`nix develop` shell, or the old toolchain stays), `guix gc`,
`./gradlew --stop` then delete `~/.gradle/caches/` (it is rebuilt),
`flutter clean` in an app.

## Swap: the lesson from a 7.3 GB laptop

What happened: Flutter's project template asks Gradle for
`-Xmx8G -XX:MaxMetaspaceSize=4G`, more than the whole machine. With a 5 GB
WSL VM and a small swap, the first build was killed when Windows dropped
to 555 MB free (Windows' own pagefile peaked at 5.6 GB). What fixed it,
together:

1. **Generous swap**: 32 GB in WSL. A build that runs out of RAM gets
   slower for a moment instead of being killed.
2. **Cap the JVMs**: per-user `~/.gradle/gradle.properties` with
   `-Xmx2g` (see `wsl-arch-setup.md`, "Memory"); this wins over the
   project's file, which stays as it is for bigger machines.
3. **Leave RAM to the host OS** (WSL capped at 4 GB of 7.3 GB).

With all three, the build used almost no swap (under 200 MB). Swap is the
safety net, the caps do the work; but without the net, one template default
kills the build.

**Rule of thumb: RAM + swap of at least 16 GB for Flutter and Android
builds, and at least 32 GB of swap on machines with 8 GB of RAM or less.**
Swap is on the SSD, much slower than RAM: it prevents failures, it does not
make builds fast. On machines with 16 GB of RAM or more, the defaults
usually suffice.

### Per platform

**Linux (Ubuntu, native).** Ubuntu's installer makes a small `/swap.img`
(often only a few GB). Check, then enlarge:

```sh
swapon --show                    # current swap and its size
free -h                          # RAM and swap

sudo swapoff /swap.img
sudo fallocate -l 32G /swap.img  # reserves the full 32 GB on disk right away
sudo chmod 600 /swap.img         # swap must be readable by root only
sudo mkswap /swap.img
sudo swapon /swap.img
grep swap /etc/fstab             # make sure "/swap.img none swap sw 0 0" is there, so it survives reboot
```

The file takes **all 32 GB of disk at once**, unlike WSL's swap: count it
in the disk budget.

**macOS.** Swap is automatic (files in `/System/Volumes/VM`) and cannot be
sized. It lives in free disk space, so the reserve above **is** the Mac's
swap: a nearly full disk means no swap and strange failures. Check with
`sysctl vm.swapusage`.

**Windows + WSL2.** Three files grow on `C:`:

| File | Set in | Tonight |
|---|---|---|
| Windows pagefile (`C:\pagefile.sys`) | System managed (leave it) | 22 GB allocated, 5.6 GB peak |
| WSL swap (`swap.vhdx` under `%LOCALAPPDATA%\Temp\…`) | `.wslconfig`: `swap=32GB` | grows only when used, up to 32 GB |
| Arch disk image (`%LOCALAPPDATA%\wsl\{…}\ext4.vhdx`) | grows; `sparseVhd=true` lets it shrink | 21 GB |

The WSL swap file sits in the **temp folder**: disk clean-up tools may
offer to delete it; that is harmless while WSL is stopped (it is recreated),
and impossible while it runs.

## Checklist for a new or reinstalled machine

1. Free disk: at least 40 GB for the lab, plus swap per the table.
2. RAM + swap at least 16 GB; on 8 GB machines or less, 32 GB swap.
3. Gradle capped in the per-user `~/.gradle/gradle.properties` when RAM is
   8 GB or less.
4. Note RAM, free disk and swap size in the session's journal entry
   (`wiki/journal/`), so later machines can be compared.
