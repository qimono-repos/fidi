# QA — fleet bootstrap, Windows (PowerShell, no WSL)

Scope: `irm https://qimono.online/install.ps1 | iex`.
Human + AI checklists (via the AI-listed commands, run in PowerShell).

## Pre-flight (fresh Windows)

- [ ] Windows 10 1809+ or Windows 11 (winget / App Installer available)
- [ ] winget: `winget --version` (else install App Installer from Microsoft Store)
- [ ] PowerShell 5.1+ (Windows PowerShell is fine; PowerShell 7 recommended)

## Windows run

- [ ] `set-ExecutionPolicy -Scope CurrentUser RemoteSigned` applied
- [ ] TLS 1.2+ enabled for `Invoke-WebRequest`
- [ ] Entrypoint downloads fleet kit to `%USERPROFILE%\.qimono\fleet`
- [ ] `winget.ps1` runs `winget import` on `fleet/winget.json`
- [ ] Git, Windows Terminal, Bun, opencode installed via winget
- [ ] Dotfiles cloned to `%USERPROFILE%\source\repos\qimono-repos\dotfiles`

## Post-run verify (AI can run automatically, in PowerShell)

- [ ] `(Get-Command winget).Source` present
- [ ] `winget list --exact -q Git.Git`
- [ ] `winget list --exact -q Microsoft.WindowsTerminal`
- [ ] `winget list --exact -q Oven-sh.Bun`
- [ ] `winget list --exact -q SST.opencode`
- [ ] `Test-Path "$env:USERPROFILE\source\repos\qimono-repos\dotfiles\.git"`

## SSH client (post-quantum key agreement)

Not part of the `irm | iex` bootstrap. After the dotfiles repo is on disk, on
this Snapdragon Yoga and on the AMD Yoga (`windows-len-yog-AMD64`):

- [ ] Elevated: `pwsh -ExecutionPolicy Bypass -File .\windows-len-yog-ARM64\scripts\install-openssh-pqc.ps1`
- [ ] New shell: `ssh -V` is OpenSSH 10 or newer
- [ ] New shell: first `kexalgorithms` entry from `ssh -G example.invalid` is `mlkem768x25519-sha256`
- [ ] `Get-Service sshd` was not newly left running

Details: [`../../windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md`](../../windows-len-yog-ARM64/doc/SSH-POST-QUANTUM.md)
and [`../SSH-POST-QUANTUM.md`](../SSH-POST-QUANTUM.md).

## Known traps

- **No WSL / full PowerShell:** this path never shells into WSL; all tooling is
  native Windows. Terminal TUI apps may need Windows Terminal (re-tested).
- **winget package IDs change** — `SST.opencode` is the CLI; `SST.OpenCodeDesktop`
  is the desktop app. The import uses the CLI only.
- **Execution policy** blocks unsigned scripts by default; script sets
  `CurrentUser RemoteSigned`, which is the least-privilege usable setting.
- **repo is public:** clone over HTTPS needs no GitHub auth on a fresh box.
