# Oh My Posh prompt with the fleet Catppuccin theme.
if command -v oh-my-posh >/dev/null 2>&1; then
  if [[ -f "$HOME/.config/oh-my-posh/catppuccin.omp.json" ]]; then
    eval "$(oh-my-posh init zsh --config "$HOME/.config/oh-my-posh/catppuccin.omp.json")"
  else
    eval "$(oh-my-posh init zsh)"
  fi
fi
