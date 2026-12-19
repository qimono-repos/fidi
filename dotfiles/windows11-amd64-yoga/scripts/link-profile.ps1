# Filename: link-profile.ps1
# Description: Link the live PowerShell profile to this pack's profile-source.
#   Default is DRY-RUN. Use -Apply to make changes.
#
# Why a symlink: EPIC-01 wants the repo to be the single source of truth.
# Requires Developer Mode (or an elevated shell) to create symlinks.
#
# Safety:
#   * backs up any existing live profile / Profile.d before replacing it;
#   * never deletes a symlink target;
#   * verifies the links after applying;
#   * prints a restore path.

[CmdletBinding()]
param(
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

$packRoot   = Split-Path -Parent $PSScriptRoot
$sourceMain = Join-Path $packRoot 'profile-source\Microsoft.PowerShell_profile.ps1'
$sourceDn   = Join-Path $packRoot 'profile-source\Profile.d'
$liveMain   = $PROFILE
$liveDn     = Join-Path (Split-Path -Parent $PROFILE) 'Profile.d'

if (-not (Test-Path -LiteralPath $sourceMain)) { throw "Missing source profile: $sourceMain" }
if (-not (Test-Path -LiteralPath $sourceDn))   { throw "Missing source Profile.d: $sourceDn" }

Write-Host "==> source profile : $sourceMain"
Write-Host "==> live profile   : $liveMain"
Write-Host "==> mode           : $(if ($Apply) { 'APPLY' } else { 'DRY-RUN (use -Apply)' })"

# --- symlink capability check (uses temp, removes it) ---
$probeDir = Join-Path $env:TEMP ("qimono-link-probe-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $probeDir | Out-Null
$probeTarget = Join-Path $probeDir 'target.txt'
$probeLink   = Join-Path $probeDir 'link.txt'
Set-Content -LiteralPath $probeTarget -Value 'probe'
try {
    New-Item -ItemType SymbolicLink -Path $probeLink -Target $probeTarget -ErrorAction Stop | Out-Null
    Write-Host '[OK]   symlink creation is available.'
} catch {
    throw "Symlink creation failed. Enable Developer Mode or run elevated. Details: $($_.Exception.Message)"
} finally {
    Remove-Item -LiteralPath $probeDir -Recurse -Force -ErrorAction SilentlyContinue
}

function Get-LinkTargetSafe($path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    $item = Get-Item -LiteralPath $path -Force -ErrorAction Ignore
    if ($item -and $item.LinkTarget) { return $item.LinkTarget }
    return $null
}

$currentMainTarget = Get-LinkTargetSafe $liveMain
$currentDnTarget   = Get-LinkTargetSafe $liveDn

Write-Host "`n--- planned actions ---"
if ($currentMainTarget -eq $sourceMain) {
    Write-Host "[SKIP] profile already links to source."
} else {
    Write-Host "[LINK] $liveMain -> $sourceMain"
}
if ($currentDnTarget -eq $sourceDn) {
    Write-Host "[SKIP] Profile.d already links to source."
} else {
    Write-Host "[KEEP] $liveDn (unused once the profile links to source; not modified)"
}

if (-not $Apply) {
    Write-Host "`nDry-run complete. Re-run with -Apply to make changes."
    return
}

# --- backup once ---
$backupRoot = Join-Path $HOME ('.qimono-backups\profile-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
$backedUp = @()
if (Test-Path -LiteralPath $liveMain) {
    Copy-Item -LiteralPath $liveMain -Destination (Join-Path $backupRoot 'Microsoft.PowerShell_profile.ps1') -Force
    $backedUp += 'profile file'
}
if ((Test-Path -LiteralPath $liveDn) -and -not $currentDnTarget) {
    Copy-Item -LiteralPath $liveDn -Destination (Join-Path $backupRoot 'Profile.d') -Recurse -Force
    $backedUp += 'Profile.d/'
}
Write-Host "`n[OK]   backup: $backupRoot ($($backedUp -join ', '))"

# --- replace the live profile with a symlink ---
if ($currentMainTarget -ne $sourceMain) {
    if (Test-Path -LiteralPath $liveMain) {
        Remove-Item -LiteralPath $liveMain -Force
    }
    $parent = Split-Path -Parent $liveMain
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    New-Item -ItemType SymbolicLink -Path $liveMain -Target $sourceMain | Out-Null
    Write-Host "[OK]   linked profile -> $sourceMain"
}

# --- verify ---
$verifyMain = Get-LinkTargetSafe $liveMain
if ($verifyMain -ne $sourceMain) { throw "Verification failed: $liveMain -> $verifyMain" }
Write-Host '[OK]   verified profile symlink.'

Write-Host "`nRestore (if needed):"
Write-Host "  Copy-Item '$backupRoot\Microsoft.PowerShell_profile.ps1' '$liveMain' -Force"
Write-Host "`nOpen a NEW PowerShell session to activate the profile."
