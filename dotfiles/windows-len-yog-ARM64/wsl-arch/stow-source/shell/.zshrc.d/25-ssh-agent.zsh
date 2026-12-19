# Pin ssh-agent to the systemd user socket when it exists.
if [[ -S "${XDG_RUNTIME_DIR:-/run/user/$UID}/openssh_agent" ]]; then
  export SSH_AUTH_SOCK="${XDG_RUNTIME_DIR:-/run/user/$UID}/openssh_agent"
fi
