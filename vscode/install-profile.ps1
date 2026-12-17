# Create (or update) the VS Code profile "ZUMI": install the extensions in
# extensions.txt and copy settings.json and keybindings.json into it.
# Other profiles, and the Default profile, are not touched.
# The `code` CLI cannot create a profile without opening a folder in it, so
# the first run opens android\ in a new window with that profile.
param([string]$Profile = "ZUMI")
$ErrorActionPreference = "Stop"

if ((code --profile $Profile --list-extensions 2>&1) -match "not found") {
  code --profile $Profile (Join-Path $PSScriptRoot "..\android")
  Start-Sleep -Seconds 10
}

Get-Content (Join-Path $PSScriptRoot "extensions.txt") |
  Where-Object { $_ -notmatch '^\s*(#|$)' } |
  ForEach-Object { code --profile $Profile --install-extension $_.Trim() }

$userDir = Join-Path $env:APPDATA "Code\User"
$storage = Get-Content (Join-Path $userDir "globalStorage\storage.json") -Raw | ConvertFrom-Json
$location = ($storage.userDataProfiles | Where-Object { $_.name -eq $Profile }).location
$target = Join-Path $userDir "profiles\$location"
Copy-Item (Join-Path $PSScriptRoot "settings.json"), (Join-Path $PSScriptRoot "keybindings.json") $target -Force

Write-Host "Profile $Profile ready. Open with: code --profile $Profile <folder>"
