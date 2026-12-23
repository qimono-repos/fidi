# ZUMI toolchain for Windows: the counterpart of android/flake.nix.
#
# Nix does not run natively on Windows, and WSL2 costs RAM and disk that small
# laptops do not have, so on Windows the same pinned versions are installed
# by hand into one user folder (no admin rights, nothing global). Every
# download is checked against a pinned SHA-256 or SHA-1; a mismatch stops the
# script (fail fast). Binary layer, labelled as such (android/README.md).
#
# Run:   pwsh -File android/windows-native/zumi-setup.ps1
# Then:  . android/windows-native/zumi-env.ps1     (in every new terminal)
#
# Safe to run again: finished parts are skipped.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is 10x slower with the progress bar

# --- Pins. Keep in step with android/flake.nix. ------------------------------
# Flutter 3.50.1 = Dart 3.14.0, the version ZUMI-011 ran with on the Mac.
$Pins = @{
  FlutterVersion = '3.50.1'
  FlutterUrl     = 'https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.1-stable.zip'
  FlutterSha256  = '33c1e3d4dd08f1136ddb9c7976cfd2b0ab20296f1565b78ba176a4cbb4e140eb'

  JdkUrl         = 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip'
  JdkSha256      = 'eafba0944f777abdc74d5aad16049c9b5a1275b6ce99e2939ba9f7f3e6f08c87'

  # Clojure CLI 1.12.6.1673, as on the Mac. Kept here, not in the user's
  # Documents folder: there OneDrive can leave the module without its
  # clojure-tools-*.jar, and clj then fails with "Could not find or load
  # main class clojure.main" (seen 2026-12-18).
  ClojureUrl     = 'https://github.com/clojure/brew-install/releases/download/1.12.6.1673/clojure-tools.zip'
  ClojureSha256  = 'bb2f8a9f3fa94834813bd437b2a28b857c2f4b7267cb80168c0c6b910f883d4f'
  ClojureVersion = '1.12.6.1673'

  CmdlineUrl     = 'https://dl.google.com/android/repository/commandlinetools-win-17093898_latest.zip'
  CmdlineSha1    = '967ec3b35648fec8bb5720e2745b04073767a1ce'

  # Same SDK parts as the flake, in the new Android CLI's naming ("/" where
  # sdkmanager used ";"). The CLI checks their checksums itself.
  SdkPackages    = @(
    'platform-tools'
    'platforms/android-35'
    'platforms/android-36'
    'build-tools/35.0.0'
    'build-tools/36.0.0'
    'ndk/28.2.13676358'   # = flutter.ndkVersion in Flutter 3.50.1
  )
}

$Root     = Join-Path $env:LOCALAPPDATA 'qimono\zumi'
$Dl       = Join-Path $Root 'downloads'
$JdkDir   = Join-Path $Root 'jdk-17'
$Flutter  = Join-Path $Root 'flutter'
$Sdk      = Join-Path $Root 'android-sdk'
New-Item -ItemType Directory -Force $Root, $Dl, $Sdk | Out-Null

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }

function Get-Checked($url, $algo, $hash) {
  $file = Join-Path $Dl ([uri]::UnescapeDataString(($url -split '/')[-1]))
  if (-not (Test-Path $file) -or (Get-FileHash $file -Algorithm $algo).Hash -ne $hash.ToUpper()) {
    Write-Step "download $url"
    # curl.exe ships with Windows 10+ and resumes (-C -) after a dropped connection.
    curl.exe --fail --location --retry 3 -C - --output $file $url
    if ($LASTEXITCODE -ne 0) { throw "download failed: $url" }
  }
  $got = (Get-FileHash $file -Algorithm $algo).Hash
  if ($got -ne $hash.ToUpper()) { Remove-Item $file; throw "checksum mismatch for $file`n expected $hash`n got      $got" }
  $file
}

# Free disk: the first build needs about 8 GB (wiki/bootstrap-clojuredart.md).
$free = (Get-PSDrive ($Root.Substring(0,1))).Free / 1GB
Write-Step ("free disk on {0}: {1:N1} GB" -f $Root.Substring(0,1), $free)
if ($free -lt 12) { Write-Warning "less than 12 GB free: toolchain (~6 GB) plus first Gradle build (~3 GB) may not fit" }

# --- JDK 17 (Android Gradle plugin and ClojureDart run on it) ---------------
if (-not (Test-Path "$JdkDir\bin\java.exe")) {
  $zip = Get-Checked $Pins.JdkUrl SHA256 $Pins.JdkSha256
  Write-Step 'unpack JDK 17'
  $tmp = Join-Path $Root 'jdk-tmp'; Remove-Item -Recurse -Force $tmp -ErrorAction Ignore
  tar.exe -xf $zip -C (New-Item -ItemType Directory -Force $tmp)
  Move-Item (Get-ChildItem $tmp -Directory)[0].FullName $JdkDir
  Remove-Item -Recurse -Force $tmp
}

