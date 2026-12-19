# Enter the ZUMI toolchain in this PowerShell session: the Windows
# counterpart of `nix develop` in android/. Dot-source it (note the dot):
#
#   . android/windows-native/zumi-env.ps1
#
# Changes only this terminal's environment. Install first with
# android/windows-native/zumi-setup.ps1.

$Root = Join-Path $env:LOCALAPPDATA 'qimono\zumi'
if (-not (Test-Path "$Root\flutter\bin\flutter.bat")) {
  throw "ZUMI toolchain not found in $Root. Run: pwsh -File android/windows-native/zumi-setup.ps1"
}

$env:JAVA_HOME        = "$Root\jdk-17"
$env:ANDROID_HOME     = "$Root\android-sdk"
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:ANDROID_NDK_HOME = "$env:ANDROID_HOME\ndk\28.2.13676358"

# Our adb first: two different adb versions on PATH kill each other's server
# ("adb server version doesn't match this client"), so the SDK's one wins.
$env:Path = @(
  "$env:JAVA_HOME\bin"
  "$Root\flutter\bin"
  "$env:ANDROID_HOME\platform-tools"
  "$env:ANDROID_HOME\cmdline-tools\latest\bin"
  $env:Path
) -join ';'

# Our pinned Clojure CLI, ahead of any other ClojureTools module.
Remove-Module ClojureTools -ErrorAction Ignore
Import-Module "$Root\clojure-tools\ClojureTools\ClojureTools.psd1" -Force -Global

# Flutter and Dart tell Google about usage unless told not to.
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'

$fv = (flutter --version 2>$null | Select-Object -First 1)
Write-Host "ZUMI shell: $fv, $(& java -version 2>&1 | Select-Object -First 1), $(clj --version)" -ForegroundColor Green
