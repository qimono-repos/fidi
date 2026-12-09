# Filename: install-openssh-pqc.ps1
# Description: Install the Win32-OpenSSH 10 client and make it the ssh on PATH.
#   The inbox Windows client (System32\OpenSSH, 9.5 or older) has no
#   post-quantum key agreement. OpenSSH 10 uses mlkem768x25519-sha256 first.
#   Client only: does not install or start sshd, and does not touch keys.
# Idempotent. Requires an elevated PowerShell (the script asks for UAC).
# See windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md.

# Continue, not Stop: ssh -V and winget write to stderr, which Stop would treat as fatal.
$ErrorActionPreference = 'Continue'
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
    $PSNativeCommandUseErrorActionPreference = $false
}

$PreferredKex = 'mlkem768x25519-sha256'

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
    Write-Host "Administrator rights are required. Approve the UAC prompt."
    if (-not $PSCommandPath) {
        throw "Run this as a file so it can relaunch elevated: pwsh -ExecutionPolicy Bypass -File install-openssh-pqc.ps1"
    }
    $hostExe = (Get-Process -Id $PID).Path
    $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    try {
        $elevated = Start-Process -FilePath $hostExe -Verb RunAs -Wait -PassThru -ArgumentList $arg
    } catch {
        throw "Elevation was cancelled or failed. $_"
    }
    exit $elevated.ExitCode
}

function Find-Win32OpenSsh {
    $known = @(
        (Join-Path $env:ProgramFiles 'OpenSSH\ssh.exe'),
        (Join-Path $env:ProgramFiles 'OpenSSH-Win64\ssh.exe')
    )
    if (${env:ProgramFiles(x86)}) {
        $known += (Join-Path ${env:ProgramFiles(x86)} 'OpenSSH\ssh.exe')
    }
    foreach ($path in $known) {
        if (Test-Path -LiteralPath $path) { return $path }
    }

    $roots = @($env:ProgramFiles)
    if (${env:ProgramFiles(x86)}) { $roots += ${env:ProgramFiles(x86)} }
    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        $hit = Get-ChildItem -LiteralPath $root -Filter ssh.exe -Recurse -Depth 2 -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match '\\OpenSSH\\ssh\.exe$' } |
            Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Add-MachinePathPrefix {
    param([Parameter(Mandatory)][string]$Directory)
    $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
    $item = Get-Item -LiteralPath $regPath
    $kind = $item.GetValueKind('Path')
    # DoNotExpandEnvironmentNames keeps %SystemRoot% intact on machines that still use it.
    $current = [string]$item.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $prefix = $Directory.TrimEnd('\')
    $parts = @($current -split ';' | Where-Object { $_.Trim() -ne '' })
    $rest = @($parts | Where-Object { $_.TrimEnd('\') -ine $prefix })
    $updated = (@($prefix) + $rest) -join ';'
    if ($updated -eq ($parts -join ';')) {
        Write-Host "Machine PATH already prefers $prefix"
        return
    }
    # System32\OpenSSH is on the default PATH. Appending the new client would leave 9.5 first.
    $probe = $updated.ToLowerInvariant()
    if ($probe -notmatch '(\\system32(;|$)|%systemroot%\\system32(;|$))') {
        throw "Refusing to write the machine PATH because system32 is missing from the result."
    }
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::ExpandString) {
        Set-ItemProperty -LiteralPath $regPath -Name Path -Type ExpandString -Value $updated
    } else {
        Set-ItemProperty -LiteralPath $regPath -Name Path -Type String -Value $updated
    }
    Write-Host "Prepended to machine PATH: $prefix"
}

function Update-ProcessPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($user) { $env:Path = "$machine;$user" } else { $env:Path = $machine }
}

function Get-SshVersionText {
    param([Parameter(Mandatory)][string]$SshExe)
    # cmd keeps the one-line version. PowerShell otherwise wraps ssh's stderr as an error record.
    $raw = & cmd.exe /d /c "`"$SshExe`" -V 2>&1"
    return (($raw | Out-String).Trim())
}

function Get-FirstKex {
    param([Parameter(Mandatory)][string]$SshExe)
    $line = & $SshExe -G example.invalid | Where-Object { $_ -like 'kexalgorithms *' } | Select-Object -First 1
    if (-not $line) { throw "ssh -G did not print kexalgorithms for $SshExe" }
    $list = $line.Substring('kexalgorithms '.Length)
    return $list.Split(',')[0].Trim()
}

function Write-KexPinWarnings {
    param([Parameter(Mandatory)][string]$SshExe)
    $paths = @(
        (Join-Path (Split-Path -Parent $SshExe) 'ssh_config'),
        (Join-Path $env:ProgramData 'ssh\ssh_config'),
        (Join-Path $env:USERPROFILE '.ssh\config'),
        (Join-Path $env:WinDir 'System32\OpenSSH\ssh_config')
    )
    foreach ($path in $paths) {
        if (-not (Test-Path -LiteralPath $path)) { continue }
        $n = 0
        foreach ($raw in Get-Content -LiteralPath $path) {
            $n++
            $trim = $raw.Trim()
            if ($trim -eq '' -or $trim.StartsWith('#')) { continue }
            if ($trim -match '^(?i)KexAlgorithms\s+(\S.*)$') {
                if ($Matches[1] -notmatch [regex]::Escape($PreferredKex)) {
                    Write-Warning "$path`:$n sets KexAlgorithms without $PreferredKex. That line overrides the new default for the hosts it matches."
                }
            }
        }
    }
}

