# WSL phase — Arch on the AMD64 Yoga

Recorded 2026-12-19 (Paramaribo, UTC-3).

The native Windows phase for this chassis is halted. It is not deleted and not
undone. The PowerShell pack, the linked `$PROFILE`, and decisions D1 to D8 stay
in the tree. New effort goes to the Arch Linux distro already running under
WSL2.

## Why this branch exists

The Ubuntu sibling on the same disk is the fullest Linux pack, but this session
is on Windows. WSL Arch is the Linux userland that can run here without
rebooting into that sibling. Guix and Nix are already installed as daemons.
The daily tools, editors, and quantum notebooks were still missing for user
`qi` when this phase started.

## What "best of the fleet" means here

Copied from the packs that already solved the same job, adapted to WSL:

| Need | Source pack | Choice on this WSL |
|------|-------------|--------------------|
| Guix-first userland | `ubuntu-len-yog-AMD64` | Guix profile for CLI, editors, Python, uv, Jupyter |
| Host packages | Arch, in place of apt | `pacman` only for the distro itself (zsh login shell, base) |
| Nix escape hatch | Linux ranking, rank 5 | Nix daemon already present; use it when Guix lacks a tool |
| Jupyter on localhost | `ubuntu-mini-pc` | `127.0.0.1:5005`, secrets stay out of git |
| LazyVim | `ubuntu-len-yog-AMD64` stow nvim | same LazyVim bootstrap |
| Oh My Posh Catppuccin | Yoga and mini-PC packs | same theme file |
| Emacs Evil | `vps-ubuntu` minimal Evil init, plus the Ubuntu archive Evil stanza | one config file, no mail |
| Quantum | AMD64 and mini-PC | Qiskit in a uv project, notebooks on localhost |
| Local model | D6 spirit, RAM-limited | one small Chinese model through Ollama |

Desktop browsers, KDE Connect, and Flatpak stay on the Ubuntu packs. WSL here
is a development userland, not a second desktop.

## Host limits

- WSL memory is capped at 4 GB in `%USERPROFILE%\.wslconfig`. Do not raise it
  without measuring Windows free RAM.
- The Arch virtual disk already reports about 1007 GB. Resize only to grow it,
  and only if free space inside the distro is actually short.
- Do not mount or change the Ubuntu partition.
- `%USERPROFILE%\.wslconfig` uses mirrored networking, so Windows and WSL share
  `127.0.0.1`. Windows Ollama and Linux Ollama cannot both bind port 11434.
  During this phase the Linux service owns that port. The Windows Ollama
  install stays in place. Its Startup shortcut is held as
  `Ollama.lnk.wsl-phase-held`.

## Tasks

| ID | Task | Status |
|----|------|--------|
| W1 | Record this phase and supersede D4 | done |
| W2 | Guix pull and user profile for `qi` | done |
| W3 | zsh, Oh My Posh, LazyVim, Emacs Evil | done |
| W4 | uv quantum workspace, Qiskit, Jupyter on `127.0.0.1:5005` | done |
| W5 | Ollama plus one small model; Linux `opencode` | done |
| W6 | Verify from a fresh shell and record versions | done |
| W7 | Persist JupyterLab as a systemd user service | done |
| W8 | Give Linux Ollama port 11434 and point opencode at Qwen | done |
| W9 | Copy fleet zsh snippets and keep Guix Python on PATH | done |
| W10 | Add daily Guix tools: rust, cargo, JDK 21, cmake, ninja, bat, tree-sitter CLI, fonts | done |
| W11 | Quantum venv: Aer, PennyLane, qdk, and the `quantum` Jupyter kernel | done |

## Verified 2026-12-19

| Item | Result |
|------|--------|
| Guix | pull `1c0db44`; profile of 32 packages after additive installs |
| Neovim | 0.12.1 from Guix; LazyVim plugins synced |
| Emacs | 31.1; Evil loaded; `user-mail-address` set to empty so no mail prompt |
| Oh My Posh | 33.4.2; Catppuccin init succeeds in zsh |
| zsh | login shell sources `~/.zshrc.d`; Guix `python3`; `HISTSIZE=50000` |
| Rust | `rustc` 1.98.1 and `cargo` from Guix |
| Java | OpenJDK 21.0.2 from Guix |
| Qiskit | 2.6.3 on Guix Python 3.12.15; Aer 0.18.4 Bell counts on `00`/`11` |
| PennyLane | 0.45.1; Bell probabilities `[0.5, 0, 0, 0.5]` |
| Q# | `qdk` in the uv venv; Bell shots succeed without a Linux `dotnet` CLI |
| JupyterLab | 4.7.0; `qimono-jupyter.service` on `127.0.0.1:5005`, HTTP 302; kernel `Python (quantum)` |
| Fonts | Caskaydia Cove Nerd Font in `~/.local/share/fonts`; Arch Terminal profile uses CaskaydiaCove Nerd Font Mono |
| Ollama | 0.40.24 Linux service; one model `qwen2.5:1.5b` (986 MB); reply `qwen-ok` |
| opencode | 2.6.4; `opencode run -m ollama/qwen2.5:1.5b` replied `oc-ok` |
| Nix | 2.36.1; `nix eval` works for `qi` |
| Disk | Arch virtual disk already about 1007 GB; not resized |

Linux `dotnet` is still absent. Guix has no clean SDK package, and a Nix
`dotnet-sdk` search exhausted RAM on this 7.3 GiB host. Q# notebooks use the
Python `qdk` package. A later SDK can land in `/usr/lib/dotnet` or
`$HOME/.local/share/dotnet`; `30-dotnet-quantum.zsh` already activates those
paths when they exist.

Apply the Guix list with additive `guix install`, not a partial
`guix package -m`. The manifest is the complete intended profile.

Shell configs in this pack must stay LF. CRLF made zsh reject `.zshrc`.
