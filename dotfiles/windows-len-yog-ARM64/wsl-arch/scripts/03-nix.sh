#!/usr/bin/env bash
# 03-nix.sh: multi-user Nix (aarch64-linux) on the Arch WSL box (run as root).
#
#   wsl -d arch -u root --exec bash /mnt/c/.../wsl-arch/scripts/03-nix.sh
#
# Nix is the escape hatch (package-manager rank 5): it owns Flutter, the
# Android SDK and babashka, pinned by nix/flake.lock. Guix (rank 1) owns the
# JDK + Clojure. Both daemons coexist: /gnu + guixbuild vs /nix + nixbld.
# Idempotent: skips the installer when nix-daemon is already active.
set -euo pipefail
[[ "$(id -u)" -eq 0 ]] || { echo "run as root" >&2; exit 1; }

if ! systemctl is-active --quiet nix-daemon; then
  work="$(mktemp -d /tmp/nix-install.XXXXXX)"
  curl -fsSL -o "$work/install" https://nixos.org/nix/install
  sh "$work/install" --daemon --yes
fi

conf=/etc/nix/nix.conf
add() { grep -qxF "$1" "$conf" || echo "$1" >> "$conf"; }
add 'experimental-features = nix-command flakes'
add 'max-jobs = auto'
add 'trusted-users = root @wheel'
systemctl restart nix-daemon
systemctl is-active nix-daemon
/nix/var/nix/profiles/default/bin/nix --version
