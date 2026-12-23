# .NET / Q# tools when a Linux SDK is present.
if [[ -d /usr/lib/dotnet ]]; then
  export DOTNET_ROOT="${DOTNET_ROOT:-/usr/lib/dotnet}"
  path=("$DOTNET_ROOT" $path)
elif [[ -d "$HOME/.local/share/dotnet" ]]; then
  export DOTNET_ROOT="${DOTNET_ROOT:-$HOME/.local/share/dotnet}"
  path=("$DOTNET_ROOT" $path)
fi
if [[ -d "$HOME/.dotnet/tools" ]]; then
  path=("$HOME/.dotnet/tools" $path)
fi
typeset -U path PATH
export PATH
