# SSH post-quantum key agreement

Fleet bar and per-OS instructions:
[`../fleet/SSH-POST-QUANTUM.md`](../fleet/SSH-POST-QUANTUM.md).

Windows 11 (x64 and ARM64) runs
[`../windows11/scripts/install-openssh-pqc.ps1`](../windows11/scripts/install-openssh-pqc.ps1).
Rationale, PATH behaviour, and the Git-for-Windows caveat:
[`../windows11/doc/SSH-POST-QUANTUM.md`](../windows11/doc/SSH-POST-QUANTUM.md).

Done means a new shell's `ssh` is OpenSSH 10 or newer and its first key
exchange is `mlkem768x25519-sha256`. Do not enable `sshd` or regenerate keys
as part of that change.
