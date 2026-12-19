# Nix (rank 5, escape hatch) for zsh.
# The multi-user installer hooks /etc/bashrc and /etc/zshrc; Arch's zsh reads
# /etc/zsh/*, so load the daemon profile here when nix is not on PATH yet.
if ! command -v nix >/dev/null 2>&1 &&
   [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

# Shell tools Guix does not package (oh-my-posh), pinned by wsl-arch/nix/flake.lock.
# Built by scripts/05-dev-profile.sh.
if [[ -d "$HOME/.local/state/qimono/shell-tools/bin" ]]; then
  path=("$HOME/.local/state/qimono/shell-tools/bin" $path)
  export PATH
fi
