# Show fastfetch once at interactive launch.
[[ -o interactive ]] || return
command -v fastfetch >/dev/null 2>&1 || return

_fastfetch_once() {
  command fastfetch
  precmd_functions=( "${(@)precmd_functions:#_fastfetch_once}" )
}
precmd_functions+=(_fastfetch_once)
