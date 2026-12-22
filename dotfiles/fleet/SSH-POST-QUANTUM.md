# Fleet SSH: post-quantum key agreement

Every SSH **client** in the fleet should prefer `mlkem768x25519-sha256` by
default.

> Next bar (2026-12-09): **fail fast, never fall back**. Preferring is not
> enough under the Q-day game; see [`FAIL-FAST-PQ.md`](FAIL-FAST-PQ.md) for the
> post-quantum-only settings and the tunnel for authentication. That is the OpenSSH 10.0 default: a hybrid of ML-KEM-768 and X25519.
OpenSSH 10.1 and later also warn when a connection falls back to a classical
key agreement.

This is session key agreement. Do not generate new user keys, replace host
keys, or rewrite `authorized_keys` for this task. Signatures are unchanged.

All three are scripted now. Windows: `windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1`.
macOS and Ubuntu (Homebrew): `scripts/ssh-pq/install-openssh-pqc.sh` (see below).

## Definition of done

On a new login shell, for the `ssh` that normal commands actually run:

1. `ssh -V` reports OpenSSH 10 or newer.
2. The first algorithm from the line below is `mlkem768x25519-sha256`.

```bash
ssh -G example.invalid | grep '^kexalgorithms '
```

```powershell
ssh -G example.invalid | Select-String '^kexalgorithms '
```

3. No new `sshd` was enabled, and port 22 was not opened for this task.
4. User keys and existing host entries were left in place.
5. If a config file sets `KexAlgorithms` and omits `mlkem768x25519-sha256`,
   that algorithm was added at the front of the list, or the machine notes
   say why the pin remains. A pinned list overrides the binary default.

`sntrup761x25519-sha512` as the first algorithm means the client is still on
the OpenSSH 9.x default. That is post-quantum, and it is not done. The fleet
bar is the OpenSSH 10 default.

Record evidence in the machine pack: host name, OS, `ssh -V`, and the
`kexalgorithms` line. A claim without that output is not done.

## Windows 11

The Snapdragon Yoga pack is `windows-len-yog-ARM64`. The AMD Yoga pack is
`windows-len-yog-AMD64` (README only). Both machines run the installer that lives in
the Snapdragon pack. Winget selects the x64 or ARM64 MSI. Do not copy the
rest of `windows-len-yog-ARM64` into `windows-len-yog-AMD64`.

Read [`../windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md`](../windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md),
then from an elevated PowerShell at the repo root:

```powershell
pwsh -ExecutionPolicy Bypass -File .\windows-len-yog-ARM64\scripts\install-openssh-pqc.ps1
```

The script installs winget package `Microsoft.OpenSSH.Preview` (Win32-OpenSSH
10.4 at the time it was added) as a client only, and puts
`C:\Program Files\OpenSSH` ahead of `C:\Windows\System32\OpenSSH`. It does not
copy binaries between machines. Open a new terminal before the acceptance
test. Already-open shells keep the old PATH.

Also check Git for Windows' private `C:\Program Files\Git\usr\bin\ssh.exe`
when that machine uses Git. The PATH change does not replace it. Details are
in the Windows doc.

## Linux and macOS

Scripted since 2026-12-11 for the machines that have Homebrew:

```bash
bash scripts/ssh-pq/install-openssh-pqc.sh                 # as your user: client, fix and verify
bash scripts/ssh-pq/install-openssh-pqc.sh --check-only    # verify only
sudo bash scripts/ssh-pq/install-openssh-pqc.sh --server   # Ubuntu machines running sshd
```

Client mode installs Homebrew OpenSSH 10+ when the login shell's ssh is older,
puts Homebrew first in that shell's PATH, installs the fail-fast client pin
(`~/.ssh/config.d/10-qimono-pq-only.conf`, included at the top of
`~/.ssh/config`), and proves a live `mlkem768x25519-sha256` handshake with
github.com. Server mode needs the distro's openssh-server 9.9+ (Homebrew cannot
replace sshd); older releases stop with a pointer to the release upgrade.
Then rerun `scripts/git-pq/git-quantum-ready.sh`.

Manual steps for a host without Homebrew:

Do not run the PowerShell script, and do not install
`Microsoft.OpenSSH.Preview` on these hosts.

1. Record the current `ssh -V` and the first key-exchange algorithm.
2. Upgrade the client the host actually invokes to OpenSSH 10 or newer.
   - Darwin pack: Homebrew OpenSSH, ahead of `/usr/bin/ssh` on the PATH the
     login shell uses. Confirm `which ssh` after a new shell.
   - Ubuntu and other Guix-first packs: use that pack's package manager.
     Do not switch a Guix host over to apt just for this. Do not replace
     `sshd_config` or restart `sshd` unless the client package forces it,
     and then say so in the machine notes.
3. Search the client config (`/etc/ssh/ssh_config`, `~/.ssh/config`, and any
   file those include) for an active `KexAlgorithms` line. If one exists and
   lacks `mlkem768x25519-sha256`, put that name first.
4. Open a new login shell and run the acceptance test. Write the output into
   the machine pack.

If the distro or Guix revision has no OpenSSH 10 build, stop and record the
version and the first algorithm. Do not report the host as done, and do not
invent a local source build without saying where the binary lives and how
PATH is ordered.

## Out of scope

- Post-quantum signatures (ML-DSA / SLH-DSA) on user or host keys.
- Turning this laptop, or any other workstation, into an SSH server.
- Editing the fleet bootstrap (`fleet/install`, `fleet/winget.ps1`) until a
  second Windows machine has run the script and the acceptance test passed.
