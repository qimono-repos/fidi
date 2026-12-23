# SSH post-quantum key agreement

Fleet bar and per-OS instructions:
[`../fleet/SSH-POST-QUANTUM.md`](../fleet/SSH-POST-QUANTUM.md).

Both Windows Yogas run
[`../windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1`](../windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1).
`windows-len-yog-AMD64` has no scripts of its own yet.
Rationale, PATH behaviour, and the Git-for-Windows caveat:
[`../windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md`](../windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md).

Done means a new shell's `ssh` is OpenSSH 10 or newer and its first key
exchange is `mlkem768x25519-sha256`. Do not enable `sshd` or regenerate keys
as part of that change.
