#!/usr/bin/env bash
# publish-installer.sh: serve fleet/install at https://qimono.online/install.
#
# Run on the VPS, from an up-to-date clone:
#   sudo bash vps-ubuntu/scripts/publish-installer.sh
#
# It copies one file into the web root that setup-nginx-pq.sh created and does
# not touch the nginx settings, so the site stays post-quantum only (P3).
# Run it again after every change to fleet/install: the copy does not follow git.

set -euo pipefail

WEBROOT="/var/www/qimono.online"
URL="https://qimono.online/install"
SRC="$(cd "$(dirname "$0")/../.." && pwd)/fleet/install"

die() { printf '  FAIL  %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "run as root (sudo)."
[ -d "$WEBROOT" ] || die "$WEBROOT is missing: run setup-nginx-pq.sh first."
bash -n "$SRC" || die "$SRC has a syntax error."
install -m 0644 "$SRC" "$WEBROOT/install"

# Compare what the world gets with what is in git.
want="$(sha256sum "$SRC" | cut -d' ' -f1)"
got="$(curl -fsS --max-time 20 "$URL" | sha256sum | cut -d' ' -f1)" || die "cannot fetch $URL"
[ "$want" = "$got" ] || die "$URL serves $got, expected $want"
printf '  PASS  %s serves %s\n' "$URL" "$want"
