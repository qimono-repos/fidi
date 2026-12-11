# vps-ubuntu

Guix-first machine pack for Qimono's headless Ubuntu VPS. This is a server-native
configuration, not a repurposed desktop pack.

## One-command provisioning

From the dotfiles checkout on the VPS:

```bash
cd ~/source/repos/qimono-repos/dotfiles
git pull --ff-only
sudo bash vps-ubuntu/scripts/provision-vps.sh
```

The provisioner installs host prerequisites, installs GNU Guix with the official
installer if needed, initializes channels only on first setup (or with `--refresh-guix`), applies the complete
version-controlled Guix manifest, applies the VPS-native Zsh configuration
through GNU Stow, and prints a machine report without exposing secrets.

Independent stages are failure-isolated. A failed Guix profile application, MongoDB Atlas CLI install, Oh My Posh install, or Stow package application is recorded as a warning and does not automatically prevent unrelated later stages from running. Required host prerequisites and Guix bootstrap remain hard requirements. The final machine report lists optional stages that failed. New independent tools (for example Bun) should be added through the same `run_optional` wrapper rather than allowed to abort the whole convergence run.

The first Guix pull and profile realization are the substantial part of the initial run. Later provisioning reuses the current Guix generation and does not pull again. To deliberately refresh channels, run `sudo bash vps-ubuntu/scripts/provision-vps.sh --refresh-guix`. A stationary progress percentage is not proof of a hung process: use process completion and its exit status as the signal.
Java 21 remains owned by Ubuntu because it is already installed and working. The complete VPS manifest includes `uv`, verified against the active channel set, alongside Babashka and GitHub CLI.

## Important profile policy

`guix package --manifest=...` applies the manifest as the complete profile
generation. Add packages to `guix/manifest.scm` before reapplying it. Do not
use a partial manifest to add one package, or you may remove packages from the
managed profile.

The channel set follows Qimono's established Linux machine packs:
`nonguix + %default-channels`. Nonguix is authenticated with its channel
introduction and its substitute signing key. The provisioner authorizes that
key and uses these substitute servers for pulls and profile realization:

- `https://substitutes.nonguix.org`
- `https://bordeaux.guix.gnu.org`
- `https://ci.guix.gnu.org`

This is intentional: Qimono uses Nonguix for additional and nonfree-adjacent
packages where licensing permits. See
`ubuntu-len-yog-AMD64/docs/LESSONS-guix-browsers.md` for the hard-earned
rules about authenticated channels, selecting the post-pull Guix binary,
substitute keys/URLs, and avoiding source builds on constrained machines.

## Shell / Stow

`stow-source/shell/` is the canonical VPS package. The provisioner migrates
only known legacy symlinks from the earlier HP Pro experiment, backs up an
existing non-Stow `.zshrc`, then links this package into the target home.
Reconnect SSH after provisioning to start in the managed Zsh environment.

Oh My Posh is installed to `~/.local/bin` through its official installer as an optional, idempotent stage. The Catppuccin theme and Zsh initialization are version-controlled in the Stow package; the prompt degrades gracefully if installation fails. Nerd Font installation belongs on the local terminal client, not on this headless VPS.

**Prompt — full Catppuccin Mocha (fleet-standard, not minimal).** The Stow theme `stow-source/shell/.config/oh-my-posh/catppuccin.omp.json` is the **exact same file** (byte-identical) used by the Yoga and darwin packs, initialized from `.zshrc.d/40-prompt.zsh`: the diamond/powerline Catppuccin Mocha theme (` root@host ~/path  branch`), not the old cut-down prompt. Known fleet gotchas, so the "exact expected theme" renders: (1) the glyphs (diamonds, OS/branch/folder icons) need **Caskaydia Cove Nerd Font on the client terminal** — a headless VPS cannot supply that, and a missing font shows boxes; (2) when verifying, pass the config as a **global** flag — `oh-my-posh --config ~/.config/oh-my-posh/catppuccin.omp.json print primary` — because `print primary` *without* `--config` renders the default prompt and looks "wrong/minimal"; (3) the fleet copies historically drifted (`"options"` vs `"properties"`, schema `version` 3 vs 4, small icon/template diffs), so keep this file byte-identical to the canonical `version: 4` copy. Background: [`ubuntu-len-yog-AMD64/docs/oh-my-posh-catppuccin.md`](../ubuntu-len-yog-AMD64/docs/oh-my-posh-catppuccin.md) and the "Fonts look wrong / box glyphs" note in [`windows-len-yog-ARM64/doc/TROUBLESHOOTING.md`](../windows-len-yog-ARM64/doc/TROUBLESHOOTING.md).

Fastfetch is shown **once on every interactive connection** (SSH login → shell launch) and reprinted on every `clear`/`cls`, matching the rest of the fleet. The mechanism is the Stow-managed snippet `stow-source/shell/.zshrc.d/42-fastfetch.zsh` (one-shot `precmd` hook + interactive `clear` function — never a bare `fastfetch` line appended to `.zshrc`). Restore/repair with `./scripts/install-fastfetch.sh` (idempotent; `--dry-run` to preview).

## Codex and OpenCode

The provisioner installs the official MongoDB Atlas CLI (`atlas`) and verifies
its release checksum before installing it. `mongosh` is intentionally omitted
for this VPS milestone: Atlas CLI is sufficient for Atlas project and cluster
management. It does not install a MongoDB server.

