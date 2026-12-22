#!/usr/bin/env bash
# check-pq-fail-fast.sh: is this host post-quantum ONLY (no classical fallback)?
#
# Qimono (TM) fleet check for the Q-day game and the fail-fast policy
# (fleet/FAIL-FAST-PQ.md). Run it on the VPS as root:
#
#   sudo bash vps-ubuntu/scripts/check-pq-fail-fast.sh [--host qimono.online] [--port 443]
#
# What it checks, in order:
#   1. OpenSSL on this machine is 3.5 or newer and knows X25519MLKEM768.
#   2. nginx (if installed) is built with OpenSSL 3.5+, pins TLSv1.3 only and
#      pins ssl_ecdh_curve to X25519MLKEM768 with no classical group.
#   3. A live TLS handshake to --host:--port succeeds with X25519MLKEM768 and
#      FAILS with classical groups (X25519, P-256). The failure is the point.
#   4. sshd (if installed) offers only post-quantum key exchange, and a client
#      that insists on classical curve25519 is refused.
#
# Exit status: 0 when nothing FAILed (SKIPs are fine), 1 otherwise.
# It changes nothing on the system.

set -u

HOST="qimono.online"
PORT="443"
SSH_TARGET="localhost"
while [ $# -gt 0 ]; do
  case "$1" in
    --host) HOST="$2"; shift 2 ;;
    --port) PORT="$2"; shift 2 ;;
    --ssh-target) SSH_TARGET="$2"; shift 2 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

