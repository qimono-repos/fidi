<#
.SYNOPSIS
  Check that a NEW SD card is genuine before it becomes a Qimono (TM) key card.

.DESCRIPTION
  Counterfeit cards report a large size but silently lose data written past
  their real flash (see SD-CARD-TEST.md). A release key stored on such a card
  can vanish. This script fills the card's free space with random test files,
  remembers a SHA-256 for each one, and later reads everything back.

  It runs in two phases so the read really comes from the card and not from
  Windows' file cache:

    1. Write:   .\Test-KeyCard.ps1 -DriveLetter E
    2. Eject the card (Safely Remove), take it out, put it back in.
    3. Verify:  .\Test-KeyCard.ps1 -DriveLetter E -Verify
    4. Clean:   .\Test-KeyCard.ps1 -DriveLetter E -Cleanup

  This is ONLY a hardware check. Never put key material on the card from
  Windows. The key is generated and used only in the offline Guix lobby
  (SD-KEY-HOLDER-README.md). The lobby later reformats the card with LUKS2,
  which erases these test files anyway.

  Fail fast: any lost or corrupted test file means the card is rejected.

.PARAMETER DriveLetter
  Drive letter of the SD card, for example E.
.PARAMETER ChunkMB
  Size of each test file in MiB (default 256).
#>
[CmdletBinding(DefaultParameterSetName = 'Write')]
param(
  [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z]:?$')][string]$DriveLetter,
  [Parameter(ParameterSetName = 'Verify')][switch]$Verify,
  [Parameter(ParameterSetName = 'Cleanup')][switch]$Cleanup,
  [int]$ChunkMB = 256
)

$ErrorActionPreference = 'Stop'
$letter = $DriveLetter.Substring(0, 1).ToUpperInvariant()
$root = "${letter}:\"
$testDir = Join-Path $root 'qimono-keycard-test'

function Fail([string]$msg) {
  Write-Host "FAIL  $msg" -ForegroundColor Red
  exit 1
}

# Refuse anything that is not a removable volume, and never the system drive.
$systemLetter = $env:SystemDrive.Substring(0, 1).ToUpperInvariant()
if ($letter -eq $systemLetter) { Fail "$root is the system drive. Refusing." }
$vol = Get-Volume -DriveLetter $letter -ErrorAction SilentlyContinue
if (-not $vol) { Fail "No volume with drive letter $letter." }
if ($vol.DriveType -ne 'Removable') {
  Fail "$root is '$($vol.DriveType)', not a removable card. Refusing (fail fast)."
}

# The manifest lives on the local disk, not on the card under test.
$label = if ($vol.FileSystemLabel) { $vol.FileSystemLabel } else { 'nolabel' }
$manifest = Join-Path $env:LOCALAPPDATA ("qimono-keycard-{0}-{1}.json" -f $letter, $label)

function Get-FileSha256([string]$path) {
  (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash
}

if ($Cleanup) {
  if (Test-Path -LiteralPath $testDir) { Remove-Item -LiteralPath $testDir -Recurse -Force }
  if (Test-Path -LiteralPath $manifest) { Remove-Item -LiteralPath $manifest -Force }
  Write-Host "Removed test files from $root and the local manifest."
  exit 0
}

if (-not $Verify) {
  # ---------------------------------------------------------- write phase
  $sizeGB = [math]::Round($vol.Size / 1GB, 2)
  Write-Host "Card $root  label '$label'  reported size $sizeGB GB  free $([math]::Round($vol.SizeRemaining / 1GB, 2)) GB"
  Write-Host "Compare the reported size with the label printed on the card."
  if (Test-Path -LiteralPath $testDir) { Fail "$testDir already exists. Run -Cleanup first." }
  New-Item -ItemType Directory -Path $testDir | Out-Null

  $chunk = [int64]$ChunkMB * 1MB
  $buffer = New-Object byte[] (4MB)
  $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
  $entries = @()
  $i = 0
  while ($true) {
    $free = (Get-Volume -DriveLetter $letter).SizeRemaining
    if ($free -lt ($chunk + 16MB)) { break }
    $file = Join-Path $testDir ('chunk-{0:D5}.bin' -f $i)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs = [System.IO.FileStream]::new($file, [System.IO.FileMode]::CreateNew,
      [System.IO.FileAccess]::Write, [System.IO.FileShare]::None, 4MB,
      [System.IO.FileOptions]::WriteThrough)
    try {
      $written = [int64]0
      while ($written -lt $chunk) {
        $rng.GetBytes($buffer)
        $fs.Write($buffer, 0, $buffer.Length)
        [void]$sha.TransformBlock($buffer, 0, $buffer.Length, $null, 0)
        $written += $buffer.Length
      }
      $fs.Flush($true)
    } finally { $fs.Dispose() }
    [void]$sha.TransformFinalBlock([byte[]]::new(0), 0, 0)
    $hex = ([System.BitConverter]::ToString($sha.Hash)).Replace('-', '')
    $entries += [pscustomobject]@{ file = (Split-Path $file -Leaf); sha256 = $hex; bytes = $chunk }
    $i++
    Write-Progress -Activity "Writing test data to $root" -Status ("{0} GB written" -f [math]::Round($i * $chunk / 1GB, 2))
  }
  Write-Progress -Activity "Writing test data to $root" -Completed
  ConvertTo-Json -InputObject @($entries) | Set-Content -LiteralPath $manifest -Encoding UTF8
  Write-Host ("Wrote {0} files, {1} GB. Manifest: {2}" -f $entries.Count, [math]::Round($entries.Count * $chunk / 1GB, 2), $manifest)
  Write-Host ""
  Write-Host "Now: Safely Remove the card, take it out, put it back in, then run:"
  Write-Host "  .\Test-KeyCard.ps1 -DriveLetter $letter -Verify"
  exit 0
}

# ------------------------------------------------------------ verify phase
if (-not (Test-Path -LiteralPath $manifest)) { Fail "No manifest at $manifest. Run the write phase first." }
$entries = @(Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json)
$ok = 0; $lost = 0; $bad = 0; $n = 0
foreach ($e in $entries) {
  $n++
  Write-Progress -Activity "Verifying $root" -Status "$n of $($entries.Count)" -PercentComplete (100 * $n / $entries.Count)
  $path = Join-Path $testDir $e.file
  if (-not (Test-Path -LiteralPath $path)) { $lost++; Write-Host "LOST  $($e.file)"; continue }
  if ((Get-FileSha256 $path) -eq $e.sha256) { $ok++ } else { $bad++; Write-Host "BAD   $($e.file)" }
}
Write-Progress -Activity "Verifying $root" -Completed
$chunkGB = if ($entries.Count) { $entries[0].bytes / 1GB } else { 0 }
Write-Host ("Intact {0}  corrupted {1}  missing {2}  (each {3} GB)" -f $ok, $bad, $lost, [math]::Round($chunkGB, 2))
if ($entries.Count -eq 0) { Fail "Nothing was written; the card may be full or read-only." }
if (($bad + $lost) -gt 0) { Fail "This card loses data. Do not use it for the key. Return it." }
Write-Host "PASS  Every test file read back intact. The card is genuine for its reported size." -ForegroundColor Green
Write-Host "Next: .\Test-KeyCard.ps1 -DriveLetter $letter -Cleanup, then take the card to the Guix lobby."
exit 0
