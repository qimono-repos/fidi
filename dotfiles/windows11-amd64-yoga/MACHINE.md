# MACHINE.md — Lenovo Yoga AMD64 (`windows11-amd64-yoga`)

Snapshot of the Windows 11 x64 host this pack targets. Refresh after major
hardware/OS changes with [`scripts/machine-discovery.ps1`](scripts/machine-discovery.ps1).

**Captured:** 2026-12-02 on `DESKTOP-2LIJ1AP` (user `qi`).
**Sibling pack:** [`../ubuntu-len-yog-AMD64/`](../ubuntu-len-yog-AMD64/) — same
chassis, different OS. Disk map and CPU match; the Linux pack is the parity
reference for tooling, not for package managers.

## Hardware

| Item | Detail |
|------|--------|
| Host name | `DESKTOP-2LIJ1AP` |
| Vendor / model | LENOVO · `83DK` — Yoga 7 2-in-1 14AHP9 |
| Chassis | convertible (2-in-1) |
| Firmware | `P9CN33WW` |
| Serial | `YX0FBB0H` |
| CPU | AMD Ryzen 5 8640HS w/ Radeon 760M Graphics |
| Cores / threads | 6 cores / 12 threads (Zen 4 / Phoenix) |
| **Architecture** | **x64 / AMD64** — *not* ARM64 |
| GPU | Radeon 760M iGPU (HawkPoint) |
| RAM | **~7.3 GiB** — tight for big sims; prefer small circuits / remote backends |
| Storage | Micron `MTFDKCD512TGE-1BK1AABLA`, 512 GB NVMe, GPT |
| Secure Boot / TPM | Expected on this platform; verify if a feature depends on it |

### AMD-V, not Hyper-V confusion

AMD-V is the CPU virtualization extension (Intel peer: VT-x). Hyper-V is a
Microsoft hypervisor that *uses* it. On the Linux sibling the useful stack for
Android emulation is **AMD-V → KVM → QEMU/Android Emulator**, not Hyper-V. On
Windows the practical default is **WHPX / Windows Hypervisor Platform**, which
may require enabling Hyper-V/WHPX. Treat that as an explicit, human-approved
change; it can affect Podman/WSL2 and other virtualization stacks.

## Software (host)

| Layer | Version / notes |
|-------|-----------------|
| OS | Windows 11 Home Single Language, build `10.0.26300` |
| Shell | PowerShell 7 (`pwsh` **7.6.10**) |
| Execution policy | CurrentUser `RemoteSigned`, LocalMachine `RemoteSigned` |
| Package manager | winget **v1.30.310** (rank 1) |
| Git | **2.54.0.windows.1** |
| GitHub CLI | **2.92.0** |
| Node | **v26.2.0** (`~/.config/tools/nodejs`) |
| Bun | **1.3.14** (winget package) |
| opencode | **v2.4.2** |
| VS Code | present — `code --version` **1.121.0**; winget MSIX **1.123.0** |
| VS Code Insiders | present — **1.121.0-insider** |
| Windows Terminal | present (`wt.exe`) |
| Ollama | **0.40.19**, service/runtime present, **no models pulled** |
| Podman Desktop | installed; **`podman` CLI not on PATH** at snapshot |
| Python | only WindowsApps/MSIX alias — `python --version` reports `3.13.14` |
| WSL | installed, **no distributions** |
| winget package count | ~203 listed entries |

### Environment policy at snapshot

| Variable | Value / state |
|----------|---------------|
| `UV_PYTHON_PREFERENCE` | `only-system` |
| `UV_PYTHON_DOWNLOADS` | `never` |
| `UV_PYTHON` | **unset** — pin to a real python.org build before using `uv` |
| `QIMONO_QUANTUM_HOME` | `C:\Users\qi\quantum` — **does not exist yet** (D5) |
| `JAVA_HOME` | unset |

### Missing tier-1 tools (as of snapshot)

`rg`, `fd`, `fzf`, `nvim`, `emacs`, `fastfetch`, `oh-my-posh`, `uv`, `podman`
CLI, real python.org Python, Java/Android SDK, Tailscale, `~/.ssh/config`,
`$HOME/AGENTS.md`, Caskaydia Cove Nerd Font.

### Profile state

`$PROFILE` is now a **symlink** to this pack:

```text
C:\Users\qi\OneDrive\Documents\PowerShell\Microsoft.PowerShell_profile.ps1
  -> C:\Users\qi\source\repos\qimono-repos\dotfiles\windows11-amd64-yoga\profile-source\Microsoft.PowerShell_profile.ps1
```

Applied 2026-12-02 with [`scripts/link-profile.ps1`](scripts/link-profile.ps1)
after Developer Mode was enabled. The previous profile and the old OneDrive
`Profile.d/` copies were backed up to
`C:\Users\qi\.qimono-backups\profile-20261202-123219`.

This pack's `profile-source/Profile.d/` contains the eight snippets
`00-opencode`, `15-history`, `20-uv-python`, `25-ssh-agent`, `30-dotnet`,
`40-oh-my-posh`, `42-fastfetch`, `50-power`. They are written to stay quiet when
tools are absent; a fresh shell currently reports **zero** `$Error` entries.
`QIMONO_QUANTUM_HOME` still points at a nonexistent workspace (see D5).

**OneDrive caveat:** if the live profile stops being a symlink, re-run
`scripts/link-profile.ps1` and check the backup path above.

## Disk map

Confirmed read-only with `Get-Partition -DiskNumber 0`:

```text
Disk 0  Micron MTFDKCD512TGE-1BK1AABLA  512 GB  GPT
├─ p1    200 MB  System    (EFI)
├─ p2     16 MB  Reserved
├─ p3  318.8 GB  Basic     C: NTFS  (~69.9 GB free at snapshot)
├─ p4    0.9 GB  Recovery
└─ p5  156.2 GB  Unknown   ← Ubuntu ext4 root, unmounted from Windows
```

This matches `../ubuntu-len-yog-AMD64/MACHINE.md` (`p3` Windows NTFS ~320G,
`p5` ext4 ~156G). **Do not format, mount read-write, or "fix" p5 from Windows.**

## Implications for quantum / AI work

- x64 means ordinary **`win_amd64`** wheels for Qiskit/rustworkx — no vendored
  ARM64 wheels and no llvm-mingw source build.
- ~7.3 GiB RAM: prefer small circuits, sparse sims, and remote backends; keep
  simulators process-limited.
- Local LLM: Ollama is present but has **no model**. `gemma4:e2b` (~7.2 GB) is a
  separate, explicitly approved pull — never automatic.
- Use Podman (once CLI is on PATH) for disposable heavy environments. WSL2 is
  installed but empty; the fleet default is native PowerShell, "no WSL".

## Refresh commands

```powershell
cd dotfiles/windows11-amd64-yoga
pwsh -NoProfile -File .\scripts\machine-discovery.ps1
```

Or individually:

```powershell
Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer,Model,TotalPhysicalMemory
Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors
Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture
Get-Partition -DiskNumber 0 | Format-Table PartitionNumber,DriveLetter,Type,Size
Get-Volume | Where-Object DriveLetter | Format-Table DriveLetter,FileSystem,Size,SizeRemaining
$PSVersionTable.PSVersion
winget --version
git --version
uv --version
ollama list
wsl -l -v
```
