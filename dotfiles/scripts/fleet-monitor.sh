#!/bin/sh
# Local append-only Unix monitor. Ctrl+C stops. No background service.
# Usage: sh scripts/fleet-monitor.sh [seconds] [logfile]
interval=${1:-300}
case "$interval" in ''|*[!0-9]*) echo 'Interval must be an integer >= 10' >&2; exit 2;; esac
[ "$interval" -ge 10 ] || exit 2
umask 077
dir=${XDG_STATE_HOME:-"$HOME/.local/state"}/qimono
mkdir -p "$dir" || exit 1
log=${2:-"$dir/fleet-health.log"}
base=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd) || exit 1
trap 'exit 0' INT TERM
while :; do
  { printf '\n--- snapshot ---\n'; sh "$base/fleet-health.sh"; } >> "$log" 2>&1 || exit 1
  printf 'Snapshot appended to %s\n' "$log"
  sleep "$interval"
done
