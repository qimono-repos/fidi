# ~/Documents/PowerShell/Microsoft.PowerShell_profile.ps1
# Qimono windows11-amd64-yoga pack — PowerShell analog of .zshrc.
# Source is managed in the repo at dotfiles/windows11-amd64-yoga/profile-source/.
# The live $PROFILE should be a symlink to this file (see scripts/link-profile.ps1).
# Loads numbered snippets from Profile.d/ in order (mirrors .zshrc.d/*).

$ProfileDir = $null
if ($PSCommandPath) {
    $profileItem = Get-Item -LiteralPath $PSCommandPath -Force -ErrorAction Ignore
    if ($profileItem -and $profileItem.LinkTarget) {
        $target = $profileItem.LinkTarget
        if (-not [System.IO.Path]::IsPathRooted($target)) {
            $target = Join-Path (Split-Path -Parent $PSCommandPath) $target
        }
        $ProfileDir = Split-Path -Parent $target
    } elseif ($PSCommandPath) {
        $ProfileDir = Split-Path -Parent $PSCommandPath
    }
}
if (-not $ProfileDir -and $PSScriptRoot) { $ProfileDir = $PSScriptRoot }
if (-not $ProfileDir) { $ProfileDir = Join-Path $HOME 'Documents\PowerShell' }

$snippetDir = Join-Path $ProfileDir 'Profile.d'
if (-not (Test-Path -LiteralPath $snippetDir)) {
    Write-Warning "Qimono profile: missing snippet directory: $snippetDir"
    return
}

foreach ($snippet in (Get-ChildItem -LiteralPath $snippetDir -Filter '*.ps1' | Sort-Object Name)) {
    . $snippet.FullName
}
