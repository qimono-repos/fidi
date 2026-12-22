# Oh My Posh + full Catppuccin Mocha theme (fleet-standard, NOT the old minimal
# prompt). The theme file is the exact copy used by the Yoga/darwin packs:
#   stow-source/shell/.config/oh-my-posh/catppuccin.omp.json
# Nerd Font glyphs (diamonds, branch/folder icons) require Caskaydia Cove Nerd
# Font on the *client* terminal — a headless VPS cannot install it into your
# local terminal. Keep shell startup healthy if OMP is absent.
if command -v oh-my-posh >/dev/null 2>&1; then
  if [[ -f "$HOME/.config/oh-my-posh/catppuccin.omp.json" ]]; then
    eval "$(oh-my-posh init zsh --config "$HOME/.config/oh-my-posh/catppuccin.omp.json")"
  elif [[ -f "$HOME/.cache/oh-my-posh/themes/catppuccin.omp.json" ]]; then
    eval "$(oh-my-posh init zsh --config "$HOME/.cache/oh-my-posh/themes/catppuccin.omp.json")"
  else
    eval "$(oh-my-posh init zsh)"
  fi
fi
