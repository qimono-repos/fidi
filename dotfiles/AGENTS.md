# Agents

The suffix is the computer. The prefix is the operating system that is booted.
`ARM64` and `AMD64` are written that way on purpose so the same machine is
obvious in both packs.

| Computer | Architecture | Ubuntu, booted | Windows, booted |
|----------|--------------|----------------|-----------------|
| Lenovo Yoga Slim 7 14Q8X9 (Snapdragon X Elite). This machine when the repo is edited from Windows. | ARM64 | [`ubuntu-len-yog-ARM64`](ubuntu-len-yog-ARM64/) | [`windows-len-yog-ARM64`](windows-len-yog-ARM64/) |
| Lenovo Yoga 7 2-in-1 14AHP9 (Ryzen 5 8640HS). Ubuntu host `qimono-localhost`. | AMD64 | [`ubuntu-len-yog-AMD64`](ubuntu-len-yog-AMD64/) | [`windows-len-yog-AMD64`](windows-len-yog-AMD64/) |

`windows-len-yog-AMD64` is a README only. Do not copy the Snapdragon pack into it.
The OpenSSH 10 client installer for both Windows Yogas is
[`windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1`](windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1).
Winget selects the ARM64 or AMD64 package. See
[`fleet/SSH-POST-QUANTUM.md`](fleet/SSH-POST-QUANTUM.md).

Other packs are one operating system, not a pair: `ubuntu-hp-pro`,
`ubuntu-mini-pc`, `darwin`, `fedora`.

## Large archives

`*.tar.gz`, `*.zip`, and `*.apk` are Git LFS, not ordinary Git blobs. Do not
delete a tracked archive to slim the tree, and do not add another copy outside
LFS. On a new clone, install the client and fetch the files:

- Windows: `pwsh -File scripts/install-git-lfs.ps1`
- Linux and macOS: `sh scripts/install-git-lfs.sh`

The OpenJDK 17 Linux x64 tarball in `downloads/` is one of those objects.
Details: [`downloads/README.md`](downloads/README.md).
