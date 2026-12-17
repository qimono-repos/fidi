#!/usr/bin/env bash
# Create (or update) the VS Code profile "ZUMI" with only the extensions in
# extensions.txt. Other profiles, and the Default profile, are not touched.
# The `code` CLI cannot create a profile without opening a folder in it, so the
# first run opens android/ in a new window with that profile.
set -euo pipefail
profile="${1:-ZUMI}"
here="$(cd "$(dirname "$0")" && pwd)"
if code --profile "$profile" --list-extensions 2>&1 | grep -q "not found"; then
  code --profile "$profile" "$here/../android"   # a folder is needed to create it
  sleep 10
fi
grep -v -e '^#' -e '^[[:space:]]*$' "$here/extensions.txt" | while read -r ext; do
  code --profile "$profile" --install-extension "$ext"
done
echo "Profile $profile ready. Open with: code --profile $profile <folder>"
