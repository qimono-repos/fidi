#!/usr/bin/env bash
# Install Git LFS and download the large archives in this clone.
# .gitattributes sends *.tar.gz, *.zip, and *.apk through Git LFS.
# Without the tool, those paths stay as tiny pointer files.
# Idempotent. On Ubuntu hosts, apt is preferred so git-lfs matches host git.

set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

if ! git lfs version >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install git-lfs
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y git-lfs
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y git-lfs
  elif command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --noconfirm git-lfs
  elif command -v guix >/dev/null 2>&1; then
    guix install git-lfs
  else
    echo "git-lfs is not installed, and no known package manager was found." >&2
    exit 1
  fi
fi

git lfs install
git lfs pull

jdk="downloads/OpenJDK17U-jdk_x64_linux_hotspot_17.0.11_9.tar.gz"
bytes="$(wc -c < "$jdk" | tr -d '[:space:]')"
if [ "$bytes" -lt 1000000 ]; then
  echo "OpenJDK file is ${bytes} bytes. That is a Git LFS pointer, not the archive." >&2
  exit 1
fi

echo "Git LFS ready."
echo "  OpenJDK archive: ${bytes} bytes"