Authenticate the Atlas CLI interactively after provisioning:

```bash
atlas auth login
atlas projects list
atlas clusters list
```

The provisioner intentionally does not reconfigure either coding agent.
Existing Codex ChatGPT OAuth credentials are left alone. The provider wiring
script is only for explicit API-key/provider configuration.

With no provider/model selected, `configure-llm.sh` leaves Codex
`config.toml` untouched and never reads or writes `~/.codex/auth.json`.
OpenCode config merging remains separate.

## Layout

- `guix/manifest.scm`: complete VPS user profile.
- `guix/channels.scm`: Nonguix plus the official default channels, authenticated.
- `scripts/install-guix.sh`: official binary installer wrapper.
- `scripts/install-mongodb-tools.sh`: verified Atlas CLI installer; mongosh intentionally omitted.
- `scripts/install-oh-my-posh.sh`: optional Oh My Posh installer for the Catppuccin Zsh prompt.
- `scripts/install-github-cli.sh`: installs GitHub CLI from the Guix-managed VPS profile.
- `scripts/install-emacs-evil.sh`: installs the packaged Evil mode for the existing Emacs.
- `scripts/install-code-server.sh`: checksum-verified, password-protected code-server on loopback, with SSH-tunnel access.
- `scripts/install-quantum-python.sh`: creates the repo-owned Python 3.12 quantum workspace and registers the Qiskit tests.
- `scripts/bb-smoke.clj`: tiny Babashka smoke task.
- `scripts/deploy-porketo-api.sh`: build and deploy the adjacent Porketo Ktor API as a loopback-only systemd service.
- `scripts/upgrade-ubuntu-release.sh`: reusable two-reboot OS release upgrade (`--preflight` / `--run` / `--verify`); see [`UBUNTU-26.10-UPGRADE.md`](./UBUNTU-26.10-UPGRADE.md).
- `scripts/reconnaissance.sh`: read-only VPS report for host resources, ports, services, and repo state.
- `scripts/provision-vps.sh`: one-command convergence pipeline; no routine channel pulls.
- `scripts/guix-maintenance.sh`: inspect generations, snapshot exact channels, refresh, or roll back.
- `scripts/bootstrap.sh`: compatibility entrypoint to the provisioner.
- `stow-source/shell/`: VPS-native Zsh and prompt configuration.
- `scripts/status.sh`: existing read-only Codex/OpenCode status report.

## Developer tools

The complete Guix profile includes Babashka for lightweight Clojure scripts,
GitHub CLI, and `uv` for isolated Python workspaces. The Qiskit/PennyLane environment is
project-local instead of expanding the global profile. Create or refresh it with
`bash vps-ubuntu/scripts/install-quantum-python.sh`. Apply the full manifest
after pulling changes:

```bash
sudo -H /root/.config/guix/current/bin/guix package \
  --manifest="$PWD/vps-ubuntu/guix/manifest.scm" \
  --profile=/root/.guix-profile
```

The VPS Stow package supplies low-noise tmux defaults, a minimal Neovim setup,
and a small Emacs configuration using Evil mode. `gh` is installed in the
complete Guix profile; authenticate interactively with `gh auth login` and
choose SSH as the Git transport.

## Ubuntu release upgrades (quantum readiness)

The base OS is upgraded in place with a documented, reusable runbook so the same operation can
be repeated on the AWS VPS and future hosts. See
[`UBUNTU-26.10-UPGRADE.md`](./UBUNTU-26.10-UPGRADE.md) for the full runbook (this VPS was moved
`26.04 LTS -> 26.10 "Stonking Stingray"` on 2026-12-09 for quantum readiness).

```bash
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --policy      # LTS-first rule + host recommendation
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --preflight   # read-only report
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --run --interim  # after clearing reboot gate
sudo bash vps-ubuntu/scripts/upgrade-ubuntu-release.sh --verify      # after final reboot
```

**Policy — LTS first, interim only as a last resort.** Always stay current, but prefer the newest
quantum-ready **LTS**; use a short-life **interim** release only when quantum readiness is needed
and no quantum-ready LTS exists yet (the 26.10 case). Then plan the hop to the next LTS. `--policy`
prints this and a per-host recommendation.

Two reboots are expected: one **before** the upgrade (clears `/var/run/reboot-required`, which is
the real reason a new release "does not appear"), and one **after** (boots the new kernel). Keep
the provider console/VNC open. Interim releases (like 26.10) need `--interim` (`Prompt=normal`).

## Guix maintenance and reproducibility

Use `sudo bash vps-ubuntu/scripts/guix-maintenance.sh status` to inspect Guix state, `snapshot` to write the exact revisions from `guix describe -f channels` to `guix/channels.lock.scm`, `refresh` for a deliberate channel update, or `rollback` to return the Guix command profile to its previous generation. Commit the generated lock file after a successful trusted pull. These operations do not require a server reboot. Logs are appended to `/var/log/qimono-guix-maintenance.log`.

## Safety and scope

- No API keys or MongoDB credentials belong in Git.
- The provisioner never prints environment values or auth files.
- The Porketo API is deployed loopback-only. Atlas credentials and any public
  proxy exposure remain separately configured.
- code-server runs under its own `codeserver` account on `127.0.0.1:13337`
  with password authentication. Access it through an SSH local forward; read
  its password locally from `/etc/qimono-code-server/config.yaml`. It is
  disabled at boot and can be stopped with `systemctl stop qimono-code-server`.
