<#
.SYNOPSIS
  Rebuild the "arch" WSL2 dev box on this Snapdragon Yoga (ARM64) from scratch.

.DESCRIPTION
  Windows side only does: download + verify Arch Linux ARM rootfs, wsl --import,
  then hands over to the Linux scripts in .\scripts (all idempotent):
    01-base.sh          pacman base, user, systemd, sealed wsl.conf
    02-guix.sh          GNU Guix + guix-daemon
    03-nix.sh           multi-user Nix + flakes
    04-box64-binfmt.sh  x86_64 ELF -> box64 (Android SDK binaries)
    05-dev-profile.sh   (as user) guix time-machine manifest + nix devShell warmup
  No admin needed (WSL 2 is already enabled on this machine).

.EXAMPLE
  pwsh -File .\install-wsl-arch.ps1
  pwsh -File .\install-wsl-arch.ps1 -Distro arch -User qi -Force   # wipe + rebuild
#>
[CmdletBinding()]
param(
  [string]$Distro = 'arch',
  [string]$User = 'qi',
  [string]$InstallDir = "$env:USERPROFILE\WSL\arch",
  [string]$DownloadDir = "$env:USERPROFILE\WSL\dl-arch",
  [switch]$Force
)
$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'

$base = 'http://os.archlinuxarm.org/os'
$tar  = 'ArchLinuxARM-aarch64-latest.tar.gz'
# Arch Linux ARM Build System <builder@archlinuxarm.org>
$alarmKey = '68B3537F39A313B3E574D06777193F152BDBE6A6'

$existing = (wsl.exe -l -q) -replace "`0", '' | Where-Object { $_ -eq $Distro }
if ($existing -and -not $Force) {
  Write-Host "Distro '$Distro' exists; skipping import (use -Force to rebuild)."
} else {
  if ($existing) { wsl.exe --unregister $Distro }
  New-Item -ItemType Directory -Force $DownloadDir, $InstallDir | Out-Null
  Push-Location $DownloadDir
  foreach ($f in $tar, "$tar.md5", "$tar.sig") {
    curl.exe -fsSL -o $f "$base/$f"; if ($LASTEXITCODE) { throw "download $f failed" }
  }
  # Signature check with Git for Windows' gpg in a throwaway keyring.
  # That gpg is an MSYS program: give it a RELATIVE --homedir (a Windows
  # C:\... path is mangled and the key import silently fails).
  $gpg = Join-Path (Split-Path (Get-Command git).Source) '..\usr\bin\gpg.exe'
  $gh = "gnupg-verify-$(Get-Random)"; New-Item -ItemType Directory $gh | Out-Null
  & $gpg --homedir $gh --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys $alarmKey
  if ($LASTEXITCODE) { throw 'could not fetch the Arch Linux ARM signing key' }
  & $gpg --homedir $gh --batch --verify "$tar.sig" $tar
  if ($LASTEXITCODE) { throw 'rootfs signature check FAILED' }
  # Stop only the agents of this throwaway keyring, then delete it.
  & (Join-Path (Split-Path $gpg) 'gpgconf.exe') --homedir $gh --kill all
  Remove-Item -Recurse -Force $gh
  Pop-Location
  wsl.exe --import $Distro $InstallDir (Join-Path $DownloadDir $tar) --version 2
}

$repo = (Resolve-Path "$PSScriptRoot").Path
$lin = '/mnt/' + $repo.Substring(0,1).ToLower() + ($repo.Substring(2) -replace '\\','/')

function Invoke-Box([string]$script, [switch]$AsUser) {
  $u = if ($AsUser) { $User } else { 'root' }
  Write-Host "==> $script (as $u)" -ForegroundColor Cyan
  wsl.exe -d $Distro -u $u --exec bash "$lin/scripts/$script" $User
  if ($LASTEXITCODE) { throw "$script failed ($LASTEXITCODE)" }
}

$wslcfg = Join-Path $env:USERPROFILE '.wslconfig'
if ((Test-Path $wslcfg) -and ((Get-Content -Raw $wslcfg) -ne (Get-Content -Raw "$PSScriptRoot\wslconfig"))) {
  Copy-Item $wslcfg "$wslcfg.bak-$(Get-Date -Format yyyyMMddHHmmss)"
}
Copy-Item "$PSScriptRoot\wslconfig" $wslcfg -Force

Invoke-Box 01-base.sh
# The ALARM image's networkd may have flushed eth0 in the shared WSL VM;
# a full VM restart also turns systemd on. Stops ALL running distros.
wsl.exe --shutdown
Invoke-Box 02-guix.sh
Invoke-Box 03-nix.sh
Invoke-Box 04-box64-binfmt.sh
Invoke-Box 05-dev-profile.sh -AsUser
Write-Host "Done. Enter: wsl -d $Distro   then: qdev   (see README.md)" -ForegroundColor Green
