# vps-ubuntu QA checklist

Run on `root@179.236.239.149` unless noted.

## Install

- [ ] `bash -n scripts/*.sh` — all scripts parse
- [ ] `./scripts/bootstrap.sh --dry-run` — prints plan, changes nothing
- [ ] `./scripts/bootstrap.sh` — completes without `MISS`
- [ ] `codex --version` and `opencode --version` — both resolve
- [ ] `exec bash` then `command -v codex opencode` — both on PATH
- [ ] `./scripts/install-fastfetch.sh` — reports binary + zsh snippet `OK`
- [ ] New interactive shell prints fastfetch once; `clear`/`cls` reprints it
- [ ] `oh-my-posh --config ~/.config/oh-my-posh/catppuccin.omp.json print primary` — full Catppuccin diamond prompt (needs the Nerd Font on the client; without `--config` you get the default prompt)
- [ ] `md5sum ~/.config/oh-my-posh/catppuccin.omp.json` — matches the canonical fleet theme, not the old minimal one

## Secrets

- [ ] `stat -c '%a' ~/.config/qimono/providers.env` — `600`
- [ ] `git status` in the repo — `providers.env` never staged
- [ ] `grep -R "sk-" .` in repo — no keys leaked
- [ ] `./scripts/status.sh` — prints var names only, no values

## Provider wiring

- [ ] `~/.codex/config.toml` exists and starts with the managed header
- [ ] `~/.config/opencode/opencode.json` valid JSON:
      `python3 -m json.tool ~/.config/opencode/opencode.json`
- [ ] Re-running `./scripts/configure-llm.sh` is a no-op for other keys (MCP kept)
- [ ] `grep qimono vps-ubuntu ~/.bashrc ~/.profile` — guard block present once

## Smoke (after keys filled)

- [ ] `codex exec "say hi in 3 words"` — returns text (API key path)
- [ ] `opencode run "say hi in 3 words"` — returns text
- [ ] `echo $OPENAI_API_KEY` in a fresh shell — non-empty when configured

## Rollback

- [ ] Codex: remove `~/.codex/config.toml` / restore `.pre-vps-ubuntu.*` backup
- [ ] opencode: restore `opencode.json` from git or `.pre-vps-ubuntu.*` backup
- [ ] Uninstall binaries: `rm ~/.local/bin/codex`, `rm -rf ~/.opencode`
- [ ] Remove the guarded block between the `qimono vps-ubuntu LLM env` markers

## OS release upgrade (quantum readiness)

Runbook: [`../UBUNTU-26.10-UPGRADE.md`](../UBUNTU-26.10-UPGRADE.md) ·
script: `scripts/upgrade-ubuntu-release.sh`.

### Pre-flight
- [ ] `sudo bash scripts/upgrade-ubuntu-release.sh --policy` — confirms LTS-first choice; interim only as last resort
- [ ] `sudo bash scripts/upgrade-ubuntu-release.sh --preflight` — reports OS, reboot gate, swap, SSH, target
- [ ] `test -f /var/run/reboot-required` — must be **absent** before upgrading (reboot #1 if present)
- [ ] `swapon --show` — swap present (script creates/persists `/swapfile` 4G if missing)
- [ ] Config backup dir exists: `ls -d /root/upgrade-backup-*`
- [ ] `sshd -T | grep -i permitrootlogin` — `yes` (anti-lockout drop-in); `sshd -t` ok
- [ ] Provider VNC/serial console available

### Upgrade
- [ ] `sudo bash scripts/upgrade-ubuntu-release.sh --run --interim`
- [ ] `tmux attach -t du26` (or `tail -f /root/du-*.log`) shows progress
- [ ] `/root/du-*.log` ends with `EXIT_CODE=0`
- [ ] `/var/log/dist-upgrade/main.log` has no fatal `Traceback` (benign `failed to import AptClone` is OK)

### After final reboot (#2)
- [ ] `grep PRETTY_NAME /etc/os-release` — expected target (e.g. `Ubuntu 26.10`)
- [ ] `uname -r` — new kernel (e.g. `7.3.0-15-generic`)
- [ ] `python3 --version` — newer Python (e.g. 3.14.x)
- [ ] `sudo bash scripts/upgrade-ubuntu-release.sh --verify` — services + DNS green
- [ ] `curl -s 127.0.0.1:8080/ready` — `status":"ready"` (if porketo deployed)
- [ ] `test -f /var/run/reboot-required` — absent

### Rollback / recovery
- [ ] Restore configs from `/root/upgrade-backup-<ts>/` if needed
- [ ] Use provider snapshot restore if the upgrade fails hard
- [ ] If SSH lost: provider console; `sshd` drop-in forces root login
