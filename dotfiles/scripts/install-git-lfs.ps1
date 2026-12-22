# Filename: install-git-lfs.ps1
# Description: Install Git LFS on this Windows host and download the large
#   archives in this clone. .gitattributes sends *.tar.gz, *.zip, and *.apk
#   through Git LFS. Without the tool, those paths stay as tiny pointer files.
# Idempotent. Git for Windows already includes git-lfs; winget is the fallback.

$ErrorActionPreference = 'Continue'
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
    $PSNativeCommandUseErrorActionPreference = $false
}

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $repo

function Test-GitLfs {
    git lfs version *> $null
    return $LASTEXITCODE -eq 0
}

if (-not (Test-GitLfs)) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "git lfs is not installed, and winget is not available. Install Git for Windows, then rerun this script."
    }
    Write-Host "Installing Git LFS (GitHub.GitLFS)..."
    & winget install --id GitHub.GitLFS --exact --source winget --scope machine `
        --accept-package-agreements --accept-source-agreements --disable-interactivity
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($user) { $env:Path = "$machine;$user" } else { $env:Path = $machine }
    if (-not (Test-GitLfs)) {
        throw "git lfs is still not on PATH. Open a new terminal and rerun this script."
    }
}

& git lfs install
if ($LASTEXITCODE -ne 0) { throw "git lfs install failed (exit $LASTEXITCODE)." }

& git lfs pull
if ($LASTEXITCODE -ne 0) { throw "git lfs pull failed (exit $LASTEXITCODE)." }

$jdk = Join-Path $repo 'downloads\OpenJDK17U-jdk_x64_linux_hotspot_17.0.11_9.tar.gz'
if (-not (Test-Path -LiteralPath $jdk)) {
    throw "OpenJDK tarball is missing after git lfs pull: $jdk"
}
$length = (Get-Item -LiteralPath $jdk).Length
if ($length -lt 1MB) {
    throw "OpenJDK file is $length bytes. That is a Git LFS pointer, not the archive."
}

Write-Host "Git LFS ready."
Write-Host "  OpenJDK archive: $length bytes"
exit 0
