#!/usr/bin/env bash
# setup-nginx-pq.sh: put a post-quantum-only HTTPS server on qimono.online.
#
# Qimono (TM) policy P3: fail fast, zero classical fallback.
# Run on the VPS (Ubuntu 26.10) as root:
#
#   sudo bash vps-ubuntu/scripts/setup-nginx-pq.sh --email you@qimono.vip
#
# Steps (any failure stops the script, exit 1):
#   1. OpenSSL 3.5+ with X25519MLKEM768, and DNS for the domain points here.
#   2. Install nginx and certbot; nginx must be built against OpenSSL 3.5+.
#   3. Port 80 serves only the ACME challenge and a 301 to HTTPS. No content,
#      no secrets: plain HTTP carries nothing worth harvesting.
#   4. Let's Encrypt certificate (ECDSA P-256). Certificates are classical
#      authentication; no browser accepts post-quantum certificates yet.
#      Authenticity of content comes from ML-DSA signatures, not from HTTPS.
#   5. HTTPS server: TLSv1.3 only, ssl_ecdh_curve X25519MLKEM768 (nothing
#      after it). A client without ML-KEM gets a handshake failure.
#   6. Run check-pq-fail-fast.sh: X25519MLKEM768 must work, X25519 and P-256
#      must be refused.

set -euo pipefail

DOMAIN="qimono.online"
EMAIL=""
WEBROOT="/var/www/qimono.online"
while [ $# -gt 0 ]; do
  case "$1" in
    --domain) DOMAIN="$2"; shift 2 ;;
    --email) EMAIL="$2"; shift 2 ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

die() { printf '  FAIL  %s\n\nStopped (fail fast).\n' "$*" >&2; exit 1; }
ok() { printf '  PASS  %s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }

[ "$(id -u)" -eq 0 ] || die "run as root (sudo)."
[ -n "$EMAIL" ] || die "--email is required (Let's Encrypt expiry notices)."
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"

step "1. OpenSSL and DNS"
OSSL=$(openssl version | awk '{print $2}')
case "$OSSL" in 3.[5-9]*|3.[1-9][0-9]*|[4-9].*) ok "OpenSSL $OSSL" ;; *) die "OpenSSL $OSSL is older than 3.5" ;; esac
openssl list -kem-algorithms 2>/dev/null | grep -qi 'ML-KEM-768' || die "OpenSSL has no ML-KEM-768"
ok "ML-KEM-768 available"
MYIP=$(curl -4 -fsS --max-time 10 https://api.ipify.org || true)
DNSIP=$(getent ahostsv4 "$DOMAIN" | awk 'NR==1{print $1}')
[ -n "$DNSIP" ] || die "$DOMAIN does not resolve"
if [ -n "$MYIP" ] && [ "$MYIP" != "$DNSIP" ]; then die "$DOMAIN -> $DNSIP but this VPS is $MYIP"; fi
ok "$DOMAIN -> $DNSIP"

step "2. nginx and certbot"
DEBIAN_FRONTEND=noninteractive apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nginx certbot >/dev/null
NGX_SSL=$(nginx -V 2>&1 | sed -n 's/.*built with OpenSSL \([0-9.]*\).*/\1/p')
case "$NGX_SSL" in 3.[5-9]*|3.[1-9][0-9]*|[4-9].*) ok "nginx built with OpenSSL $NGX_SSL" ;; *) die "nginx built with OpenSSL '$NGX_SSL' (need 3.5+)" ;; esac
if command -v ufw >/dev/null && ufw status | grep -q 'Status: active'; then
  ufw allow 80/tcp >/dev/null && ufw allow 443/tcp >/dev/null && ok "ufw: 80 and 443 open"
fi

step "3. Port 80: ACME challenge and redirect only"
mkdir -p "$WEBROOT/.well-known/acme-challenge"
rm -f /etc/nginx/sites-enabled/default
cat > /etc/nginx/sites-available/qimono-online-http.conf <<EOF
# Qimono (TM): plain HTTP carries only the ACME challenge and a redirect.
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN;
    location /.well-known/acme-challenge/ { root $WEBROOT; }
    location / { return 301 https://\$host\$request_uri; }
}
EOF
ln -sf /etc/nginx/sites-available/qimono-online-http.conf /etc/nginx/sites-enabled/
nginx -t >/dev/null 2>&1 || die "nginx -t failed (port 80 config)"
systemctl enable --now nginx >/dev/null 2>&1; systemctl reload nginx
ok "port 80 ready"

step "4. Certificate (classical ECDSA: authentication only)"
if [ ! -s "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
  certbot certonly --webroot -w "$WEBROOT" -d "$DOMAIN" --key-type ecdsa \
    --email "$EMAIL" --agree-tos --non-interactive \
    --deploy-hook "systemctl reload nginx" || die "certbot failed"
fi
ok "certificate for $DOMAIN"

step "5. HTTPS: TLSv1.3, X25519MLKEM768 only"
install -d /etc/nginx/snippets
install -m 0644 "$REPO_ROOT/fleet/pq-only/nginx/qimono-pq-only.conf" /etc/nginx/snippets/qimono-pq-only.conf
# The distro nginx.conf ships `ssl_protocols TLSv1.2 TLSv1.3;` in the http block.
# Flatten it to TLSv1.3 so no config line anywhere still allows TLS 1.2.
if grep -qE '^[[:space:]]*ssl_protocols[[:space:]]' /etc/nginx/nginx.conf; then
  sed -i -E 's#^([[:space:]]*)ssl_protocols[^;]*;#\1ssl_protocols TLSv1.3;#' /etc/nginx/nginx.conf
fi
if grep -rEq 'ssl_protocols[^;]*(TLSv1\.2|TLSv1\.1|TLSv1([^.]|$)|SSLv3)' /etc/nginx/; then
  die "classical TLS protocol still allowed in nginx config: $(grep -rn 'ssl_protocols' /etc/nginx/)"
fi
ok "TLS 1.2 and older removed from all nginx config"
[ -f "$WEBROOT/index.html" ] || cat > "$WEBROOT/index.html" <<'EOF'
<!doctype html><meta charset="utf-8"><title>qimono.online</title>
<h1>qimono.online</h1>
<p>Qimono (TM). This page is served only over post-quantum key exchange (X25519MLKEM768). Classical clients are refused.</p>
EOF
cat > /etc/nginx/sites-available/qimono-online-https.conf <<EOF
# Qimono (TM): post-quantum-only HTTPS (policy P3, fail fast).
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name $DOMAIN;
    ssl_certificate     /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
    include /etc/nginx/snippets/qimono-pq-only.conf;
    add_header Strict-Transport-Security "max-age=31536000" always;
    root $WEBROOT;
}
EOF
ln -sf /etc/nginx/sites-available/qimono-online-https.conf /etc/nginx/sites-enabled/
# No other server block may offer classical groups on 443.
if grep -rn 'ssl_ecdh_curve' /etc/nginx/ | grep -v 'X25519MLKEM768;' | grep -v '^\s*#' | grep -q .; then
  die "another ssl_ecdh_curve line offers more than X25519MLKEM768: $(grep -rn ssl_ecdh_curve /etc/nginx/ | grep -v 'X25519MLKEM768;')"
fi
nginx -t >/dev/null 2>&1 || { nginx -t; die "nginx -t failed (HTTPS config)"; }
systemctl reload nginx
ok "HTTPS server live"

step "6. Proof"
bash "$HERE/check-pq-fail-fast.sh" --host "$DOMAIN" --port 443
