# Create (or update) the VS Code profile "ZUMI" with only the extensions in
# extensions.txt. Other profiles, and the Default profile, are not touched.
# The `code` CLI cannot create a profile without opening a folder in it, so the
# first run opens android/ in a new window with that profile.
param([string]$Profile = "ZUMI")
$ErrorActionPreference = "Stop"
if ((code --profile $Profile --list-extensions 2>&1) -match "not found") {
  code --profile $Profile (Join-Path $PSScriptRoot "..\android")   # a folder is needed to create it
  Start-Sleep -Seconds 10
}
Get-Content (Join-Path $PSScriptRoot "extensions.txt") |
  Where-Object { $_ -notmatch '^\s*(#|$)' } |
  ForEach-Object { code --profile $Profile --install-extension $_.Trim() }
Write-Host "Profile $Profile ready. Open with: code --profile $Profile <folder>"
