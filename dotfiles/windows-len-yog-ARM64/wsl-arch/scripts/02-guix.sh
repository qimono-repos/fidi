#!/usr/bin/env bash
# 02-guix.sh: GNU Guix (aarch64-linux) on the Arch WSL box (run as root).
#
#   wsl -d arch -u root -- bash /mnt/c/.../wsl-arch/scripts/02-guix.sh
#
# Uses the upstream guix-install.sh (it verifies the release tarball's
# OpenPGP signature, creates guixbuild users, installs the systemd units and
# authorizes the official substitute keys). Answers its prompts with "yes".
# Idempotent: skips when guix-daemon is already active.
set -euo pipefail
[[ "$(id -u)" -eq 0 ]] || { echo "run as root" >&2; exit 1; }

if systemctl is-active --quiet guix-daemon && command -v guix >/dev/null; then
  echo "guix already installed: $(guix --version | head -1)"
  exit 0
fi

work="$(mktemp -d /tmp/guix-install.XXXXXX)"
cd "$work"
curl -fsSL -o guix-install.sh https://guix.gnu.org/guix-install.sh
chmod +x guix-install.sh
# Prompts: fetch keys, enable substitutes, customize bash prompt/env, ...
# `yes` dies of SIGPIPE when the installer exits; don't let pipefail see it.
{ yes || true; } | ./guix-install.sh

systemctl enable --now guix-daemon
systemctl is-active guix-daemon
guix --version | head -1
