# Windows SSH client: post-quantum key agreement

Make every Windows 11 machine in the fleet use OpenSSH 10 or newer, so the
client prefers `mlkem768x25519-sha256` without a per-host config change.

The script is [`../scripts/install-openssh-pqc.ps1`](../scripts/install-openssh-pqc.ps1).
The fleet-wide bar, including Linux and macOS, is
[`../../fleet/SSH-POST-QUANTUM.md`](../../fleet/SSH-POST-QUANTUM.md).

## Why this, and why the inbox client is not enough

SSH protects the session key with a key-agreement algorithm before it encrypts
traffic. Someone who records that handshake today can try to recover it later
if a quantum computer can break the classical algorithm ("harvest now, decrypt
later"). A hybrid post-quantum algorithm keeps the classical half and adds a
post-quantum half, so the session is not weaker than curve25519 and does not
depend on the classical algorithm alone.

Upstream OpenSSH has preferred a post-quantum key agreement by default since
9.0 (2022): first `sntrup761x25519-sha512`, then `mlkem768x25519-sha256` added
in 9.9 and made the default in 10.0 (April 2025). OpenSSH 10.1 warns when a
connection negotiates a non-post-quantum key agreement (`WarnWeakCrypto`).

The client Windows ships in `C:\Windows\System32\OpenSSH` does not follow that
timeline. On the first machine this was applied to, that inbox client was
`OpenSSH_for_Windows_9.5p2` (LibreSSL 3.8.2) and offered neither `sntrup` nor
`mlkem`. Windows Update does not currently replace it with OpenSSH 10.

Microsoft publishes the current port separately as Win32-OpenSSH. Winget
package `Microsoft.OpenSSH.Preview` 10.4.0.0 is upstream OpenSSH 10.4p1
(release `10.4.0.0p1-Preview`, October 2026). The project still labels these
GitHub builds "preview". That build is the one the fleet script installs,
because it is the OpenSSH 10 client Windows can actually install, on both
x64 and ARM64.

This change is the key agreement only. Existing Ed25519 or RSA user keys and
host keys stay as they are. It does not make the signatures post-quantum.

## What the script does

Run elevated (it requests UAC itself):

```powershell
pwsh -ExecutionPolicy Bypass -File .\windows-len-yog-ARM64\scripts\install-openssh-pqc.ps1
```

From the `windows-len-yog-ARM64` directory, `.\scripts\install-openssh-pqc.ps1` is the same
script. It is safe to run again.

1. Installs `Microsoft.OpenSSH.Preview` with `ADDLOCAL=Client`. Winget picks
   the x64 or ARM64 MSI. The files land in `C:\Program Files\OpenSSH`.
2. Puts that directory first on the machine PATH. The inbox directory
   `C:\Windows\System32\OpenSSH` is already on PATH, ahead of anything
   appended later, so an append would leave `ssh` on 9.5. The script refuses
   to write PATH if `system32` would disappear from it.
3. Checks the new `ssh.exe` is major version 10 or newer and that
   `ssh -G example.invalid` lists `mlkem768x25519-sha256` first.
4. Checks that a fresh PATH lookup of `ssh` is that binary.

It does not remove the inbox client. It does not edit keys, `authorized_keys`,
or `~\.ssh\config`. If an existing config line sets `KexAlgorithms` and leaves
out `mlkem768x25519-sha256`, the script prints a warning and leaves the file
alone. That line wins over the new default for the hosts it matches. An agent
should put `mlkem768x25519-sha256` first on that line, or record why the pin
stays.

If `sshd` already exists, the script leaves the service alone. If the
installer creates `sshd` on a machine that did not have it, the script stops
the service and sets it to Disabled. Opening port 22 is not part of this
change.

## Verify

Close the old terminal and open a new one. Shells that were already open keep
the previous PATH and still run the inbox `ssh`.

```powershell
Get-Command ssh.exe | Select-Object -ExpandProperty Source
ssh -V
ssh -G example.invalid | Select-String '^kexalgorithms '
```

Expected shape:

```text
C:\Program Files\OpenSSH\ssh.exe
OpenSSH_for_Windows_10.4p1 Win32-OpenSSH-GitHub, LibreSSL 4.3.3
kexalgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,...
```

A later 10.x or 11.x build is acceptable when the version is at least 10 and
the first algorithm is still `mlkem768x25519-sha256`. If an upstream release
changes that default, update `$PreferredKex` in the script in the same change
and say so here.

`warnweakcrypto yes` in `ssh -G` means this client will warn when a server
only offers a classical key agreement. That warning arrived in OpenSSH 10.1
and is present in 10.4.

## First machine

Applied on `QIMONO-YOGA-W11` (Windows 11 ARM64) on 2026-12-09.

| Check | Result |
|-------|--------|
| Before | `OpenSSH_for_Windows_9.5p2`, `C:\Windows\System32\OpenSSH\ssh.exe` |
| After | `OpenSSH_for_Windows_10.4p1 Win32-OpenSSH-GitHub, LibreSSL 4.3.3` |
| Binary | `C:\Program Files\OpenSSH\ssh.exe` |
| First kex | `mlkem768x25519-sha256` |
| `sshd` | not installed |
| Keys and `~\.ssh` | unchanged |

## AMD Yoga

The other Windows machine is the AMD Yoga, pack
[`../../windows-len-yog-AMD64`](../../windows-len-yog-AMD64/). Run this same script there.
Winget downloads the x64 MSI. Do not copy `C:\Program Files\OpenSSH` from
this laptop, and do not copy the rest of `windows-len-yog-ARM64` into that pack.

Git for Windows ships a separate `ssh.exe` under
`C:\Program Files\Git\usr\bin`. `Git\cmd` on PATH does not hide it, but Git
uses its own binary unless `GIT_SSH` or `core.sshCommand` points elsewhere.
After the script, check `git` on a machine that relies on that private client:

```powershell
git config --show-origin --get core.sshCommand
& "C:\Program Files\Git\usr\bin\ssh.exe" -V
& "C:\Program Files\Git\usr\bin\ssh.exe" -G example.invalid | Select-String '^kexalgorithms '
```

If that binary is older than OpenSSH 10, point Git at the Win32-OpenSSH client
or upgrade Git, then rerun the acceptance lines. Do not assume the PATH change
covers Git.
