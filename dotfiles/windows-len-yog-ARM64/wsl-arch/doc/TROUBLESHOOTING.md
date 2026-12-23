# wsl-arch: troubleshooting (real failures hit 2026-12-19)

## No network after enabling systemd (`Could not resolve host`)

- **Symptom:** after `wsl --terminate arch` with `systemd=true`, `eth0` has
  only a link-local IPv6 address; DNS and HTTPS fail.
- **Cause:** the Arch Linux ARM *board* image enables `systemd-networkd`
  (DHCP on `eth*`) and `systemd-resolved`. Under WSL they flush the IPv4
  address WSL assigned. `eth0` belongs to the shared WSL VM, so
  `wsl --terminate` does not bring it back.
- **Fix:** `01-base.sh` masks both units and deletes `/etc/systemd/network/*.network`;
  then `wsl --shutdown` (restarts the VM; stops every distro).

## `wsl -d arch -- bash -c '... $var ...'` loses variables

Without `--exec`, wsl.exe runs the command through the login shell first,
which expands `$var` before the inner bash sees it. Use
`wsl -d arch --exec bash -c '...'`, or run a script file.

## `02-guix.sh` exits 141

`yes | guix-install.sh` + `set -o pipefail`: `yes` dies of SIGPIPE.
Fixed with `{ yes || true; } | ./guix-install.sh`.

## Nix flake: `API rate limit exceeded`

`github:` inputs call the GitHub REST API anonymously. The flake uses the
`channels.nixos.org` tarball instead; `flake.lock` still pins an immutable
`releases.nixos.org/...` URL + narHash.

## Nix: `path ... is not tracked by Git`

The pack lives in a git repo, so Nix only sees tracked files. After adding a
file: `git add -N <file>` (from Windows), or commit.

## Android SDK tool: `Exec format error` / box64 `Error loading needed lib`

- Check `cat /proc/sys/fs/binfmt_misc/x86_64` → `enabled`. If missing:
  `sudo bash <pack>/scripts/04-box64-binfmt.sh`.
- Run inside `qdev`: `BOX64_LD_LIBRARY_PATH` must include the SDK
  `build-tools/<ver>/lib64`, the NDK `lib`, and x86_64 `libgcc_s`/`libz`.

## Physical Android device

WSL does not see USB by default. Options that keep the build in the box:
`adb pair`/`adb connect <phone-ip>:<port>` (Wireless debugging, Android 11+),
or `usbipd-win` to attach the USB device to WSL.

## Windows runs out of memory during Guix/Nix installs

- **Symptom:** host critically low on RAM; `vmmemWSL` ~16 GB; long-running
  `wsl.exe` clients get killed.
- **Cause:** default WSL cap is 50 % of RAM and Linux keeps store downloads in
  page cache (14 GB `buff/cache`, 0 GB used).
- **Fix:** [`../wslconfig`](../wslconfig) → `%USERPROFILE%\.wslconfig`
  (`memory=10GB`, `[experimental] autoMemoryReclaim=dropCache`), then
  `wsl --shutdown`. On WSL 3.0.5 `autoMemoryReclaim` is only accepted under
  `[experimental]`.
- Long jobs: log inside the box (`... > ~/job.log 2>&1`) so a dropped client
  does not lose the output.

## LazyVim, ClojureDart or any git clone fails after git-pq

- **Symptom:** `Lazy! restore` (05-dev-profile.sh step 5), `clj` git deps or
  `git clone https://github.com/...` fail with `Permission denied (publickey)`
  or `transport 'https' not allowed`.
- **Cause:** `scripts/git-pq` switches git's HTTPS transport off and rewrites
  `https://github.com/` to SSH (fundamento P3). Every clone now needs the
  box's SSH key on GitHub, also for public repositories.
- **Fix:** add the key first (`gh auth login`, or GitHub settings), then
  rerun. On a rebuild from zero, run step 5 before git-pq or after the key is
  on GitHub. Never re-enable HTTPS: that is the classical fallback P3 forbids.

## git-pq wants to `guix pull`

- **Symptom:** `git-quantum-ready.sh` says Guix offers git 2.55.0 and starts
  `guix pull`.
- **Cause:** the pinned Guix revision predates the 2026-11-10 git fixes.
- **Fix:** stop it (Ctrl+C). The pack manifest already builds git 2.55.1
  with `--with-version`; import the Git maintainer key, run
  `guix package -m guix/manifest.scm`, then rerun the script. An unpinned
  `guix pull` makes the box differ from `channels-lock.scm`.

## Guix: `gpgv: Can't check signature: No public key` for git 2.55.1

- **Symptom:** `guix package -m guix/manifest.scm` fails to fetch
  `git-2.55.1.tar.xz`: signature verification failed, key
  `E1F036B1FEE7221FC778ECEFB0B5E88696AFE6CB`.
- **Cause:** Arch's GnuPG 2.4 sets `use-keyboxd`, which ignores
  `--keyring`. The import landed in the user's keyboxd store, and Guix's
  `~/.config/guix/gpg/trustedkeys.kbx` stayed empty (0 bytes).
- **Fix:** fixed in `scripts/git-pq/git-quantum-ready.sh` (2026-12-19): it
  imports through a throwaway `GNUPGHOME` with an empty `common.conf`. By
  hand: `T=$(mktemp -d); : > $T/common.conf; gpg --homedir $T
  --no-default-keyring --keyring ~/.config/guix/gpg/trustedkeys.kbx --import
  key.asc`.
