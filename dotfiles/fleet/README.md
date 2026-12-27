# qimono fleet bootstrap — `curl -fsSL https://qimono.online/install | sh`

One URL to take a **brand-new machine** from nothing to a working Qimono dev box,
no package manager or git setup required (the "chicken-and-egg" solver).

## Entrypoints

| Platform | Command | Dispatches to |
|----------|---------|---------------|
| Linux (Ubuntu) | `curl -fsSL https://qimono.online/install \| sh` | `fleet/guix.sh` |
| macOS | `curl -fsSL https://qimono.online/install \| sh` | `fleet/brew.sh` |
| Windows (no WSL) | `irm https://qimono.online/install.ps1 \| iex` | `fleet/winget.ps1` |

**Raw URLs before DNS is wired** (same files, served by GitHub):

  https://raw.githubusercontent.com/qimono-repos/dotfiles/trunk/fleet/install
  https://raw.githubusercontent.com/qimono-repos/dotfiles/trunk/fleet/install.ps1

The bash entrypoint self-fetches the whole `fleet/` kit (via the repo tarball) to
`~/.qimono/fleet` and runs the per-OS bootstrap — so the kit is on-disk for
inspection and reruns.

## Why it solves the chicken-and-egg

A fresh machine has **no** package manager, **no** git, **no** dotfiles. The
bootstrap installs only the minimum needed to fetch the dotfiles repo, then
hands off — the heavy lifting stays in the existing per-pack scripts:

1. **Linux:** `apt`-installs `curl git zsh tar` → clones the **public** repo over
   HTTPS (no auth) → detects the pack → **Guix-first** binary install (sudo) →
   runs the pack's `bootstrap.sh`.
2. **macOS:** ensures Xcode CLT → installs **Homebrew** (`NONINTERACTIVE=1`) →
   `brew bundle` → clones repo → **gates on macOS 26 Tahoe + Apple Silicon** →
   hands off to the `darwin` pack: stow shell, **Apple `container`** + Podman,
   the `qi-dev` container machine (Debian+systemd), and the Guix-in-container
   bootstraps. (Guix runs *inside* the machine — no native macOS Guix.)
3. **Windows:** ensures winget → `winget import` → clones repo — *no WSL,
   full PowerShell*.

Because the repo is **public**, no SSH key / token is needed to fetch it. The
`.ssh/config` key is only used *after* bootstrap, for pushes.

## Rules / invariants

- **Public repo by design.** The bootstrap always clones over HTTPS. Keep
  secrets out of the public tree; keys live under `~/repos/.../.ssh` in
  private storage, not this repo.
- **Thin entrypoints, reuse the packs.** `fleet/` never duplicates pack
  scripts (`install-guix-binary.sh`, `finish-guix-binary.sh`,
  `bootstrap.sh`, `stow-apply.sh`); it only fetches and orchestrates.
- **Idempotent.** Safe to re-run anywhere; nothing is force-clobbered.
- **Per-OS manager:** Linux → Guix-first; macOS → Homebrew (host) + Guix *inside*
  the Apple container machine; Windows → winget.

## Files

| File | Role |
|------|------|
| `install` | bash `curl\|sh` entrypoint (Linux + macOS dispatch) |
| `install.ps1` | PowerShell `irm\|iex` entrypoint (Windows) |
| `guix.sh` | Linux/Ubuntu: apt prereqs → clone → Guix-first → pack bootstrap |
| `brew.sh` | macOS: Xcode CLT → Homebrew → `brew bundle` → clone → darwin pack |
| `winget.ps1` | Windows: execpolicy → winget import → clone |
| `Brewfile` | macOS Homebrew manifest |
| `winget.json` | Windows winget import manifest |
| `QA/` | per-OS checklists (Human + AI) |
| [`SSH-POST-QUANTUM.md`](SSH-POST-QUANTUM.md) | Fleet bar for SSH clients: OpenSSH 10, `mlkem768x25519-sha256` first |
| [`../vps-ubuntu/UBUNTU-26.10-UPGRADE.md`](../vps-ubuntu/UBUNTU-26.10-UPGRADE.md) | Fleet OS baseline: reusable two-reboot Ubuntu release upgrade (quantum readiness) for VPS hosts |
| `../darwin/` | macOS pack: shell stow, container, Podman, Guix-in-machine |

