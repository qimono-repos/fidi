#!/usr/bin/env bash
# Reusable Ubuntu release upgrade for Qimono VPS hosts (quantum-ready fleet).
# Encodes the two-reboot model learned on vps-ubuntu (26.04 LTS -> 26.10).
#
# Usage:
#   sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --preflight
#   sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --run [--interim]
#   sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --verify
#
# Modes:
#   --preflight  Read-only report: OS, reboot gate, swap, disk, backups, SSH, target.
#   --run        Safe preflight + backups + swap + SSH anti-lockout, then launch
#                the release upgrade NON-INTERACTIVELY, detached in tmux + logged.
#                Refuses while a reboot is pending (do reboot #1 first).
#   --interim    With --run/--preflight: allow interim releases (Prompt=normal).
#                Required to be offered an interim release (e.g. 26.10) from an LTS.
#   --verify     Post-upgrade verification (OS, kernel, swap, services, DNS, reboot gate).
#
# Two reboots are expected:
#   1) Before the upgrade, to clear /var/run/reboot-required (libc6/dbus, etc.).
#   2) After the upgrade, to boot the new kernel and finish libc6/dbus.
set -Eeuo pipefail

# Quantum-ready floor: an Ubuntu whose VERSION_ID is >= this is considered
# quantum-ready. Re-running --run at/after the floor is an idempotent NO-OP.
QUANTUM_FLOOR="26.10"

usage() {
  cat <<'EOF'
Reusable Ubuntu release upgrade for Qimono VPS hosts (quantum-ready fleet).
Encodes the two-reboot model learned on vps-ubuntu (26.04 LTS -> 26.10).

POLICY (always stay current, LTS-first):
  1. Prefer the newest LTS that is quantum-ready.
  2. Use a short-life (interim) release ONLY as a last resort, when quantum
     readiness is needed and no quantum-ready LTS exists yet (the 26.10 case).
  3. Then keep moving forward: plan the hop to the next LTS when it lands.

Usage:
  sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --preflight
  sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --policy
  sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --run [--interim] [--force]
  sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --verify

Modes:
  --preflight  Read-only report: OS, quantum-ready floor, reboot gate, swap, disk,
               backups, SSH, upgrade target.
  --policy     Print the LTS-first upgrade policy and a recommendation for this host.
  --run        Idempotent. If the host is already on the quantum-ready floor
               (>= 26.10) it prints "System already updated to Ubuntu 26.10 or
               later" and exits 0. Otherwise: backups + swap + SSH anti-lockout,
               then launches the release upgrade NON-INTERACTIVELY, detached in
               tmux + logged. Refuses while a reboot is pending (reboot #1 first).
  --interim    Allow interim releases (Prompt=normal). Needed to be offered an
               interim release (e.g. 26.10) from an LTS.
  --force      Ignore the quantum-ready floor short-circuit and upgrade to the
               next offered release (for deliberately moving past the floor).
  --verify     Post-upgrade verification (OS, quantum floor, kernel, swap,
               services, DNS, reboot gate).

Two reboots are expected:
  1) Before the upgrade, to clear /var/run/reboot-required (libc6/dbus, etc.).
  2) After the upgrade, to boot the new kernel and finish libc6/dbus.
EOF
}

MODE="--preflight"
ALLOW_INTERIM=0
FORCE=0
for arg in "$@"; do
  case "$arg" in
    --preflight|--run|--verify|--policy) MODE="$arg" ;;
    --interim) ALLOW_INTERIM=1 ;;
    --force)   FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $arg (try --help)" >&2; exit 2 ;;
  esac
done

REBOOT_REQ=/var/run/reboot-required
BACKUP_ROOT=/root
TMUX_SESSION=du26
SSHD_DROPIN=/etc/ssh/sshd_config.d/00-qimono-rootlogin.conf
NOLOG=''

