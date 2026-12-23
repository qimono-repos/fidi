#!/usr/bin/env bash
# install-openssh-pqc.sh: post-quantum-only SSH on macOS and Ubuntu (Homebrew).
#
# Qimono (TM) policy P3: fail fast, zero classical fallback.
# Twin of windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1.
# Written for bash 3.2 too (the /bin/bash that ships with macOS).
#
# Client mode (default), run as your normal user, NOT root (brew refuses root):
#
#   bash scripts/ssh-pq/install-openssh-pqc.sh               # fix and verify
#   bash scripts/ssh-pq/install-openssh-pqc.sh --check-only  # verify only
#
#   1. OpenSSH 10+ as the ssh your login shell runs. If older: brew install
#      openssh and put Homebrew ahead of /usr/bin in the login shell's PATH.
#   2. Client pin: ~/.ssh/config.d/10-qimono-pq-only.conf (from
#      fleet/pq-only/ssh_config.d), included at the top of ~/.ssh/config, so
#      every host must do mlkem768x25519-sha256 or the connection is refused.
#   3. Acceptance test in a NEW login shell: ssh -V >= 10, ssh -G shows only
#      mlkem768x25519-sha256, and a live handshake with github.com uses it.
#
# Server mode, Ubuntu machines that run sshd, as root:
#
#   sudo bash scripts/ssh-pq/install-openssh-pqc.sh --server
#
#   Homebrew cannot replace the system sshd, so the distro's openssh-server
#   must already be 9.9+ (Ubuntu 25.04 or newer). Older: stop and upgrade the
#   release (vps-ubuntu/scripts/upgrade-ubuntu-release.sh). Installs
#   fleet/pq-only/sshd_config.d/10-qimono-pq-only.conf, runs sshd -t, reloads.
#   Keep your current SSH session open until a new login works.
#
# Afterwards, rerun scripts/git-pq/git-quantum-ready.sh so Git's
# core.sshCommand points at the new ssh.

set -u

MIN_SSH="10.0"
MIN_SSHD="9.9"
KEX="mlkem768x25519-sha256"
MODE="client"
CHECK_ONLY=0
TEST_HOST="github.com"
while [ $# -gt 0 ]; do
  case "$1" in
    --check-only) CHECK_ONLY=1; shift ;;
    --server) MODE="server"; shift ;;
    --test-host) TEST_HOST="$2"; shift 2 ;;
    -h|--help) sed -n '2,33p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
CLIENT_PIN="$REPO_ROOT/fleet/pq-only/ssh_config.d/10-qimono-pq-only.conf"
SERVER_PIN="$REPO_ROOT/fleet/pq-only/sshd_config.d/10-qimono-pq-only.conf"