## Test locally before pushing

```bash
# Dry-run the bash entrypoint without touching the system:
bash fleet/install -- --dry-run     # fetches kit to ~/.qimono/fleet, prints plan

# Syntax checks
bash -n fleet/install fleet/guix.sh fleet/brew.sh
# PowerShell (if available):
#   pwsh -Command " [System.Management.Automation.Language.Parser]::ParseFile('fleet/install.ps1',[ref]$null,[ref]$null)"
```

## DNS/redirect setup (registrar side — you apply this, I can't touch it)

For `qimono.online/install` and `qimono.online/install.ps1` to work, add a
redirect from the apex (or `www`) to GitHub. Two options:

**Option A — GitHub Pages (recommended):** point `qimono.online` at Pages.
```text
qimono.online.  CNAME  qimono-repos.github.io
```
Then create a `gh-pages` branch (or Pages from `trunk`) whose root has `install`
and `install.ps1` — or put GitHub Pages behind the repo with a
`_redirects`/301 to `raw.githubusercontent.com`. Apex CNAME requires your
registrar to support **CNAME flattening / ALIAS** (most do; otherwise use `www`).

**Option B — raw redirect:** some registrars let you URL-forward
`qimono.online/install` → the raw GitHub URL above. Simpler, but depends on the
registrar's forwarder (often a 302 frame/page).

**Caveat:** `raw.githubusercontent.com` serves `Content-Type: text/plain`, so a
bare `curl | sh` works, but a browser hitting `/install` will show text unless
you wrap it in Pages (which lets you set the right headers) — hence Option A is
cleanest for a "branded" installer.

After wiring DNS, verify:
```bash
curl -fsSL https://qimono.online/install | head -5   # should show the script
```

## SSH clients

Windows 11 machines (x64 and ARM64) get an OpenSSH 10 client from
[`../windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1`](../windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1).
Linux and macOS use the same acceptance test, described in
[`SSH-POST-QUANTUM.md`](SSH-POST-QUANTUM.md). The bootstrap scripts do not
install that client yet.

## Local-first operational telemetry (Qimono27)

- `sh scripts/fleet-health.sh`: macOS and Linux/Guix/Omarchy-compatible host snapshot (run from repository root).
- `powershell -File scripts/fleet-health.ps1`: Windows 11 host snapshot.
- `sh scripts/fleet-monitor.sh 300`: foreground Unix logger, Ctrl+C to stop. Default file: `$XDG_STATE_HOME/qimono/fleet-health.log` or `~/.local/state/qimono/fleet-health.log`. Rotate manually; do not commit logs. On Windows, use repeated manual snapshots until a scheduled logging policy is designed.

No bootstrap integration, auto-upload, or privileged changes. Battery runtime depends on firmware and workload; absent sensors are not zero battery. ICMP and example.com HTTPS checks are separate signals, neither guarantees availability of MIT/GitHub/AI services. Network checks contact public endpoints. Test on each physical host, not merely a container. Scripts are initial untested-on-fleet implementations.

December transition goals: one native Guix System citizen host plus removable rescue lobby; stage Omarchy replacement of Ubuntu only after backups, hardware/architecture compatibility checks and rollback validation. Existing Ubuntu bootstrap and lobby recovery instructions remain operational until replacement is tested. Offline clones, reference materials and notebooks are the outage fallback.

## Quantum-ready security

- [FAIL-FAST-PQ.md](FAIL-FAST-PQ.md): post-quantum only, no fallback; check with `vps-ubuntu/scripts/check-pq-fail-fast.sh`.
- [OMARCHY-2027.md](OMARCHY-2027.md): Omarchy joins the fleet on 2027-01-01 (brainstorm).