say()  { printf '\033[1m%s\033[0m\n' "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  WARN: %s\n' "$*" >&2; }

need_root() { [[ "${EUID}" -eq 0 ]] || { echo "Run as root: sudo bash $0 $MODE" >&2; exit 1; }; }

current_version() { . /etc/os-release; printf '%s\n' "${VERSION_ID:-0}"; }

# ver_ge A B -> true when A >= B (version-aware, e.g. 26.10 >= 26.4)
ver_ge() { printf '%s\n%s\n' "$2" "$1" | sort -V -C >/dev/null 2>&1; }

quantum_ready() { ver_ge "$(current_version)" "$QUANTUM_FLOOR"; }

# Ubuntu LTS ships in April (xx.04); interim releases in October (xx.10).
rel_type() { case "$1" in *.04) echo LTS ;; *.10) echo interim ;; *) echo unknown ;; esac; }
is_lts() { [[ "$(rel_type "$(current_version)")" == LTS ]]; }

detect_target() {
  local out
  out="$(do-release-upgrade -c 2>&1 || true)"
  printf '%s\n' "$out" | sed -n "s/.*New release '\([^']*\)' available.*/\1/p" | head -1
}

ensure_interim_prompt() {
  local f=/etc/update-manager/release-upgrades
  [[ -f "$f" ]] || return 0
  if grep -qE '^Prompt=lts' "$f"; then
    if [[ "$ALLOW_INTERIM" -eq 1 ]]; then
      sed -i 's/^Prompt=.*/Prompt=normal/' "$f"
      info "Set Prompt=normal (interim releases offered) in $f"
    else
      warn "Prompt=lts in $f — interim releases (e.g. 26.10) will NOT be offered. Use --interim."
    fi
  fi
}

preflight() {
  say "== System =="
  info "os:      $(. /etc/os-release; echo "$PRETTY_NAME ($VERSION_CODENAME)")"
  info "kernel:  $(uname -r)"
  info "date:    $(date -u +%Y-%m-%dT%H:%M:%SZ)"

  say "== Quantum-ready floor ($QUANTUM_FLOOR) =="
  if quantum_ready; then
    info "satisfied: current $(current_version) >= $QUANTUM_FLOOR (quantum-ready)"
  else
    info "NOT satisfied: current $(current_version) < $QUANTUM_FLOOR — upgrade required"
  fi

  say "== Reboot gate =="
  if [[ -f "$REBOOT_REQ" ]]; then
    info "REBOOT REQUIRED before upgrading. Pkgs:"
    sed 's/^/    /' "$REBOOT_REQ.pkgs" 2>/dev/null || true
    info "Reboot once, then re-run --run."
  else
    info "clear (no pending reboot) — good to upgrade."
  fi

  say "== Swap (OOM safety) =="
  if swapon --show=NAME,SIZE --noheadings 2>/dev/null | grep -q .; then
    swapon --show
  else
    warn "no swap active. --run will create /swapfile (4G) and persist it in /etc/fstab."
  fi

  say "== Disk =="
  df -h / | tail -1

  say "== Config backups =="
  local latest; latest="$(ls -d "$BACKUP_ROOT"/upgrade-backup-* 2>/dev/null | sort | tail -1 || true)"
  [[ -n "$latest" ]] && info "latest: $latest" || info "none yet (--run creates one)"

  say "== SSH anti-lockout =="
  if [[ -f "$SSHD_DROPIN" ]]; then
    info "$SSHD_DROPIN present"
    sshd -t 2>/dev/null && info "sshd -t: ok"
    sshd -T 2>/dev/null | grep -iE '^permitrootlogin|^passwordauthentication' | sed 's/^/    /' || true
  else
    warn "missing $SSHD_DROPIN. If you log in as root with a password, --run adds it."
  fi

  say "== Upgrade target =="
  ensure_interim_prompt
  local target; target="$(detect_target)"
  [[ -n "$target" ]] && info "offered: $target (do-release-upgrade) [$(rel_type "$target")]" || info "no new release currently offered"
  policy_hint "$(current_version)" "$target"

  say "== Provider console =="
  info "Keep VNC / serial / web console open. This operation can interrupt SSH."
}

