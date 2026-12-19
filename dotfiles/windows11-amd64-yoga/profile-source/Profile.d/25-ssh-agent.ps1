# 25-ssh-agent.ps1 - ensure the OpenSSH Authentication Agent is available
# (Windows analog of 25-ssh-agent.zsh).
#
# The service may be disabled by policy; Start-Service can require elevation.
# Only attempt a start when the service is not Disabled, and stay quiet on
# failure. Generate a key with:
#   ssh-keygen -t ed25519

$sshAgent = Get-Service ssh-agent -ErrorAction Ignore
if ($sshAgent) {
    if ($sshAgent.Status -ne 'Running' -and $sshAgent.StartType -ne 'Disabled') {
        try { Start-Service ssh-agent -ErrorAction Stop } catch { }
    }
    $keys = Get-ChildItem (Join-Path $HOME '.ssh') -Filter 'id_ed25519*' -File -ErrorAction Ignore
    if (-not $keys) {
        Write-Verbose '25-ssh-agent: no ed25519 key yet - generate one with: ssh-keygen -t ed25519'
    }
} else {
    Write-Verbose '25-ssh-agent: OpenSSH agent service not present (optional).'
}
