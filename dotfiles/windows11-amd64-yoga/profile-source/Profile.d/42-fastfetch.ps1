# 42-fastfetch.ps1 - fastfetch at shell launch + after every `cls` (mirror 42-fastfetch.zsh).
# Interactive shells only.

if (-not [Environment]::UserInteractive) { return }
if (-not (Get-Command fastfetch -ErrorAction Ignore)) { return }

# --- launch: run once, before the first prompt, then disarm ---
if (-not $script:_fastfetchOnce) {
    fastfetch
    $script:_fastfetchOnce = $true
}

# --- every `cls`/`Clear-Host` reprints it (wrap once per session) ---
if (-not $script:_fastfetchClsWrapped) {
    $script:_fastfetchClsWrapped = $true
    function global:Clear-Host {
        Microsoft.PowerShell.Management\Clear-Host
        if (Get-Command fastfetch -ErrorAction Ignore) { fastfetch }
    }
}