PASS=0; FAIL=0; SKIP=0
pass() { PASS=$((PASS+1)); printf '  PASS  %s\n' "$*"; }
fail() { FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$*"; }
skip() { SKIP=$((SKIP+1)); printf '  SKIP  %s\n' "$*"; }
section() { printf '\n== %s\n' "$*"; }

# version_ge A B: true when version A >= B (numeric, dotted)
version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

# Key exchange algorithms that are post-quantum (hybrids whose PQ half carries security).
PQ_SSH_KEX="mlkem768x25519-sha256 mlkem768nistp256-sha256 mlkem1024nistp384-sha384 sntrup761x25519-sha512 sntrup761x25519-sha512@openssh.com"

# ---------------------------------------------------------------- 1. OpenSSL
section "1. OpenSSL on this host"
if ! command -v openssl >/dev/null 2>&1; then
  fail "openssl is not installed"
else
  OSSL_VER=$(openssl version | awk '{print $2}' | sed 's/[^0-9.].*//')
  if version_ge "$OSSL_VER" "3.5"; then
    pass "OpenSSL $OSSL_VER (3.5 or newer has ML-KEM)"
  else
    fail "OpenSSL $OSSL_VER is older than 3.5: no ML-KEM, so no post-quantum TLS"
  fi
  if openssl list -kem-algorithms 2>/dev/null | grep -qi 'X25519MLKEM768'; then
    pass "X25519MLKEM768 is available in the default provider"
  else
    fail "X25519MLKEM768 not listed by 'openssl list -kem-algorithms'"
  fi
fi

# ---------------------------------------------------------------- 2. nginx config
section "2. nginx configuration"
if ! command -v nginx >/dev/null 2>&1; then
  skip "nginx is not installed (nothing to check)"
else
  NGX_V=$(nginx -V 2>&1)
  BUILT=$(printf '%s\n' "$NGX_V" | sed -n 's/.*built with OpenSSL \([0-9.]*\).*/\1/p' | head -n1)
  RUNNING=$(printf '%s\n' "$NGX_V" | sed -n 's/.*running with OpenSSL \([0-9.]*\).*/\1/p' | head -n1)
  [ -z "$RUNNING" ] && RUNNING="$BUILT"
  if [ -n "$RUNNING" ] && version_ge "$RUNNING" "3.5"; then
    pass "nginx uses OpenSSL $RUNNING"
  else
    fail "nginx uses OpenSSL ${RUNNING:-unknown}; post-quantum TLS needs 3.5 or newer"
  fi

  CONF=$(nginx -T 2>/dev/null)
  if [ -z "$CONF" ]; then
    fail "could not read the configuration with 'nginx -T' (run as root)"
  else
    CURVES=$(printf '%s\n' "$CONF" | grep -E '^[[:space:]]*ssl_ecdh_curve[[:space:]]' | sed 's/#.*//' | awk '{print $2}' | tr -d ';' | sort -u)
    if [ -z "$CURVES" ]; then
      fail "ssl_ecdh_curve is not set: the OpenSSL default list also offers classical groups (fallback)"
    else
      for c in $CURVES; do
        bad=$(printf '%s\n' "$c" | tr ':' '\n' | grep -v -x 'X25519MLKEM768')
        if [ -z "$bad" ]; then
          pass "ssl_ecdh_curve $c"
        else
          fail "ssl_ecdh_curve $c also allows: $(echo $bad) (classical fallback)"
        fi
      done
    fi
    PROTOS=$(printf '%s\n' "$CONF" | grep -E '^[[:space:]]*ssl_protocols[[:space:]]' | sed 's/#.*//' | sed 's/ssl_protocols//' | tr -d ';' | sort -u)
    if [ -z "$PROTOS" ]; then
      fail "ssl_protocols is not set: TLS 1.2 may be allowed (ML-KEM groups exist only in TLS 1.3)"
    else
      printf '%s\n' "$PROTOS" | while read -r line; do
        [ -z "$line" ] && continue
        if [ "$(echo $line)" = "TLSv1.3" ]; then echo "  PASS  ssl_protocols TLSv1.3"; else echo "  FAIL  ssl_protocols $line (allow only TLSv1.3)"; fi
      done | tee /tmp/qimono-pq-protos.$$
      if grep -q FAIL /tmp/qimono-pq-protos.$$; then FAIL=$((FAIL+1)); else PASS=$((PASS+1)); fi
      rm -f /tmp/qimono-pq-protos.$$
    fi
  fi
fi

# ---------------------------------------------------------------- 3. live TLS
section "3. Live TLS handshakes to $HOST:$PORT"
tls_try() { # $1 = groups; prints openssl output
  timeout 15 openssl s_client -connect "$HOST:$PORT" -servername "$HOST" \
    -tls1_3 -groups "$1" </dev/null 2>&1
}
handshake_ok() { # stdin: s_client output
  grep -qE '^(New, TLSv1\.3|    Protocol  : TLSv1\.3)|Cipher is TLS_' && ! grep -qiE 'handshake failure|alert|no peer certificate available'
}
if ! command -v openssl >/dev/null 2>&1; then
  skip "openssl missing, live checks not possible"
elif ! openssl list -kem-algorithms 2>/dev/null | grep -qi 'X25519MLKEM768'; then
  fail "this machine's OpenSSL cannot offer X25519MLKEM768, so it cannot test the server (see section 1)"
elif ! timeout 5 bash -c "exec 3<>/dev/tcp/$HOST/$PORT" 2>/dev/null; then
  skip "nothing answers on $HOST:$PORT yet"
else
  PQ_OUT=$(tls_try X25519MLKEM768)
  if printf '%s\n' "$PQ_OUT" | handshake_ok; then
    GROUP=$(printf '%s\n' "$PQ_OUT" | grep -iE 'Negotiated TLS1\.3 group|Server Temp Key' | head -n1 | sed 's/^[[:space:]]*//')
    pass "X25519MLKEM768 handshake succeeded ${GROUP:+($GROUP)}"
  else
    fail "X25519MLKEM768 handshake failed: the server is not post-quantum"
  fi
  for g in X25519 P-256; do
    if tls_try "$g" | handshake_ok; then
      fail "classical group $g was ACCEPTED (fallback exists)"
    else
      pass "classical group $g was refused"
    fi
  done

fi

# ---------------------------------------------------------------- 4. SSH
section "4. SSH key exchange"
if command -v ssh >/dev/null 2>&1; then
  printf '  info  client: %s\n' "$(ssh -V 2>&1)"
fi
if ! command -v sshd >/dev/null 2>&1 && [ ! -x /usr/sbin/sshd ]; then
  skip "sshd is not installed"
else
  SSHD=$(command -v sshd || echo /usr/sbin/sshd)
  KEX=$("$SSHD" -T 2>/dev/null | awk 'tolower($1)=="kexalgorithms"{print $2}')
  if [ -z "$KEX" ]; then
    fail "could not read 'sshd -T' (run as root)"
  else
    nonpq=""
    for k in $(printf '%s\n' "$KEX" | tr ',' ' '); do
      case " $PQ_SSH_KEX " in *" $k "*) ;; *) nonpq="$nonpq $k" ;; esac
    done
    if [ -z "$nonpq" ]; then
      pass "sshd KexAlgorithms are post-quantum only: $KEX"
    else
      fail "sshd also offers classical key exchange:$nonpq"
    fi
  fi
  if command -v ssh >/dev/null 2>&1; then
    OUT=$(ssh -o BatchMode=yes -o ConnectTimeout=5 -o KexAlgorithms=curve25519-sha256 \
             -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
             "$SSH_TARGET" true 2>&1)
    if printf '%s\n' "$OUT" | grep -qi 'no matching key exchange method'; then
      pass "a classical-only client (curve25519-sha256) is refused by $SSH_TARGET"
    elif printf '%s\n' "$OUT" | grep -qiE 'connection refused|timed out|could not resolve'; then
      skip "could not reach sshd on $SSH_TARGET"
    else
      fail "a classical-only client got past key exchange on $SSH_TARGET"
    fi
  fi
fi

printf '\n== Summary: %d pass, %d fail, %d skip\n' "$PASS" "$FAIL" "$SKIP"
if [ "$FAIL" -gt 0 ]; then
  echo "Not post-quantum only. Fix with the templates in fleet/pq-only/ (fleet/FAIL-FAST-PQ.md)."
  exit 1
fi
echo "Post-quantum only on everything that is installed and reachable."
exit 0