make_backup() {
  local ts bk
  ts="$(date +%Y%m%dT%H%M%SZ)"; bk="$BACKUP_ROOT/upgrade-backup-$ts"
  install -d -m 0700 "$bk"
  for f in /etc/resolv.conf /etc/ssh/sshd_config /etc/apt/sources.list /etc/fstab \
           /etc/update-manager/release-upgrades; do
    [[ -e "$f" ]] && cp -a "$f" "$bk/$(basename "$f")" 2>/dev/null || true
  done
  [[ -d /etc/apt/sources.list.d ]] && cp -a /etc/apt/sources.list.d "$bk/" 2>/dev/null || true
  for u in /etc/systemd/system/porketo-api.service /etc/systemd/system/qimono-code-server.service \
           /etc/qimono-code-server/config.yaml /etc/porketo-api/porketo.env; do
    [[ -e "$u" ]] && cp -a "$u" "$bk/" 2>/dev/null || true
  done
  echo "$bk"
}

ensure_swap() {
  if swapon --show=NAME --noheadings 2>/dev/null | grep -q .; then
    info "swap already active"; return 0
  fi
  if [[ ! -f /swapfile ]]; then
    info "creating 4G /swapfile"
    fallocate -l 4G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=4096 status=none
    chmod 600 /swapfile
    mkswap /swapfile >/dev/null
  fi
  swapon /swapfile 2>/dev/null || true
  grep -q '^/swapfile ' /etc/fstab || printf '/swapfile none swap sw 0 0\n' >> /etc/fstab
  info "swap enabled and persisted in /etc/fstab"
}

ensure_sshd_dropin() {
  install -d -m 0755 /etc/ssh/sshd_config.d
  if [[ ! -f "$SSHD_DROPIN" ]]; then
    printf 'PermitRootLogin yes\nPasswordAuthentication yes\n' > "$SSHD_DROPIN"
    chmod 644 "$SSHD_DROPIN"
    info "added $SSHD_DROPIN"
  fi
  sshd -t || { echo "sshd config invalid; aborting" >&2; exit 1; }
}

run_upgrade() {
  if [[ "$FORCE" -eq 0 ]] && quantum_ready; then
    echo "System already updated to Ubuntu ${QUANTUM_FLOOR} or later (current: $(current_version))."
    echo "Quantum-ready floor satisfied — nothing to do."
    echo "(Use --force to upgrade to the next offered release.)"
    exit 0
  fi
  if [[ -f "$REBOOT_REQ" ]]; then
    echo "A reboot is pending (see $REBOOT_REQ.pkgs). This is reboot #1 of two." >&2
    echo "Reboot the host, then re-run --run. The upgrade refuses until this is cleared." >&2
    exit 3
  fi
  local target; target="$(detect_target)"
  [[ -n "$target" ]] || { echo "No new release offered. (Interim release? try --interim.)" >&2; exit 4; }

  say "== Preparing (backup, swap, ssh) =="
  local bk; bk="$(make_backup)"; info "backup: $bk"
  ensure_swap
  ensure_sshd_dropin

  say "== apt update =="
  apt-get update -y >/dev/null 2>&1 || warn "apt-get update reported issues (continuing)"

  local log="/root/du-${target}.log"
  ln -sf "$log" /root/du-upgrade.log 2>/dev/null || true
  if command -v tmux >/dev/null 2>&1; then
    tmux has-session -t "$TMUX_SESSION" 2>/dev/null && { echo "tmux session '$TMUX_SESSION' already exists; attach or remove it." >&2; exit 5; }
    rm -f "$log"
    tmux new-session -d -s "$TMUX_SESSION" \
      "export DEBIAN_FRONTEND=noninteractive; do-release-upgrade -f DistUpgradeViewNonInteractive > '$log' 2>&1; echo EXIT_CODE=\$? >> '$log'; echo DONE >> '$log'"
    say "== Upgrade launched (target $target) =="
    info "tmux attach -t $TMUX_SESSION   (detach: Ctrl-b then d)"
    info "tail -f $log      |  detail: /var/log/dist-upgrade/main.log"
  else
    rm -f "$log"
    setsid bash -c "export DEBIAN_FRONTEND=noninteractive; do-release-upgrade -f DistUpgradeViewNonInteractive > '$log' 2>&1; echo EXIT_CODE=\$? >> '$log'; echo DONE >> '$log'" </dev/null >/dev/null 2>&1 &
    say "== Upgrade launched detached (target $target, no tmux) =="
    info "tail -f $log"
  fi
  say "When EXIT_CODE=0, reboot once more (new kernel), then run --verify."
}

