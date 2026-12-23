# qdev: enter the pinned Flutter / Android / babashka devShell.
# The pack path is resolved from this file's stow link, so it follows the repo.
QIMONO_WSL_PACK="${QIMONO_WSL_PACK:-${${(%):-%x}:A:h:h:h:h}}"
export QIMONO_WSL_PACK

qdev() {
  nix develop "$QIMONO_WSL_PACK/nix" \
    --profile "$HOME/.local/state/qimono/devshell" "$@"
}
