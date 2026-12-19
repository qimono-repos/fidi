# ~/.zshrc for the Yoga WSL Arch userland.
# Stow target: windows11-amd64-yoga/wsl/stow-source/shell

[[ -o interactive ]] || return

typeset -U path PATH
path=("$HOME/.opencode/bin" "$HOME/.local/bin" "$HOME/.config/guix/current/bin" "$HOME/.guix-profile/bin" $path)
export PATH

HISTFILE="${HOME}/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt APPEND_HISTORY INC_APPEND_HISTORY SHARE_HISTORY
setopt HIST_IGNORE_DUPS HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE
setopt AUTO_CD

# Keep Linux tools ahead of the Windows PATH that WSL appends.
path=("$HOME/.guix-profile/bin" "$HOME/.config/guix/current/bin" "$HOME/.local/bin" $path)

if [[ -r "$HOME/.config/guix/current/etc/profile" ]]; then
  source "$HOME/.config/guix/current/etc/profile"
fi
if [[ -r "$HOME/.guix-profile/etc/profile" ]]; then
  source "$HOME/.guix-profile/etc/profile"
fi

if [[ -d "$HOME/.guix-profile/lib/locale" ]]; then
  export GUIX_LOCPATH="$HOME/.guix-profile/lib/locale"
fi
export LANG="${LANG:-en_US.UTF-8}"

if [[ -f /etc/ssl/certs/ca-certificates.crt ]]; then
  export SSL_CERT_FILE="${SSL_CERT_FILE:-/etc/ssl/certs/ca-certificates.crt}"
fi

if [[ -d "$HOME/.nix-profile" ]]; then
  path=("$HOME/.nix-profile/bin" $path)
fi

for snippet in "$HOME"/.zshrc.d/*.zsh(N); do
  source "$snippet"
done