# --- Flutter (brings Dart) --------------------------------------------------
if (-not (Test-Path "$Flutter\bin\flutter.bat")) {
  $zip = Get-Checked $Pins.FlutterUrl SHA256 $Pins.FlutterSha256
  Write-Step "unpack Flutter $($Pins.FlutterVersion) (a few minutes)"
  tar.exe -xf $zip -C $Root     # the zip holds one folder, flutter/
}

# --- Clojure CLI (PowerShell module; zumi-env.ps1 imports it) -------------
$CljDir = Join-Path $Root 'clojure-tools'
if (-not (Test-Path "$CljDir\ClojureTools\clojure-tools-$($Pins.ClojureVersion).jar")) {
  $zip = Get-Checked $Pins.ClojureUrl SHA256 $Pins.ClojureSha256
  # The asset is always named clojure-tools.zip; the hash check above pins the version.
  Write-Step "unpack Clojure CLI $($Pins.ClojureVersion)"
  Remove-Item -Recurse -Force $CljDir -ErrorAction Ignore
  tar.exe -xf $zip -C (New-Item -ItemType Directory -Force $CljDir)
}

# --- Android SDK ------------------------------------------------------------
$sdkmanager = "$Sdk\cmdline-tools\latest\bin\sdkmanager.bat"
if (-not (Test-Path $sdkmanager)) {
  $zip = Get-Checked $Pins.CmdlineUrl SHA1 $Pins.CmdlineSha1
  Write-Step 'unpack Android command-line tools'
  $tmp = Join-Path $Root 'cmdline-tmp'; Remove-Item -Recurse -Force $tmp -ErrorAction Ignore
  tar.exe -xf $zip -C (New-Item -ItemType Directory -Force $tmp)
  New-Item -ItemType Directory -Force "$Sdk\cmdline-tools" | Out-Null
  # sdkmanager only works from cmdline-tools/latest/ (it finds the SDK root from there).
  Move-Item "$tmp\cmdline-tools" "$Sdk\cmdline-tools\latest"
  Remove-Item -Recurse -Force $tmp
}

$env:JAVA_HOME = $JdkDir
$env:ANDROID_HOME = $Sdk
$env:ANDROID_SDK_ROOT = $Sdk

# sdkmanager.bat is deprecated and hands over to the Android CLI (android.exe).
# Two traps with the .bat on Windows, both seen on 2026-12-18: cmd splits
# arguments at ";" (so "platforms;android-36" became two unknown packages),
# and it still exited 0. So we call android.exe directly and then check each
# package folder ourselves.
$android = "$Sdk\cmdline-tools\latest\bin\android.exe"
Write-Step 'accept Android SDK licences (unfree, as in the flake)'
('y' + "`n") * 20 | & $sdkmanager --sdk_root=$Sdk --licenses *> $null

Write-Step "install SDK parts: $($Pins.SdkPackages -join ', ')"
& $android --no-metrics --sdk=$Sdk sdk install @($Pins.SdkPackages)
foreach ($p in $Pins.SdkPackages) {
  $dir = Join-Path $Sdk ($p -replace '/', '\')
  if (-not (Test-Path $dir)) { throw "SDK package missing after install: $p (expected $dir)" }
}

# --- Signed aapt2 for Gradle (Smart App Control) ---------------------------
# Smart App Control (Windows 11) blocks the aapt2.exe that the Android Gradle
# plugin downloads from Maven: it is not code-signed, and the build fails with
# "AAPT2 ... Daemon startup failed / check the Windows Universal C Runtime"
# (seen 2026-12-18). The aapt2.exe in build-tools is signed by Google. The
# plugin reads this override only from a gradle.properties file or -P (not
# from ORG_GRADLE_PROJECT_* variables), so it goes into the per-user file,
# outside the repo, leaving the repo's Gradle files the same as on the Mac.
$gp = Join-Path $env:USERPROFILE '.gradle\gradle.properties'
New-Item -ItemType Directory -Force (Split-Path $gp) | Out-Null
$aapt2 = "$Sdk\build-tools\36.0.0\aapt2.exe" -replace '\\', '/'
$line = "android.aapt2FromMavenOverride=$aapt2"
$old = if (Test-Path $gp) { @(Get-Content $gp | Where-Object { $_ -notmatch '^android\.aapt2FromMavenOverride=' }) } else { @() }
Set-Content -Path $gp -Value ($old + $line) -Encoding utf8
Write-Step "gradle.properties: $line"

# --- Point Flutter at this SDK and JDK (as the flake's shellHook does) ------
$env:Path = "$JdkDir\bin;$Flutter\bin;$Sdk\platform-tools;$env:Path"
Write-Step 'flutter config'
flutter config --no-analytics --android-sdk $Sdk --jdk-dir $JdkDir | Out-Null
flutter --version

Write-Step 'done. In each terminal:  . android/windows-native/zumi-env.ps1'