FAILS=0
pass() { printf '  PASS  %s\n' "$*"; }
fail() { printf '  FAIL  %s\n' "$*"; FAILS=$((FAILS+1)); }
info() { printf '  info  %s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
stop_now() { printf '  FAIL  %s\n\nNot quantum-ready. Fail fast: stopping here.\n' "$*"; exit 1; }

ver_ge() {
  awk -v a="$1" -v b="$2" 'BEGIN {
    n = split(a, x, "."); m = split(b, y, "."); k = (n > m ? n : m)
    for (i = 1; i <= k; i++) { xi = x[i] + 0; yi = y[i] + 0
      if (xi > yi) exit 0; if (xi < yi) exit 1 }
    exit 0 }'
}
# "OpenSSH_10.2p1, ..." -> 10.2
ssh_ver() { "$1" -V 2>&1 | sed -n 's/^OpenSSH_\([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | head -n1; }

# ------------------------------------------------------------------ server
if [ "$MODE" = "server" ]; then
  echo "=== sshd post-quantum only (fail fast, zero fallback) ==="
  [ "$(uname -s)" = "Linux" ] || stop_now "--server is for the Ubuntu machines. macOS stays a client."
  [ "$(id -u)" -eq 0 ] || stop_now "--server needs root (sudo)."
  command -v sshd >/dev/null 2>&1 || [ -x /usr/sbin/sshd ] || stop_now "no sshd on this machine; nothing to do in server mode."
  SSHD=$(command -v sshd || echo /usr/sbin/sshd)
  step "1. Server version (minimum $MIN_SSHD)"
  SV=$(dpkg-query -W -f='${Version}' openssh-server 2>/dev/null | sed -n 's/^[0-9]*:*\([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')
  [ -n "$SV" ] || SV=$(ssh_ver /usr/bin/ssh)
  { [ -n "$SV" ] && ver_ge "$SV" "$MIN_SSHD"; } || stop_now "openssh-server ${SV:-unknown} cannot do $KEX. Upgrade Ubuntu first (vps-ubuntu/scripts/upgrade-ubuntu-release.sh)."
  pass "openssh-server $SV"
  step "2. Drop-in"
  if [ "$CHECK_ONLY" -eq 0 ]; then
    install -m 0644 "$SERVER_PIN" /etc/ssh/sshd_config.d/10-qimono-pq-only.conf
    "$SSHD" -t || { rm -f /etc/ssh/sshd_config.d/10-qimono-pq-only.conf; stop_now "sshd -t failed; drop-in removed again."; }
    systemctl reload ssh 2>/dev/null || systemctl reload sshd || stop_now "could not reload sshd"
  fi
  K=$("$SSHD" -T 2>/dev/null | awk 'tolower($1)=="kexalgorithms"{print $2}')
  if [ "$K" = "$KEX" ]; then pass "sshd offers only $K"; else fail "sshd offers '$K' (another file in sshd_config.d may win: first value counts)"; fi
  step "3. Proof"
  if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
       -o KexAlgorithms=curve25519-sha256 -p 22 nobody@127.0.0.1 true 2>&1 | grep -qi 'no matching key exchange'; then
    pass "a classical curve25519 client is refused"
  else
    fail "could not confirm that classical key exchange is refused"
  fi
  echo
  [ "$FAILS" -eq 0 ] || { echo "Not quantum-ready: $FAILS failure(s)."; exit 1; }
  echo "sshd is post-quantum only. Test a NEW login from another machine before closing this session."
  exit 0
fi

# ------------------------------------------------------------------ client
echo "=== OpenSSH client post-quantum only (fail fast, zero fallback) ==="
[ "$(id -u)" -ne 0 ] || stop_now "client mode runs as your normal user, not root (Homebrew refuses root)."
[ "$CHECK_ONLY" -eq 1 ] && echo "Mode: check only (no installs, no config changes)"

LOGIN_SHELL="${SHELL:-/bin/bash}"
login_ssh() { "$LOGIN_SHELL" -lc 'command -v ssh' 2>/dev/null | tail -n1; }

find_brew() {
  for b in "$(command -v brew 2>/dev/null)" /opt/homebrew/bin/brew /usr/local/bin/brew \
           /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
    [ -n "$b" ] && [ -x "$b" ] && { echo "$b"; return 0; }
  done
  return 1
}

step "1. OpenSSH client (minimum $MIN_SSH) in a login shell ($LOGIN_SHELL)"
SSH=$(login_ssh); V=""
[ -n "$SSH" ] && V=$(ssh_ver "$SSH")
info "login shell runs ${SSH:-no ssh} (${V:-unknown})"
if [ -z "$V" ] || ! ver_ge "$V" "$MIN_SSH"; then
  [ "$CHECK_ONLY" -eq 1 ] && stop_now "ssh ${V:-missing}; OpenSSH $MIN_SSH or newer is required."
  BREW=$(find_brew) || stop_now "Homebrew not found. Install it (https://brew.sh), then rerun."
  info "installing OpenSSH with $BREW"
  "$BREW" install openssh || "$BREW" upgrade openssh || stop_now "brew could not install openssh"
  BSSH="$("$BREW" --prefix)/bin/ssh"
  BV=$(ssh_ver "$BSSH")
  { [ -n "$BV" ] && ver_ge "$BV" "$MIN_SSH"; } || stop_now "Homebrew's ssh is ${BV:-missing}; need $MIN_SSH+."
  # Make the login shell find Homebrew's ssh before /usr/bin/ssh.
  case "$(basename "$LOGIN_SHELL")" in
    zsh) PROFILE="$HOME/.zprofile" ;;
    bash) if [ "$(uname -s)" = "Darwin" ]; then PROFILE="$HOME/.bash_profile"; else PROFILE="$HOME/.profile"; fi ;;
    *) PROFILE="$HOME/.profile" ;;
  esac
  LINE="eval \"\$($BREW shellenv)\"  # Qimono (TM): Homebrew OpenSSH 10+ before the system ssh"
  if ! grep -qF "$BREW shellenv" "$PROFILE" 2>/dev/null; then
    printf '\n%s\n' "$LINE" >> "$PROFILE"
    info "added Homebrew shellenv to $PROFILE"
  fi
  SSH=$(login_ssh); V=$(ssh_ver "$SSH")
  { [ -n "$V" ] && ver_ge "$V" "$MIN_SSH"; } || stop_now "a login shell still runs $SSH ($V). Check $PROFILE: something puts /usr/bin first."
