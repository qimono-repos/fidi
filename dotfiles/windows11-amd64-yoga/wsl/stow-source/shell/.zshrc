# ~/.zshrc for the Yoga WSL Arch userland.
# Stow target: windows11-amd64-yoga/wsl/stow-source/shell

[[ -o interactive ]] || return

typeset -U path PATH
path=("$HOME/.opencode/bin" "$HOME/.local/bin" "$HOME/.config/guix/current/bin" "$HOME/.guix-profile/bin" $path)
export PATH

# Keep Linux tools ahead of the Windows PATH that WSL appends.
path=("$HOME/.guix-profile/bin" "$HOME/.config/guix/current/bin" "$HOME/.local/bin" $path)

if [[ -d "$HOME/.nix-profile" ]]; then
  path=("$HOME/.nix-profile/bin" $path)
fi

for snippet in "$HOME"/.zshrc.d/*.zsh(N); do
  source "$snippet"
done
