# ssh-agent on macOS: the per-user launchd socket is already exported as
# SSH_AUTH_SOCK (e.g. /var/run/com.apple.launchd.*/Listeners). tmux/SSH sessions
# can inherit a STALE path after a reboot.
#
# Repair ONLY when the current path is missing or not a socket. "The agent has
# no identities" (ssh-add -l exit 1) is NORMAL — it means the agent is reachable
# with no keys loaded, not that the socket is broken. The old code treated that
# as failure and globbed /tmp (wrong: macOS uses /var/run or $TMPDIR), causing
# "no matches found". `(N)` = null glob so a non-match never errors.
if [[ "$(uname -s)" == "Darwin" ]]; then
  if [[ -z "${SSH_AUTH_SOCK:-}" || ! -S "$SSH_AUTH_SOCK" ]]; then
    for _sock in /var/run/com.apple.launchd.*/Listeners(N) \
                 "${TMPDIR:-/tmp}"/com.apple.launchd.*/Listeners(N) \
                 /private/tmp/com.apple.launchd.*/Listeners(N); do
      if [[ -S "$_sock" ]]; then
        export SSH_AUTH_SOCK="$_sock"
        break
      fi
    done
    unset _sock
  fi
fi
