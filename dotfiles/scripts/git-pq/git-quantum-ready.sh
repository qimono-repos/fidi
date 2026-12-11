#!/usr/bin/env bash
# git-quantum-ready.sh: make Git on macOS or Linux post-quantum only, or fail.
#
# Qimono (TM) policy P3 (qimono-repos/fundamento): non post-quantum key
# agreement is forbidden. Zero fallback, always fail fast.
#
# Git itself does no key agreement; its transports do:
#   * SSH   -> the ssh Git runs: must be OpenSSH 10+, pinned to
#              KexAlgorithms mlkem768x25519-sha256 (nothing else).
#   * HTTPS -> libcurl + TLS library. Git cannot pin TLS groups, so a server
#              without ML-KEM would silently get classical X25519. HTTPS, HTTP
#              and git:// are therefore disabled; https://github.com/ is
#              rewritten to SSH.
#
# Steps: 1. Git >= MIN_GIT (else install: Homebrew on macOS, Guix on Linux,
#           then re-check). 2. ssh >= 10.0 (else install the same way).
#        3. Global Git config. 4. Live proof against github.com.
# Any failure: exit 1.
#
#   bash scripts/git-pq/git-quantum-ready.sh              # fix and verify
#   bash scripts/git-pq/git-quantum-ready.sh --check-only # verify only
#
# PowerShell twin for Windows: scripts/git-pq/git-quantum-ready.ps1

set -u

MIN_GIT="2.56.1"
MIN_SSH="10.0"
KEX="mlkem768x25519-sha256"
TEST_HOST="github.com"
CHECK_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check-only) CHECK_ONLY=1; shift ;;
    --test-host) TEST_HOST="$2"; shift 2 ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

FAILS=0
pass() { printf '  PASS  %s\n' "$*"; }
fail() { printf '  FAIL  %s\n' "$*"; FAILS=$((FAILS+1)); }
info() { printf '  info  %s\n' "$*"; }
stop_now() { printf '  FAIL  %s\n\nNot quantum-ready. Fail fast: stopping here.\n' "$*"; exit 1; }

# ver_ge A B: true when dotted version A >= B (portable, no sort -V needed)
ver_ge() {
  awk -v a="$1" -v b="$2" 'BEGIN {
    n = split(a, x, "."); m = split(b, y, "."); k = (n > m ? n : m)
    for (i = 1; i <= k; i++) { xi = x[i] + 0; yi = y[i] + 0
      if (xi > yi) exit 0; if (xi < yi) exit 1 }
    exit 0 }'
}

git_version() { command -v git >/dev/null 2>&1 && git --version 2>/dev/null | sed -n 's/[^0-9]*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p'; }
ssh_version() { "$1" -V 2>&1 | sed -n 's/.*OpenSSH[^0-9]*\([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | head -n1; }

install_pkgs() { # $@ = package names (git, openssh)
  case "$(uname -s)" in
    Darwin)
      command -v brew >/dev/null 2>&1 || stop_now "Homebrew is missing; install it, then rerun."
      for p in "$@"; do brew install "$p" || brew upgrade "$p" || true; done
      ;;
    Linux)
      # Fleet rule: on Linux the trusted way to get current tools is Guix
      # (distro packages may lag the minimum version).
      command -v guix >/dev/null 2>&1 || stop_now "guix is missing; on Linux the fleet installs current git and openssh with Guix."
      # A stale Guix only offers stale packages: pull when the channel's git
      # is older than the minimum, then use the freshly pulled guix.
      gv=$(guix show git 2>/dev/null | sed -n 's/^version: //p' | head -n1)
      if [ -z "$gv" ] || ! ver_ge "$gv" "$MIN_GIT"; then
        info "Guix offers git ${gv:-?}; running guix pull (this can take a while)..."
        guix pull || stop_now "guix pull failed"
        [ -x "$HOME/.config/guix/current/bin/guix" ] && PATH="$HOME/.config/guix/current/bin:$PATH"
        hash -r
        gv=$(guix show git 2>/dev/null | sed -n 's/^version: //p' | head -n1)
        { [ -n "$gv" ] && ver_ge "$gv" "$MIN_GIT"; } || stop_now "even after guix pull, Guix offers git ${gv:-?} (< $MIN_GIT). Wait for Guix to package it; do not fall back."
      fi
      guix install "$@" || stop_now "guix install $* failed"
      # shellcheck disable=SC1091
      [ -f "$HOME/.guix-profile/etc/profile" ] && . "$HOME/.guix-profile/etc/profile"
      PATH="$HOME/.guix-profile/bin:$PATH"
      ;;
    *) stop_now "unsupported system $(uname -s)" ;;
  esac
  hash -r
}