Write-Host "=== Win32-OpenSSH client (post-quantum key agreement) ==="
Write-Host "Arch: $env:PROCESSOR_ARCHITECTURE"

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget is not installed. Install App Installer, then rerun this script."
}

$sshdBefore = Get-Service -Name sshd -ErrorAction SilentlyContinue

Write-Host "Installing Microsoft.OpenSSH.Preview (client only)..."
& winget install --id Microsoft.OpenSSH.Preview --exact --source winget --scope machine `
    --accept-package-agreements --accept-source-agreements --disable-interactivity `
    --override "ADDLOCAL=Client /qn /norestart"
$wingetExit = $LASTEXITCODE
if ($wingetExit -ne 0) {
    # Already installed, or no newer build, is fine when the binary then passes the check below.
    Write-Warning "winget exited $wingetExit. Checking whether the OpenSSH 10 client is already in place."
}

$sshExe = Find-Win32OpenSsh
if (-not $sshExe) {
    throw "Win32-OpenSSH ssh.exe was not found under Program Files. winget exit was $wingetExit."
}

$versionText = Get-SshVersionText -SshExe $sshExe
if ($versionText -match 'OpenSSH_(?:for_Windows_)?(\d+)\.') {
    $major = [int]$Matches[1]
} else {
    throw "Could not parse the OpenSSH version from: $versionText"
}
if ($major -lt 10) {
    throw "Need OpenSSH 10 or newer so $PreferredKex is the default. Found: $versionText"
}

Add-MachinePathPrefix -Directory (Split-Path -Parent $sshExe)
Update-ProcessPath

$sshdAfter = Get-Service -Name sshd -ErrorAction SilentlyContinue
if (-not $sshdBefore -and $sshdAfter) {
    if ($sshdAfter.Status -eq 'Running') { Stop-Service -Name sshd -Force }
    Set-Service -Name sshd -StartupType Disabled
    Write-Warning "The installer created an sshd service. It was stopped and disabled. This script only updates the client."
}

Write-KexPinWarnings -SshExe $sshExe

$firstKex = Get-FirstKex -SshExe $sshExe
if ($firstKex -ne $PreferredKex) {
    throw "First key-exchange algorithm is '$firstKex', not '$PreferredKex'."
}

$resolved = (& where.exe ssh | Select-Object -First 1).Trim()
if ($resolved -ine $sshExe) {
    throw "A new process still resolves ssh to '$resolved', not '$sshExe'."
}

Write-Host ""
Write-Host "OpenSSH post-quantum client ready."
Write-Host "  binary : $sshExe"
Write-Host "  version: $versionText"
Write-Host "  first kex: $firstKex"
Write-Host "Open a new terminal. Shells that are already open keep the old PATH."
exit 0
