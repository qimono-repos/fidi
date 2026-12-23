#!/usr/bin/env bash
# 04-box64-binfmt.sh: let the aarch64 box exec x86_64 ELF via box64 (root).
#
#   wsl -d arch -u root --exec bash /mnt/c/.../wsl-arch/scripts/04-box64-binfmt.sh
#
# Why: the Android SDK for Linux (aapt2, zipalign, adb, ...) exists only for
# x86_64. box64 comes from the pinned flake (nix/flake.lock) and lives at a
# fixed profile path so the binfmt rule survives updates:
#   /nix/var/nix/profiles/qimono-box64/bin/box64
# The rule is persisted in /etc/binfmt.d and applied by systemd-binfmt.
# Library search path for x86_64 deps comes from the devShell
# (BOX64_LD_LIBRARY_PATH).
set -euo pipefail
[[ "$(id -u)" -eq 0 ]] || { echo "run as root" >&2; exit 1; }

here="$(cd "$(dirname "$0")/.." && pwd)"
nix=/nix/var/nix/profiles/default/bin/nix
profile=/nix/var/nix/profiles/qimono-box64

# Copy the flake out of /mnt/c so root (not owner of the repo) can evaluate it.
tmp="$(mktemp -d)"; cp "$here/nix/flake.nix" "$here/nix/flake.lock" "$tmp/"
"$nix" build --no-link --profile "$profile" "path:$tmp#box64"
rm -rf "$tmp"
"$profile/bin/box64" --version

# x86_64 ELF magic/mask (same as qemu-binfmt). Flags: F = open interpreter
# at registration (works in other mount namespaces). No P: box64 expects
# the plain "box64 <path> <args>" form.
cat > /etc/binfmt.d/box64-x86_64.conf <<EOF
:x86_64:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x3e\x00:\xff\xff\xff\xff\xff\xfe\xfe\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:${profile}/bin/box64:F
EOF
[[ -e /proc/sys/fs/binfmt_misc/x86_64 ]] && echo -1 > /proc/sys/fs/binfmt_misc/x86_64
systemctl restart systemd-binfmt
cat /proc/sys/fs/binfmt_misc/x86_64
