# Filename: install-uv-python.ps1
# Description: Pin uv to a real python.org CPython 3.14 build.
#   Mirrors the uv policy in profile-source/Profile.d/20-uv-python.ps1.
#
# Default is DRY-RUN. Use -Apply to persist user environment variables.
# Idempotent. Never installs Python itself; run install-tier1.ps1 first.

[CmdletBinding()]
param(
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

function Find-RealPython {
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\Python\Python314\python.exe",
        "$env:ProgramFiles\Python314\python.exe",
        "$env:LOCALAPPDATA\Programs\Python\Python313\python.exe",
        "$env:ProgramFiles\Python313\python.exe"
    )
    foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) { return $c }
    }
    $cmd = Get-Command python -ErrorAction Ignore
    if ($cmd -and $cmd.Source -notlike '*WindowsApps*') { return $cmd.Source }
    return $null
}

function Find-Uv {
    $cmd = Get-Command uv -ErrorAction Ignore
    if ($cmd) { return $cmd.Source }
    $link = "$env:LOCALAPPDATA\Microsoft\WinGet\Links\uv.exe"
    if (Test-Path -LiteralPath $link) { return $link }
    return $null
}

$py = Find-RealPython
$uv = Find-Uv

if (-not $py) {
    throw 'No real python.org build found. Install Python.Python.3.14 via install-tier1.ps1 first.'
}
if ((Split-Path -Leaf (Split-Path -Parent $py)) -notmatch '314') {
    Write-Warning "Python 3.14 was requested, but the selected interpreter is: $py"
}
if (-not $uv) {
    throw 'uv not found on PATH or in WinGet Links. Install astral-sh.uv first.'
}

Write-Host "python : $py  ($(& $py --version 2>&1))"
Write-Host "uv     : $uv  ($(& $uv --version 2>&1))"
Write-Host "mode   : $(if ($Apply) { 'APPLY' } else { 'DRY-RUN (use -Apply)' })"

$settings = [ordered]@{
    'UV_PYTHON_PREFERENCE' = 'only-system'
    'UV_PYTHON_DOWNLOADS'  = 'never'
    'UV_PYTHON'            = $py
    'QIMONO_WIN_PYTHON'    = $py
}

foreach ($k in $settings.Keys) {
    $current = [Environment]::GetEnvironmentVariable($k, 'User')
    Write-Host ("{0} = {1}  (current user value: {2})" -f $k, $settings[$k], $(if ($current) { $current } else { '<unset>' }))
}

if (-not $Apply) {
    Write-Host "`nDry-run complete. Re-run with -Apply to persist these values."
    return
}

foreach ($k in $settings.Keys) {
    [Environment]::SetEnvironmentVariable($k, $settings[$k], 'User')
    Set-Item -Path "Env:$k" -Value $settings[$k]
}
Write-Host "`n[OK] user environment updated. Open a NEW PowerShell to confirm." -ForegroundColor Green

# Verify uv honors the pin in a throwaway project.
$probe = Join-Path $env:TEMP ('qimono-uv-probe-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $probe | Out-Null
try {
    Push-Location $probe
    $exe = & $uv run --no-project python -c "import sys; print(sys.executable)" 2>&1
    Write-Host "uv run python -> $exe"
    if ($exe -notmatch [regex]::Escape($py)) {
        Write-Warning "uv did not resolve to the pinned interpreter. Check UV_PYTHON and PATH order."
    }
} finally {
    Pop-Location
    Remove-Item -LiteralPath $probe -Recurse -Force -ErrorAction SilentlyContinue
}
