#!/usr/bin/env bash
# Create (or update) the VS Code profile "ZUMI": install the extensions in
# extensions.txt and copy settings.json and keybindings.json into it.
# Other profiles, and the Default profile, are not touched.
# The `code` CLI cannot create a profile without opening a folder in it, so
# the first run opens android/ in a new window with that profile.
set -euo pipefail
profile="${1:-ZUMI}"
here="$(cd "$(dirname "$0")" && pwd)"

if code --profile "$profile" --list-extensions 2>&1 | grep -q "not found"; then
  code --profile "$profile" "$here/../android"
  sleep 10
fi

grep -v -e '^#' -e '^[[:space:]]*$' "$here/extensions.txt" | while read -r ext; do
  code --profile "$profile" --install-extension "$ext"
done

case "$(uname)" in
  Darwin) user_dir="$HOME/Library/Application Support/Code/User" ;;
  *)      user_dir="${XDG_CONFIG_HOME:-$HOME/.config}/Code/User" ;;
esac
location="$(python3 -I -c '
import json, sys
d = json.load(open(sys.argv[1]))
print(next(p["location"] for p in d["userDataProfiles"] if p["name"] == sys.argv[2]))
' "$user_dir/globalStorage/storage.json" "$profile")"
cp "$here/settings.json" "$here/keybindings.json" "$user_dir/profiles/$location/"

echo "Profile $profile ready. Open with: code --profile $profile <folder>"
