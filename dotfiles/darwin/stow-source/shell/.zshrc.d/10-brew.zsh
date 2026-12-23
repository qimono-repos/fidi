# Homebrew (macOS HOST only) — initialize shellenv + completions.
if [[ "$(uname -s)" == "Darwin" ]] && [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"

  # brew zsh completions are autoloaded from /opt/homebrew/share/zsh/site-functions,
  # which ~/.zshrc puts on fpath BEFORE compinit. Do NOT source _brew here: that
  # file ends with `_brew "$@"` → `_arguments` outside completion → errors on login.

  # uv (from brew) completion
  if command -v uv >/dev/null 2>&1; then
    _UV_COMPLETE=zsh_source uv 2>/dev/null | source /dev/stdin
  fi
fi