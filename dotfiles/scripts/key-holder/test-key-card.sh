#!/usr/bin/env bash
# test-key-card.sh: check that a NEW SD card is genuine before it becomes a
# Qimono (TM) key card. macOS (MacBook, Mac mini) and Linux.
#
# Counterfeit cards report a large size but silently lose data past their real
# flash (SD-CARD-TEST.md). This wraps f3 (f3write / f3read), which fills the
# free space with test files and reads them back.
#
#   brew install f3              # macOS
#   sudo apt install f3          # Ubuntu
#
#   bash scripts/key-holder/test-key-card.sh write  /Volumes/CARD
#   # eject the card, take it out, put it back in (empties the cache)
#   bash scripts/key-holder/test-key-card.sh verify /Volumes/CARD
#   bash scripts/key-holder/test-key-card.sh cleanup /Volumes/CARD
#
# Hardware check ONLY. Never put key material on the card from this machine:
# the key is generated and used only in the offline Guix lobby
# (SD-KEY-HOLDER-README.md), which reformats the card with LUKS2.
# Fail fast: any lost data rejects the card.

set -euo pipefail

die() { printf 'FAIL  %s\n' "$*" >&2; exit 1; }

[ $# -eq 2 ] || { sed -n '2,22p' "$0"; exit 2; }
MODE="$1"
MP="${2%/}"

[ -d "$MP" ] || die "$MP is not a directory (is the card mounted?)"
case "$MP" in
  /|/home|/home/*|/Users|/Users/*|"$HOME"|/System*|/usr*|/var*|/etc*|/boot*)
    die "$MP looks like a system or home directory. Refusing." ;;
esac
# The mount point must be its own filesystem, not a folder on the system disk.
if [ "$(df -P "$MP" | awk 'NR==2{print $6}')" != "$MP" ]; then
  die "$MP is not a mount point. Point at the card's mount point itself."
fi

need() { command -v "$1" >/dev/null 2>&1 || die "$1 not found. Install f3 (macOS: brew install f3, Ubuntu: sudo apt install f3)."; }

case "$MODE" in
  write)
    need f3write
    df -h "$MP"
    echo "Compare the size above with the label printed on the card."
    f3write "$MP"
    echo
    echo "Now eject the card, take it out, put it back in, then run:"
    echo "  bash $0 verify $MP"
    ;;
  verify)
    need f3read
    LOG=$(mktemp)
    f3read "$MP" | tee "$LOG"
    LOST=$(grep -E '^[[:space:]]*Data LOST:' "$LOG" || true)
    rm -f "$LOG"
    [ -n "$LOST" ] || die "could not find the 'Data LOST' line in the f3read output"
    if printf '%s\n' "$LOST" | grep -qE 'Data LOST:[[:space:]]+0\.00 Byte'; then
      echo "PASS  No data lost. The card is genuine for its reported size."
      echo "Next: bash $0 cleanup $MP, then take the card to the Guix lobby."
    else
      die "$LOST  This card loses data. Do not use it for the key. Return it."
    fi
    ;;
  cleanup)
    find "$MP" -maxdepth 1 -name '*.h2w' -type f -delete
    echo "Removed the f3 test files from $MP."
    ;;
  *)
    die "mode must be write, verify or cleanup"
    ;;
esac
