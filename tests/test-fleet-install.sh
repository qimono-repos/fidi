#!/usr/bin/env bash
# Tests for dotfiles/fleet/install. Offline: the kit is served from file://.
#   bash tests/test-fleet-install.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FLEET="$ROOT/dotfiles/fleet"
INSTALL="$FLEET/install"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

check() { # name, 0 when the test passed
  if [ "$2" -eq 0 ]; then echo "PASS  $1"; else echo "FAIL  $1"; sed 's/^/      /' "$TMP/out"; fails=$((fails + 1)); fi
}
fresh() { export HOME="$TMP/home"; rm -rf "$HOME"; mkdir -p "$HOME"; }
export QIMONO_FLEET_BASE_URL="file://$FLEET"

fresh
bash -s -- --dry-run < "$INSTALL" > "$TMP/out" 2>&1
code=$?
[ $code -eq 0 ] && [ -f "$HOME/.qimono/fleet/guix.sh" ] && grep -q PLAN "$TMP/out"
check "piped dry run passes, so every pin matches its file" $?

fresh
bash "$INSTALL" -- --dry-run > "$TMP/out" 2>&1
check "a leading -- is accepted" $?

if command -v dash >/dev/null; then
  fresh
  dash < "$INSTALL" > "$TMP/out" 2>&1
  [ $? -eq 2 ] && grep -q "needs bash" "$TMP/out" && [ ! -e "$HOME/.qimono" ]
  check "piped to dash: clear message, nothing done" $?
else
  echo "SKIP  dash is not installed"
fi

# A tampered kit file must stop the run and must never be executed.
mkdir "$TMP/evil"
cp "$FLEET/guix.sh" "$FLEET/brew.sh" "$FLEET/Brewfile" "$TMP/evil/"
for f in guix.sh brew.sh; do echo 'touch "$HOME/PWNED"' >> "$TMP/evil/$f"; done
fresh
QIMONO_FLEET_BASE_URL="file://$TMP/evil" bash < "$INSTALL" > "$TMP/out" 2>&1
[ $? -ne 0 ] && grep -q mismatch "$TMP/out" && [ ! -e "$HOME/PWNED" ] && [ ! -e "$HOME/.qimono" ]
check "tampered kit: stops, runs nothing, installs nothing" $?

# Cut the script at every line but the last: nothing may ever reach the disk.
lines=$(wc -l < "$INSTALL")
bad_cut=""
for n in $(seq 1 $((lines - 1))); do
  fresh
  head -n "$n" "$INSTALL" | bash > "$TMP/out" 2>&1
  [ -z "$(ls -A "$HOME")" ] || bad_cut="$bad_cut $n"
done
# The last line, byte by byte: everything short of the closing brace is inert.
size=$(wc -c < "$INSTALL")
last=$(tail -n 1 "$INSTALL" | wc -c)
for n in $(seq $((size - last)) $((size - 2))); do
  fresh
  head -c "$n" "$INSTALL" | bash > "$TMP/out" 2>&1
  [ -z "$(ls -A "$HOME")" ] || bad_cut="$bad_cut byte:$n"
done
[ -z "$bad_cut" ]
check "download cut anywhere runs nothing" $?

[ "$fails" -eq 0 ] || { echo "$fails failed"; exit 1; }
echo "all passed"