verify() {
  say "== OS =="
  grep -E 'PRETTY_NAME|VERSION_ID|VERSION_CODENAME' /etc/os-release | sed 's/^/  /'
  info "kernel: $(uname -r)"
  info "python: $(python3 --version 2>&1)"
  if quantum_ready; then
    info "quantum-ready: YES (>= $QUANTUM_FLOOR)"
  else
    info "quantum-ready: NO (< $QUANTUM_FLOOR)"
  fi

  say "== Reboot gate =="
  [[ -f "$REBOOT_REQ" ]] && info "reboot STILL required: $(tr '\n' ' ' < "$REBOOT_REQ.pkgs" 2>/dev/null)" || info "no reboot needed"

  say "== Swap =="
  swapon --show || warn "no swap"

  say "== Services =="
  local units; units="$(systemctl list-unit-files 2>/dev/null || true)"
  if grep -qE '^porketo-api\.service' <<<"$units"; then
    info "porketo-api: $(systemctl is-active porketo-api 2>/dev/null)"
    info "/ready: $(curl -s --max-time 5 http://127.0.0.1:8080/ready || echo '(no response)')"
  else
    info "porketo-api: not installed"
  fi
  if grep -qE '^qimono-code-server\.service' <<<"$units"; then
    info "code-server: $(systemctl is-active qimono-code-server 2>/dev/null)"
  fi

  say "== DNS =="
  getent hosts archive.ubuntu.com >/dev/null 2>&1 && info "archive.ubuntu.com: OK" || warn "archive.ubuntu.com: FAIL"
  if getent hosts ac-ohylfp5-shard-00-00.8l0r8av.mongodb.net >/dev/null 2>&1; then
    info "Atlas SRV host: OK"
  else
    info "Atlas SRV host: not resolvable from here (ok if this host has no Atlas dependency)"
  fi
}

policy_hint() {
  local cur="$1" offered="${2:-}" ctype otype
  ctype="$(rel_type "$cur")"; otype=""
  [[ -n "$offered" ]] && otype="$(rel_type "$offered")"
  if quantum_ready; then
    if [[ "$ctype" == interim ]]; then
      info "recommendation: interim ($cur) is a short-life stepping stone — plan the hop to the next LTS (xx.04) when it lands."
    else
      info "recommendation: on a quantum-ready LTS ($cur) — stay current; prefer future LTS hops."
    fi
  elif [[ "${otype:-}" == LTS ]]; then
    info "recommendation: upgrade to the offered LTS ($offered) — preferred path."
  else
    info "recommendation: no quantum-ready LTS offered — an interim release is the justified last resort (use --interim)."
  fi
}

policy() {
  say "== Upgrade policy (quantum-ready fleet) =="
  info "1) Always stay current; prefer the newest LTS that is quantum-ready."
  info "2) Use a short-life interim release ONLY as a last resort (quantum need + no ready LTS)."
  info "3) Keep moving forward; plan the hop to the next LTS when it lands."
  echo
  say "== This host =="
  info "current: $(current_version) [$(rel_type "$(current_version)")]"
  if quantum_ready; then info "quantum-ready floor ($QUANTUM_FLOOR): YES"; else info "quantum-ready floor ($QUANTUM_FLOOR): NO"; fi
  local t; t="$(detect_target)"
  [[ -n "$t" ]] && info "offered: $t [$(rel_type "$t")]" || info "offered: none"
  policy_hint "$(current_version)" "$t"
}

case "$MODE" in
  --preflight) preflight ;;
  --policy)    policy ;;
  --run)       need_root; preflight >/dev/null; run_upgrade ;;
  --verify)    verify ;;
esac
