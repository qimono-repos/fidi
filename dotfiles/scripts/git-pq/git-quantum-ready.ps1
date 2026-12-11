# Filename: git-quantum-ready.ps1
# Description: Make Git on Windows post-quantum only, or fail.
#
#   Qimono (TM) policy P3 (qimono-repos/fundamento): non post-quantum key
#   agreement is forbidden. Zero fallback, always fail fast.
#
#   Git itself does no cryptographic key agreement; its transports do:
#     * SSH  -> the ssh.exe Git runs. Must be OpenSSH 10 or newer, pinned to
#               KexAlgorithms mlkem768x25519-sha256 (nothing else allowed).
#     * HTTPS -> libcurl + OpenSSL. Git has no setting to pin TLS groups, so a
#               server without ML-KEM would silently get classical X25519.
#               Therefore HTTPS, HTTP and git:// transports are disabled and
#               https://github.com/ URLs are rewritten to SSH.
#
#   Steps:
#     1. Git must be >= $MinGit (Git for Windows 2.56.1: security release,
#        bundles OpenSSL 3.5.8; bundled OpenSSH is 10.3 since 2.54).
#        Older or missing -> winget installs/upgrades Git.Git, then re-check.
#     2. Pick an ssh.exe that is OpenSSH >= 10.0 (Win32-OpenSSH 10 from
#        install-openssh-pqc.ps1 first, Git's bundled ssh second).
#     3. Configure global Git: core.sshCommand with the KEX pin,
#        protocol.{https,http,git}.allow=never, github https -> ssh rewrite.
#     4. Live proof: an SSH handshake to github.com must negotiate
#        mlkem768x25519-sha256.
#   Any failure: exit 1.
#
# Usage:
#   pwsh -ExecutionPolicy Bypass -File scripts\git-pq\git-quantum-ready.ps1
#   pwsh -ExecutionPolicy Bypass -File scripts\git-pq\git-quantum-ready.ps1 -CheckOnly
#
# Bash twin for macOS and Linux: scripts/git-pq/git-quantum-ready.sh

[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [string]$TestHost = 'github.com'
)

# Continue, not Stop: git, ssh and winget write to stderr.
$ErrorActionPreference = 'Continue'
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
    $PSNativeCommandUseErrorActionPreference = $false
}

$MinGit = [version]'2.56.1'
# Patched release per series (2026-11-10 security release, six CVEs).
$PatchedSeries = @('2.50.2','2.51.3','2.52.1','2.53.1','2.54.1','2.55.1','2.56.1') | ForEach-Object { [version]$_ }
function Test-GitPatched([version]$v) {
    if (-not $v) { return $false }
    $same = $PatchedSeries | Where-Object { $_.Major -eq $v.Major -and $_.Minor -eq $v.Minor }
    if ($same) { return ($v -ge $same) }
    return ($v -ge [version]'2.57.0')
}
$MinSsh = [version]'10.0'
$Kex = 'mlkem768x25519-sha256'

$script:Failures = 0
function Pass([string]$m) { Write-Host "  PASS  $m" -ForegroundColor Green }
function Fail([string]$m) { Write-Host "  FAIL  $m" -ForegroundColor Red; $script:Failures++ }
function Info([string]$m) { Write-Host "  info  $m" }
function Stop-Now([string]$m) {
    Write-Host "  FAIL  $m" -ForegroundColor Red
    Write-Host "`nNot quantum-ready. Fail fast: stopping here."
    exit 1
}

function Update-ProcessPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($user) { $env:Path = "$machine;$user" } else { $env:Path = $machine }
}

function Get-GitVersion {
    $git = Get-Command git -ErrorAction SilentlyContinue
    if (-not $git) { return $null }
    $text = (& cmd.exe /d /c "git --version 2>&1" | Out-String).Trim()
    if ($text -match '(\d+)\.(\d+)\.(\d+)') { return [version]"$($Matches[1]).$($Matches[2]).$($Matches[3])" }
    return $null
}

