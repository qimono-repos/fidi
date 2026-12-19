# Filename: machine-discovery.ps1
# Description: Read-only host probe for windows11-amd64-yoga.
#   Windows x64 analog of ubuntu-len-yog-AMD64/scripts/machine-discovery.sh.
#   Records host identity, disk map, tools, env policy and profile state.
#   Writes NOTHING to disk, installs NOTHING, changes NO settings.

[CmdletBinding()]
param()

function Section($title) {
    Write-Host "`n--- $title ---"
}

function Show-Tool($name) {
    $c = Get-Command $name -ErrorAction SilentlyContinue
    if ($c) {
        Write-Host ("OK   {0} -> {1}" -f $name, $c.Source)
    } else {
        Write-Host ("MISS {0}" -f $name)
    }
}

function Show-PathStatus($label, $path) {
    if (Test-Path -LiteralPath $path) {
        Write-Host ("OK   {0}: {1}" -f $label, $path)
    } else {
        Write-Host ("MISS {0}: {1}" -f $label, $path)
    }
}

Write-Host "=== machine-discovery: $env:COMPUTERNAME (user $env:USERNAME) — $(Get-Date -Format 'yyyy-MM-dd HH:mm') ==="

Section 'OS'
Get-CimInstance Win32_OperatingSystem |
    Select-Object Caption, Version, BuildNumber, OSArchitecture, LastBootUpTime |
    Format-List

Section 'Hardware'
$cs  = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor
$bios = Get-CimInstance Win32_BIOS
[pscustomobject]@{
    Manufacturer = $cs.Manufacturer
    Model        = $cs.Model
    CPU          = $cpu.Name
    Cores        = $cpu.NumberOfCores
    Threads      = $cpu.NumberOfLogicalProcessors
    RAMGiB       = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    BIOS         = $bios.SMBIOSBIOSVersion
} | Format-List

Section 'Architecture guard (expect AMD64)'
$arch = $env:PROCESSOR_ARCHITECTURE
Write-Host "PROCESSOR_ARCHITECTURE = $arch"
if ($arch -eq 'AMD64') {
    Write-Host 'OK   this pack targets x64 / AMD64.'
} else {
    Write-Host 'WARN this pack targets x64 / AMD64. Do NOT run ARM64 pack logic here.'
}

Section 'Disk map (read-only)'
Get-Disk | Select-Object Number, FriendlyName, @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}}, PartitionStyle |
    Format-Table -AutoSize
Get-Partition -DiskNumber 0 -ErrorAction SilentlyContinue |
    Select-Object PartitionNumber, DriveLetter, Type, @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}} |
    Format-Table -AutoSize
Get-Volume | Where-Object DriveLetter |
    Select-Object DriveLetter, FileSystem, FileSystemLabel,
        @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}},
        @{n='FreeGB';e={[math]::Round($_.SizeRemaining/1GB,1)}} |
    Format-Table -AutoSize

Section 'Shell / execution policy'
$PSVersionTable.PSVersion.ToString()
Get-ExecutionPolicy -List | Format-Table -AutoSize

Section 'Core tools on PATH'
foreach ($bin in @(
    'pwsh', 'winget', 'git', 'gh', 'opencode',
    'node', 'npm', 'bun', 'uv', 'python',
    'ollama', 'podman', 'docker',
    'code', 'code-insiders', 'wt',
    'rg', 'fd', 'fzf', 'nvim', 'emacs', 'fastfetch', 'oh-my-posh',
    'java', 'adb', 'tailscale'
)) { Show-Tool $bin }

Section 'Env policy'
Get-ChildItem Env: |
    Where-Object Name -match '^(UV_|QIMONO_|JAVA_|DOTNET_)' |
    Sort-Object Name |
    Format-Table -AutoSize

Section 'Profile'
Write-Host "PROFILE = $PROFILE"
$profileItem = Get-Item -LiteralPath $PROFILE -Force -ErrorAction Ignore
if ($profileItem) {
    Write-Host ("OK   profile file: {0}" -f $PROFILE)
    if ($profileItem.LinkTarget) {
        Write-Host ("OK   symlink -> {0}" -f $profileItem.LinkTarget)
    } else {
        Write-Host 'WARN profile is a regular file, not a symlink (expected for this pack).'
    }
} else {
    Write-Host ("MISS profile file: {0}" -f $PROFILE)
}
$profileDir = Split-Path -Parent $PROFILE
$profileD   = Join-Path $profileDir 'Profile.d'
if (Test-Path -LiteralPath $profileD) {
    Write-Host "live Profile.d (may be unused if profile is a symlink): $profileD"
    Get-ChildItem -LiteralPath $profileD -File | Select-Object -ExpandProperty Name
} else {
    Write-Host "MISS live Profile.d: $profileD"
}

Section 'Quantum workspace'
if ($env:QIMONO_QUANTUM_HOME) {
    Show-PathStatus 'QIMONO_QUANTUM_HOME' $env:QIMONO_QUANTUM_HOME
} else {
    Write-Host 'MISS QIMONO_QUANTUM_HOME (unset)'
}

Section 'Local LLM'
$ollama = Get-Command ollama -ErrorAction SilentlyContinue
if ($ollama) {
    & $ollama.Source list 2>&1
} else {
    Write-Host 'MISS ollama (not on PATH)'
}

Section 'WSL'
$wsl = Get-Command wsl -ErrorAction SilentlyContinue
if ($wsl) {
    & $wsl.Source -l -v 2>&1
} else {
    Write-Host 'MISS wsl'
}

Section 'SSH / agent notes'
Show-PathStatus 'ssh config' (Join-Path $HOME '.ssh\config')
Show-PathStatus 'AGENTS.md'  (Join-Path $HOME 'AGENTS.md')

Section 'Nerd fonts (Caskaydia / Nerd)'
$fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
if (Test-Path -LiteralPath $fontDir) {
    $fonts = Get-ChildItem -LiteralPath $fontDir -File -ErrorAction SilentlyContinue |
        Where-Object Name -match 'Caskaydia|Nerd'
    if ($fonts) { $fonts | Select-Object -ExpandProperty Name } else { Write-Host 'MISS Caskaydia Cove / Nerd Font' }
} else {
    Write-Host "MISS font dir: $fontDir"
}

Write-Host "`n=== end (read-only) ==="
