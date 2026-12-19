# Guix Python policy, adapted for the WSL quantum venv at ~/quantum.
export UV_PYTHON_PREFERENCE=only-system
export UV_PYTHON_DOWNLOADS=never
unset UV_PYTHON

if [[ -x "$HOME/.guix-profile/bin/python3" ]]; then
  export QIMONO_GUIX_PYTHON="${QIMONO_GUIX_PYTHON:-$HOME/.guix-profile/bin/python3}"
fi

_qimono_python_guard() {
  local cmd=$1
  shift
  if [[ -n "${GUIX_ENVIRONMENT:-}" && -x "$GUIX_ENVIRONMENT/bin/$cmd" ]]; then
    "$GUIX_ENVIRONMENT/bin/$cmd" "$@"
    return
  fi
  local resolved
  resolved="$(whence -p "$cmd" 2>/dev/null)"
  if [[ -n "$resolved" && ( "$resolved" == /gnu/store/* || "$resolved" == "$HOME"/.guix-profile/* || "$resolved" == "$HOME"/quantum/.venv/* || "$resolved" == "${VIRTUAL_ENV:-/nonexistent}"/* ) ]]; then
    command "$cmd" "$@"
    return
  fi
  print -u2 -- "qimono: '${cmd}' is not a Guix or quantum-venv interpreter (${resolved:-not found})."
  print -u2 -- "Use ~/.guix-profile/bin/python3, or: cd ~/quantum && uv run python"
  return 127
}
python()  { _qimono_python_guard python  "$@"; }
python3() { _qimono_python_guard python3 "$@"; }

export QIMONO_QUANTUM_HOME="${QIMONO_QUANTUM_HOME:-$HOME/quantum}"
alias qimono-quantum='cd "$QIMONO_QUANTUM_HOME"'
