# 26-ssh.ps1 - prefer Git for Windows OpenSSH when available.
#
# Why: the Windows built-in OpenSSH (9.5.x on this host) does not support the
# post-quantum KEX mlkem768x25519-sha256. Some hardened hosts offer ONLY that
# KEX, which makes the built-in ssh/scp fail with:
#   "Unable to negotiate ... no matching key exchange method found"
# Git for Windows ships a newer OpenSSH (10.x) that supports mlkem768x25519.
# Both clients use the same ~/.ssh/config and keys.

$__gitSsh  = 'C:\Program Files\Git\usr\bin\ssh.exe'
$__gitScp  = 'C:\Program Files\Git\usr\bin\scp.exe'
$__gitSftp = 'C:\Program Files\Git\usr\bin\sftp.exe'

if (Test-Path -LiteralPath $__gitSsh) {
    function global:Invoke-QimonoSsh  { & 'C:\Program Files\Git\usr\bin\ssh.exe'  @args }
    Set-Alias -Name ssh -Value Invoke-QimonoSsh -Scope Global -Option AllScope
}
if (Test-Path -LiteralPath $__gitScp) {
    function global:Invoke-QimonoScp  { & 'C:\Program Files\Git\usr\bin\scp.exe'  @args }
    Set-Alias -Name scp -Value Invoke-QimonoScp -Scope Global -Option AllScope
}
if (Test-Path -LiteralPath $__gitSftp) {
    function global:Invoke-QimonoSftp { & 'C:\Program Files\Git\usr\bin\sftp.exe' @args }
    Set-Alias -Name sftp -Value Invoke-QimonoSftp -Scope Global -Option AllScope
}

Remove-Variable __gitSsh,__gitScp,__gitSftp -ErrorAction Ignore
