# Qimono Windows 11 snapshot. No administrator privileges required.
# Usage: powershell -File scripts/fleet-health.ps1
param([ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9.:_-]*$')][string]$PingHost='8.8.8.8')
"UTC: $([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))"
try {
  $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
  "OS: $($os.Caption)"
  "Uptime: $((Get-Date) - $os.LastBootUpTime)"
} catch { "OS/uptime unavailable: $($_.Exception.Message)" }
try {
  $batteries = @(Get-CimInstance Win32_Battery -ErrorAction Stop)
  if ($batteries.Count -eq 0) { 'Battery: unavailable or absent' }
  foreach ($b in $batteries) {
    "Battery: $($b.EstimatedChargeRemaining)% status-code=$($b.BatteryStatus)"
    if ($b.BatteryStatus -eq 1 -and $null -ne $b.EstimatedRunTime -and $b.EstimatedRunTime -gt 0 -and $b.EstimatedRunTime -lt 71582788) {
      "Estimated runtime: $($b.EstimatedRunTime) min (firmware estimate)"
    } else { 'Estimated runtime: unavailable or not discharging' }
  }
} catch { "Battery query unavailable: $($_.Exception.Message)" }
"Network probe: $PingHost"
& ping.exe -n 3 -w 2000 $PingHost
"Ping exit: $LASTEXITCODE"
try {
  $response = Invoke-WebRequest -Uri 'https://example.com/' -UseBasicParsing -TimeoutSec 6 -ErrorAction Stop
  "HTTPS status: $($response.StatusCode)"
} catch { "HTTPS probe failed: $($_.Exception.Message)" }
