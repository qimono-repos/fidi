#!/usr/bin/env bash
# Read-only probe of the Arch WSL userland. Safe to re-run.
set -u
echo "user=$(whoami) home=$HOME"
echo "PATH=$PATH"
echo "--- tools ---"
for c in git zsh nvim emacs rg fd fzf uv python3 ollama opencode jupyter oh-my-posh fastfetch tmux stow guix nix gcc make rustc cargo java cmake ninja bat tree-sitter fc-list; do
  if command -v "$c" >/dev/null 2>&1; then
    echo "$c $(command -v "$c")"
  else
    echo "$c missing"
  fi
done
echo "--- guix ---"
guix --version 2>/dev/null | head -1 || echo "guix not runnable"
ls -ld /var/guix /gnu/store 2>&1 | head
echo "--- nix ---"
nix --version 2>/dev/null || echo "nix not runnable"
ls -ld /nix /nix/var/nix/daemon-socket 2>&1
echo "--- disk ---"
df -h / | tail -1
echo "--- mem ---"
free -h | head -2
echo "--- shell ---"
echo "SHELL=$SHELL"
getent passwd "$(whoami)" | cut -d: -f7
