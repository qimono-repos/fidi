# Put the opencode CLI on PATH for zsh.
if [[ -d "${HOME}/.opencode/bin" ]]; then
  path=("${HOME}/.opencode/bin" $path)
  export PATH
fi