echo "=== Git quantum-ready check (fail fast, zero fallback) ==="
[ "$CHECK_ONLY" -eq 1 ] && echo "Mode: check only (no installs, no config changes)"

# ------------------------------------------------------------ 1. Git version
printf '\n== 1. Git version (minimum %s)\n' "$MIN_GIT"
GV=$(git_version)
if [ -z "$GV" ] || ! ver_ge "$GV" "$MIN_GIT"; then
  [ "$CHECK_ONLY" -eq 1 ] && stop_now "Git ${GV:-missing}; $MIN_GIT or newer is required."
  info "Git ${GV:-missing}; installing a current Git..."
  install_pkgs git
  GV=$(git_version)
  { [ -n "$GV" ] && ver_ge "$GV" "$MIN_GIT"; } || stop_now "after installing, Git is still ${GV:-missing}."
fi
pass "Git $GV ($(command -v git))"

# ------------------------------------------------------------ 2. SSH client
printf '\n== 2. SSH client used by Git (OpenSSH %s or newer)\n' "$MIN_SSH"
SSH=$(command -v ssh || true)
SV=""
[ -n "$SSH" ] && SV=$(ssh_version "$SSH")
if [ -z "$SV" ] || ! ver_ge "$SV" "$MIN_SSH"; then
  [ "$CHECK_ONLY" -eq 1 ] && stop_now "ssh ${SV:-missing} at ${SSH:-nowhere}; OpenSSH $MIN_SSH or newer is required."
  info "ssh ${SV:-missing}; installing a current OpenSSH..."
  install_pkgs openssh
  SSH=$(command -v ssh || true)
  SV=$([ -n "$SSH" ] && ssh_version "$SSH")
  { [ -n "$SV" ] && ver_ge "$SV" "$MIN_SSH"; } || stop_now "after installing, ssh is still ${SV:-missing}."
fi
pass "ssh $SV ($SSH)"
if [ -n "${GIT_SSH_COMMAND:-}" ] || [ -n "${GIT_SSH:-}" ]; then
  fail "GIT_SSH_COMMAND or GIT_SSH is set and overrides core.sshCommand. Remove it."
fi

# ------------------------------------------------------------ 3. Git configuration
printf '\n== 3. Global Git configuration\n'
check_set() { # key value
  cur=$(git config --global --get "$1" 2>/dev/null || true)
  if [ "$cur" = "$2" ]; then pass "$1 = $cur"; return; fi
  if [ "$CHECK_ONLY" -eq 1 ]; then fail "$1 is '$cur', expected '$2'"; return; fi
  git config --global "$1" "$2"
  cur=$(git config --global --get "$1" 2>/dev/null || true)
  if [ "$cur" = "$2" ]; then pass "$1 set to $cur"; else fail "could not set $1"; fi
}
check_set core.sshCommand "'$SSH' -o KexAlgorithms=$KEX"
check_set protocol.https.allow never
check_set protocol.http.allow never
check_set protocol.git.allow never
check_set protocol.ssh.allow always
check_set url.git@github.com:.insteadOf https://github.com/

# ------------------------------------------------------------ 4. Live proof
printf '\n== 4. Live SSH key agreement with %s\n' "$TEST_HOST"
PROBE=$("$SSH" -v -o BatchMode=yes -o ConnectTimeout=15 -o KexAlgorithms="$KEX" -T "git@$TEST_HOST" 2>&1)
if printf '%s\n' "$PROBE" | grep -q "kex: algorithm: $KEX"; then
  pass "$TEST_HOST negotiated $KEX"
elif printf '%s\n' "$PROBE" | grep -qi 'no matching key exchange method'; then
  fail "$TEST_HOST does not offer $KEX. Refusing it (no classical fallback)."
else
  fail "could not confirm the key agreement with $TEST_HOST. ssh said:"
  printf '%s\n' "$PROBE" | tail -n 5 | sed 's/^/        /'
fi

echo
if [ "$FAILS" -gt 0 ]; then
  echo "Not quantum-ready: $FAILS failure(s)."
  exit 1
fi
echo "Git is post-quantum only: SSH with $KEX, no HTTPS/HTTP/git:// transports."
exit 0
