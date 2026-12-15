# Claude Code on the fleet

Install Claude Code on any Qimono (TM) machine, stable channel, with the
publisher's signature checked before first use.

| System | Command | Method |
|---|---|---|
| macOS | `bash scripts/claude-code/install-claude-code.sh` | Homebrew cask `claude-code`, `codesign` check |
| Debian, Ubuntu | `bash scripts/claude-code/install-claude-code.sh` | Anthropic's signed apt repository, key fingerprint pinned (`31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE`) |
| Other Linux (Arch, Omarchy) | `bash scripts/claude-code/install-claude-code.sh` | native installer, stable channel |
| Windows | `pwsh scripts/claude-code/install-claude-code.ps1` | WinGet `Anthropic.ClaudeCode`, Authenticode check |

Package-manager order (AGENTS.md, 2027 protocol): Guix first, native second.
Claude Code is not free software and is not in Guix, so the native manager is
the first option here.

Add `--upgrade` (bash) or `-Upgrade` (PowerShell) to update. Homebrew, apt and
WinGet installs do not update themselves.

After installing: run `claude` once in a project folder and log in through the
browser. In FIDI, FUNDAMENTO and dotfiles, Claude Code reads `CLAUDE.md`,
which points to `AGENTS.md`: the same rules every Qimono (TM) AI teammate
follows.

## Usage budget

Claude Code draws on the same subscription limits as claude.ai. To make them
last:

- Check where you stand with `/usage` inside a session.
- Use the smaller model for routine work (`/model`); keep the large one for
  design and hard debugging.
- Start a fresh session (`/clear`) when the topic changes: long sessions
  resend their whole history on every turn.
- Point it at specific files and tasks; open-ended "look at the whole repo"
  prompts are the most expensive.
- Avoid leaving it running long autonomous loops on several machines at once.

## Trust note (P3)

The installer and packages come over TLS from `downloads.claude.ai` and
`claude.ai`, which the fleet cannot restrict to post-quantum key exchange.
The signature checks (apt key fingerprint, `codesign`, Authenticode) are what
protect the install. Both hosts are in FIDI's weekly post-quantum probe.