fi
pass "ssh $V ($SSH)"

step "2. Client pin: $KEX only"
CONF="$HOME/.ssh/config"; DIR="$HOME/.ssh/config.d"; PIN="$DIR/10-qimono-pq-only.conf"
INCLUDE="Include ~/.ssh/config.d/*.conf"
if [ "$CHECK_ONLY" -eq 0 ]; then
  mkdir -p "$DIR" && chmod 700 "$HOME/.ssh" "$DIR"
  {
    echo "# Installed by dotfiles scripts/ssh-pq/install-openssh-pqc.sh. Do not edit here;"
    echo "# edit fleet/pq-only/ssh_config.d/10-qimono-pq-only.conf and rerun."
    echo "# macOS options such as UseKeychain are unknown to Homebrew OpenSSH."
    echo "IgnoreUnknown UseKeychain,WarnWeakCrypto"
    cat "$CLIENT_PIN"
  } > "$PIN"
  chmod 600 "$PIN"
  touch "$CONF" && chmod 600 "$CONF"
  if [ "$(grep -v '^[[:space:]]*\(#\|$\)' "$CONF" | head -n1)" != "$INCLUDE" ]; then
    TMP=$(mktemp)
    { echo "$INCLUDE"; echo; grep -vxF "$INCLUDE" "$CONF"; } > "$TMP" && cat "$TMP" > "$CONF" && rm -f "$TMP"
    info "Include line placed at the top of $CONF (first value wins in ssh_config)"
  fi
fi
G=$("$SSH" -G example.invalid 2>&1 | awk '$1=="kexalgorithms"{print $2}')
if [ "$G" = "$KEX" ]; then pass "ssh -G: kexalgorithms $G"; else fail "ssh -G: kexalgorithms '$G' (expected only $KEX)"; fi
if grep -n -i '^[[:space:]]*KexAlgorithms' "$CONF" 2>/dev/null | grep -v "$KEX" | grep -q .; then
  info "other KexAlgorithms lines in $CONF are shadowed by the pin; remove them to avoid confusion:"
  grep -n -i '^[[:space:]]*KexAlgorithms' "$CONF" | sed 's/^/        /'
fi

step "3. Live key agreement with $TEST_HOST"
PROBE=$("$SSH" -v -o BatchMode=yes -o ConnectTimeout=15 -T "git@$TEST_HOST" 2>&1)
if printf '%s\n' "$PROBE" | grep -q "kex: algorithm: $KEX"; then
  pass "$TEST_HOST negotiated $KEX"
elif printf '%s\n' "$PROBE" | grep -qi 'no matching key exchange'; then
  fail "$TEST_HOST does not offer $KEX: refused (no classical fallback)"
else
  fail "could not confirm the key agreement with $TEST_HOST:"
  printf '%s\n' "$PROBE" | tail -n 4 | sed 's/^/        /'
fi

echo
if [ "$FAILS" -gt 0 ]; then echo "Not quantum-ready: $FAILS failure(s)."; exit 1; fi
cat <<EOF
SSH client is post-quantum only ($KEX).
Record in the machine pack: hostname, OS, 'ssh -V', and the kexalgorithms line.
Next: open a new terminal and run scripts/git-pq/git-quantum-ready.sh.
Hosts that cannot do $KEX (OpenSSH < 9.9 servers) are now refused. That is intended.
EOF
