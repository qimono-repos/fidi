#!/bin/sh
# Qimono fleet snapshot: macOS, Linux (including Guix). No root required.
# Usage: sh scripts/fleet-health.sh [ping-host]
# Local output only. ICMP success is not proof of DNS/HTTPS availability.
LC_ALL=C; export LC_ALL
host=${1:-8.8.8.8}
case "$host" in -*|*[!a-zA-Z0-9.:_-]*|'') echo "Invalid ping host" >&2; exit 2;; esac
printf 'UTC: '; date -u '+%Y-%m-%dT%H:%M:%SZ'
printf 'OS: '; uname -srm
case "$(uname -s)" in
 Darwin) pmset -g batt ;;
 Linux)
   found=0
   for b in /sys/class/power_supply/*; do
     [ -r "$b/type" ] || continue
     [ "$(cat "$b/type")" = Battery ] || continue
     found=1
     printf 'Battery %s: ' "${b##*/}"
     for k in capacity status; do
       if [ -r "$b/$k" ]; then printf '%s=%s ' "$k" "$(cat "$b/$k")"; fi
     done
     printf '\n'
     if [ -r "$b/energy_now" ] && [ -r "$b/power_now" ] && [ "$(cat "$b/status" 2>/dev/null)" = Discharging ]; then
       awk 'NR==1{e=$1} NR==2 && $1>0{printf "Estimated runtime: %.2f h (instantaneous power)\n",e/$1}' "$b/energy_now" "$b/power_now"
     fi
   done
   [ "$found" -eq 1 ] || echo 'Battery: unavailable or absent'
   for b in /sys/class/power_supply/*; do
     [ -r "$b/online" ] && printf 'Supply %s online=%s\n' "${b##*/}" "$(cat "$b/online")"
   done
   ;;
 *) echo 'Battery: unsupported OS';;
esac
uptime 2>/dev/null || :
printf 'Network probe: %s\n' "$host"
if command -v ping >/dev/null 2>&1; then
  case "$(uname -s)" in Darwin) ping -n -c 3 -W 2000 "$host";; *) ping -n -c 3 -W 2 "$host";; esac
  rc=$?
  printf 'Ping exit: %s\n' "$rc"
else echo 'ping unavailable'; fi
if command -v curl >/dev/null 2>&1; then
  curl -sS -o /dev/null --connect-timeout 3 --max-time 6 -w 'HTTPS status: %{http_code}, time: %{time_total}s\n' https://example.com/ || echo 'HTTPS probe failed'
else echo 'curl unavailable; HTTPS not tested'; fi