function Get-SshVersion([string]$SshExe) {
    # cmd keeps ssh -V on one line (PowerShell would wrap stderr as an error record).
    $text = (& cmd.exe /d /c "`"$SshExe`" -V 2>&1" | Out-String).Trim()
    if ($text -match 'OpenSSH[^\d]*(\d+)\.(\d+)') { return @{ Version = [version]"$($Matches[1]).$($Matches[2])"; Text = $text } }
    return @{ Version = $null; Text = $text }
}

function Find-SshCandidates {
    $list = @(
        (Join-Path $env:ProgramFiles 'OpenSSH\ssh.exe'),
        (Join-Path $env:ProgramFiles 'OpenSSH-Win64\ssh.exe')
    )
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($gitCmd) {
        # <Git>\cmd\git.exe or <Git>\bin\git.exe -> <Git>\usr\bin\ssh.exe
        $gitRoot = Split-Path -Parent (Split-Path -Parent $gitCmd.Source)
        $list += (Join-Path $gitRoot 'usr\bin\ssh.exe')
    }
    return @($list | Where-Object { Test-Path -LiteralPath $_ })
}

Write-Host "=== Git quantum-ready check (fail fast, zero fallback) ==="
if ($CheckOnly) { Write-Host "Mode: check only (no installs, no config changes)" }

# ---------------------------------------------------------------- 1. Git version
Write-Host "`n== 1. Git version (minimum $MinGit)"
$gitVersion = Get-GitVersion
if (-not (Test-GitPatched $gitVersion)) {
    $found = if ($gitVersion) { "Git $gitVersion" } else { 'no Git' }
    if ($CheckOnly) { Stop-Now "$found found; $MinGit or newer is required." }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Stop-Now "$found found and winget is missing. Install App Installer, then rerun."
    }
    Info "$found found. Installing or upgrading Git for Windows with winget..."
    & winget install --id Git.Git --exact --source winget `
        --accept-package-agreements --accept-source-agreements --disable-interactivity
    if ($LASTEXITCODE -ne 0) {
        # Already installed: upgrade instead.
        & winget upgrade --id Git.Git --exact --source winget `
            --accept-package-agreements --accept-source-agreements --disable-interactivity
    }
    Update-ProcessPath
    $gitVersion = Get-GitVersion
    if (-not (Test-GitPatched $gitVersion)) {
        Stop-Now "After winget, Git is still $gitVersion. Install Git for Windows $MinGit or newer, then rerun."
    }
}
Pass "Git $gitVersion"

# ---------------------------------------------------------------- 2. SSH client
Write-Host "`n== 2. SSH client used by Git (OpenSSH $MinSsh or newer)"
$chosen = $null
foreach ($candidate in Find-SshCandidates) {
    $v = Get-SshVersion $candidate
    Info "$candidate -> $($v.Text)"
    if ($v.Version -and $v.Version -ge $MinSsh -and -not $chosen) { $chosen = $candidate }
}
if (-not $chosen) {
    Stop-Now "No OpenSSH $MinSsh+ ssh.exe found. Run windows-len-yog-ARM64\scripts\install-openssh-pqc.ps1 first."
}
Pass "using $chosen"

if ($env:GIT_SSH_COMMAND -or $env:GIT_SSH) {
    Fail "GIT_SSH_COMMAND or GIT_SSH is set in the environment and overrides core.sshCommand. Remove it."
}

# ---------------------------------------------------------------- 3. Git configuration
Write-Host "`n== 3. Global Git configuration"
$sshPath = $chosen -replace '\\', '/'
$wanted = [ordered]@{
    'core.sshCommand'                   = "'$sshPath' -o KexAlgorithms=$Kex"
    'protocol.https.allow'              = 'never'
    'protocol.http.allow'               = 'never'
    'protocol.git.allow'                = 'never'
    'protocol.ssh.allow'                = 'always'
    'url.git@github.com:.insteadOf'     = 'https://github.com/'
}
foreach ($key in $wanted.Keys) {
    $current = (& git config --global --get $key 2>$null | Out-String).Trim()
    if ($current -eq $wanted[$key]) { Pass "$key = $current"; continue }
    if ($CheckOnly) { Fail "$key is '$current', expected '$($wanted[$key])'"; continue }
    & git config --global $key $wanted[$key]
    $after = (& git config --global --get $key 2>$null | Out-String).Trim()
    if ($after -eq $wanted[$key]) { Pass "$key set to $after" } else { Fail "could not set $key" }
}

# ---------------------------------------------------------------- 4. Live proof
Write-Host "`n== 4. Live SSH key agreement with $TestHost"
$probe = (& cmd.exe /d /c "`"$chosen`" -v -o BatchMode=yes -o ConnectTimeout=15 -o KexAlgorithms=$Kex -T git@$TestHost 2>&1" | Out-String)
if ($probe -match "kex: algorithm: $([regex]::Escape($Kex))") {
    Pass "$TestHost negotiated $Kex"
} elseif ($probe -match 'no matching key exchange method') {
    Fail "$TestHost does not offer $Kex. Refusing it (no classical fallback)."
} else {
    Fail "could not confirm the key agreement with $TestHost. ssh said:`n$($probe.Trim())"
}

Write-Host ""
if ($script:Failures -gt 0) {
    Write-Host "Not quantum-ready: $($script:Failures) failure(s)." -ForegroundColor Red
    exit 1
}
Write-Host "Git is post-quantum only: SSH with $Kex, no HTTPS/HTTP/git:// transports." -ForegroundColor Green
exit 0
