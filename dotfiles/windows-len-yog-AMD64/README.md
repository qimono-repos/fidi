# windows-len-yog-AMD64

Windows 11 pack for the **other** Yoga: the Lenovo Yoga 7 2-in-1 14AHP9
(AMD Ryzen 5 8640HS, x86_64).

When that machine boots Ubuntu, its pack is
[`ubuntu-len-yog-AMD64`](../ubuntu-len-yog-AMD64/) (host `qimono-localhost`).
This folder is the Windows side of that same computer.

It is not the Snapdragon Yoga. Windows on the Snapdragon machine is
[`windows-len-yog-ARM64`](../windows-len-yog-ARM64/). Ubuntu on the Snapdragon machine is
[`ubuntu-len-yog-ARM64`](../ubuntu-len-yog-ARM64/).

This folder is a placeholder. Do not copy the Snapdragon scripts here until
this host has been inventoried on Windows. The OpenSSH 10 client installer
already works on x64 and still lives in the Snapdragon pack:

```powershell
pwsh -ExecutionPolicy Bypass -File .\windows-len-yog-ARM64\scripts\install-openssh-pqc.ps1
```

See [`fleet/SSH-POST-QUANTUM.md`](../fleet/SSH-POST-QUANTUM.md).
