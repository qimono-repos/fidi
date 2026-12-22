# ~/.zshrc for the wsl-arch box (Snapdragon Yoga, Arch Linux ARM under WSL2).
# Stow package: windows-len-yog-ARM64/wsl-arch/stow-source/shell
# Layout mirrors the Linux packs: this file only orders PATH and sources
# ~/.zshrc.d/*.zsh in name order.

[[ -o interactive ]] || return

typeset -U path PATH
path=("$HOME/.local/bin" $path)
export PATH

for snippet in "$HOME"/.zshrc.d/*.zsh(N); do
  source "$snippet"
done
