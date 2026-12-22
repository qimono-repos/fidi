# Filename: link-oh-my-posh.ps1
# Description: Link ~/.config/oh-my-posh/catppuccin.omp.json to this pack's
#   theme. Default is DRY-RUN. Use -Apply to make changes.
#
# The live profile (40-oh-my-posh.ps1) looks for this path. Backs up any
# existing regular file before replacing it; never deletes a symlink target.

[CmdletBinding()]
param(
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

$packRoot  = Split-Path -Parent $PSScriptRoot
$source    = Join-Path $packRoot 'profile-source\oh-my-posh\catppuccin.omp.json'
$targetDir = Join-Path $HOME '.config\oh-my-posh'
$target    = Join-Path $targetDir 'catppuccin.omp.json'

if (-not (Test-Path -LiteralPath $source)) { throw "Missing theme source: $source" }

Write-Host "source : $source"
Write-Host "target : $target"
Write-Host "mode   : $(if ($Apply) { 'APPLY' } else { 'DRY-RUN (use -Apply)' })"

$item = Get-Item -LiteralPath $target -Force -ErrorAction Ignore
$currentTarget = if ($item) { $item.LinkTarget } else { $null }

if ($currentTarget -eq $source) {
    Write-Host '[SKIP] theme already linked.'
    return
}

if (-not $Apply) {
    Write-Host "[PLAN] link $target -> $source"
    return
}

$backupRoot = Join-Path $HOME ('.qimono-backups\oh-my-posh-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
if ($item -and -not $currentTarget) {
    New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
    Copy-Item -LiteralPath $target -Destination (Join-Path $backupRoot 'catppuccin.omp.json') -Force
    Write-Host "[OK]   backup: $backupRoot"
}

if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}
if ($item) { Remove-Item -LiteralPath $target -Force }
New-Item -ItemType SymbolicLink -Path $target -Target $source | Out-Null

$verify = (Get-Item -LiteralPath $target -Force).LinkTarget
if ($verify -ne $source) { throw "Verification failed: $target -> $verify" }
Write-Host "[OK]   linked theme -> $source" -ForegroundColor Green
Write-Host 'Open a NEW PowerShell to render the prompt.'
