# install-claude-code.ps1: install Claude Code on a Qimono (TM) Windows machine.
#
# Twin of install-claude-code.sh. Run as your normal user (no Administrator).
#
#   pwsh scripts/claude-code/install-claude-code.ps1            # install or report
#   pwsh scripts/claude-code/install-claude-code.ps1 -Upgrade   # upgrade if installed
#
# WinGet package Anthropic.ClaudeCode (no auto-update: rerun with -Upgrade).
# Without WinGet: Anthropic's native installer, stable channel.
# Fail fast: the Authenticode signature must be valid and signed by Anthropic.
# Login stays manual: run `claude` once and follow the browser prompt.
# Optional: Git for Windows gives Claude Code a Bash tool; without it Claude
# Code uses PowerShell.

param([switch]$Upgrade)
$ErrorActionPreference = 'Stop'

function Die($msg) { Write-Error "install-claude-code: $msg"; exit 1 }

function Report {
    Write-Host ''
    claude --version
    try { claude doctor } catch { }
    Write-Host ''
    Write-Host "Next: run 'claude' in a project folder and log in through the browser."
}

$installed = [bool](Get-Command claude -ErrorAction SilentlyContinue)
if ($installed -and -not $Upgrade) {
    Write-Host 'Claude Code is already installed. Use -Upgrade to update it.'
    Report
    exit 0
}

if (Get-Command winget -ErrorAction SilentlyContinue) {
    if ($installed) {
        winget upgrade --id Anthropic.ClaudeCode -e --accept-source-agreements
    } else {
        winget install --id Anthropic.ClaudeCode -e --accept-source-agreements --accept-package-agreements
    }
} else {
    & ([scriptblock]::Create((Invoke-RestMethod https://claude.ai/install.ps1))) stable
}

# New PATH entries are not visible in this session until it is refreshed.
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'Machine')
$cmd = Get-Command claude -ErrorAction SilentlyContinue
if (-not $cmd) { Die 'claude not on PATH after install; open a new terminal and rerun' }

$sig = Get-AuthenticodeSignature $cmd.Source
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Anthropic') {
    Die "signature check failed: $($sig.Status) $($sig.SignerCertificate.Subject)"
}
Write-Host "ok: signed by $($sig.SignerCertificate.Subject)"
Report
