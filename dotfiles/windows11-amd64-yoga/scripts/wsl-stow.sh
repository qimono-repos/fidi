#!/usr/bin/env bash
# Apply the WSL Arch stow packages into $HOME. Safe to re-run.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STOW_DIR="$ROOT/wsl/stow-source"
TARGET="${STOW_TARGET:-$HOME}"
PACKAGES=(shell emacs nvim jupyter opencode)

if ! command -v stow >/dev/null 2>&1; then
  echo "error: stow not on PATH. Install with: guix install stow" >&2
  exit 1
fi

echo "stow -> -d wsl/stow-source  target=$TARGET  packages=${PACKAGES[*]}"
stow -d "$STOW_DIR" -t "$TARGET" -v --restow --no-folding "${PACKAGES[@]}"
echo "OK: WSL stow packages applied."
