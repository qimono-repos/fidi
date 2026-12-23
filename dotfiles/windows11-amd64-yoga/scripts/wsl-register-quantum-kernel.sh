#!/usr/bin/env bash
# Register the WSL quantum venv as a Jupyter kernelspec. Safe to re-run.
set -euo pipefail

QS="${QIMONO_QUANTUM_HOME:-$HOME/quantum}"
PY="$QS/.venv/bin/python"

if [[ ! -x "$PY" ]]; then
  echo "error: quantum venv missing at $QS/.venv" >&2
  exit 1
fi

"$PY" -m ipykernel install --user --name=quantum --display-name="Python (quantum)"
echo "OK: Jupyter kernel Python (quantum) registered from $PY"
