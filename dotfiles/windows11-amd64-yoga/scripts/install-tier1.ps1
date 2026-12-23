# Filename: install-tier1.ps1
# Description: Tier-1 parity install for windows11-amd64-yoga (x64).
#   Default is DRY-RUN. Use -Apply to install.
#
# Idempotent: skips packages already present according to `winget list`.
# Large/OEM installers may raise a UAC prompt; approve each one you intend.
# Does NOT pull an Ollama model and does NOT touch the Ubuntu partition.

[CmdletBinding()]
param(
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

$packages = @(
    @{ Name = 'Python 3.14';     Id = 'Python.Python.3.14' },
    @{ Name = 'uv';              Id = 'astral-sh.uv' },
    @{ Name = 'ripgrep';         Id = 'BurntSushi.ripgrep.MSVC' },
    @{ Name = 'fd';              Id = 'sharkdp.fd' },
    @{ Name = 'fzf';             Id = 'junegunn.fzf' },
    @{ Name = 'neovim';          Id = 'Neovim.Neovim' },
    @{ Name = 'emacs';           Id = 'GNU.Emacs' },
    @{ Name = 'fastfetch';       Id = 'Fastfetch-cli.Fastfetch' },
    @{ Name = 'oh-my-posh';      Id = 'JanDeDobbeleer.OhMyPosh' },
    @{ Name = 'Android Studio';  Id = 'Google.AndroidStudio' },
    @{ Name = 'Android platform-tools'; Id = 'Google.PlatformTools' }
)

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$log = Join-Path $env:TEMP "qimono-tier1-$stamp.log"

function Test-Installed([string]$id) {
    $out = winget list --id $id --exact --accept-source-agreements --disable-interactivity 2>$null | Out-String
    return ($out -match [regex]::Escape($id))
}

Write-Host "=== windows11-amd64-yoga tier-1 install ===" -ForegroundColor Cyan
Write-Host "mode : $(if ($Apply) { 'APPLY' } else { 'DRY-RUN (use -Apply)' })"
Write-Host "log  : $log"

$failed = @()
foreach ($p in $packages) {
    $id = $p.Id
    if (Test-Installed $id) {
        Write-Host ("[SKIP] {0} ({1}) already installed" -f $p.Name, $id) -ForegroundColor DarkGray
        continue
    }

    if (-not $Apply) {
        Write-Host ("[PLAN] {0} ({1})" -f $p.Name, $id) -ForegroundColor Yellow
        continue
    }

    Write-Host ("[..]   installing {0} ({1})" -f $p.Name, $id) -ForegroundColor Yellow
    $start = Get-Date
    $out = winget install --id $id --exact `
        --accept-package-agreements --accept-source-agreements 2>&1 | Tee-Object -FilePath $log -Append
    $code = $LASTEXITCODE
    $dur = [int]((Get-Date) - $start).TotalSeconds

    if ($code -eq 0) {
        Write-Host ("[DONE] {0} in {1}s" -f $p.Name, $dur) -ForegroundColor Green
    } else {
        Write-Host ("[FAIL] {0} (exit {1}, {2}s) — see {3}" -f $p.Name, $code, $dur, $log) -ForegroundColor Red
        $failed += $p.Name
    }
}

if (-not $Apply) {
    Write-Host "`nDry-run complete. Re-run with -Apply to install the [PLAN] items."
    return
}

# Emacs' NSIS installer does not always add its bin directory to PATH.
function Add-UserPath([string]$dir) {
    if (-not (Test-Path -LiteralPath $dir)) { return }
    $userPath = [Environment]::GetEnvironmentVariable('PATH', 'User')
    $parts = @($userPath -split ';' | Where-Object { $_ })
    if ($parts -notcontains $dir) {
        [Environment]::SetEnvironmentVariable('PATH', (($parts + $dir) -join ';'), 'User')
        Write-Host "[OK]   added to user PATH: $dir"
    }
}
Get-ChildItem 'C:\Program Files\Emacs' -Directory -ErrorAction Ignore |
    ForEach-Object { Add-UserPath (Join-Path $_.FullName 'bin') }

Write-Host "`n--- verify on PATH (new shell may be required) ---" -ForegroundColor Cyan
foreach ($bin in @('python','uv','rg','fd','fzf','nvim','emacs','fastfetch','oh-my-posh','adb')) {
    $c = Get-Command $bin -ErrorAction Ignore
    if ($c) { Write-Host ("OK   {0} -> {1}" -f $bin, $c.Source) }
    else    { Write-Host ("MISS {0}" -f $bin) -ForegroundColor Yellow }
}

if ($failed.Count) {
    Write-Host "`nFailures: $($failed -join ', ')" -ForegroundColor Red
    Write-Host "Re-run after addressing each failure; log: $log"
    exit 1
}

Write-Host "`nAll requested packages are installed (or already present)." -ForegroundColor Green
Write-Host 'Open a NEW PowerShell, then run the QA checklist. Python/uv pinning is a separate step.'
