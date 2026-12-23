# scripts/git-pq: Git with post-quantum key agreement only

Policy P3 (`qimono-repos/fundamento`): non post-quantum key agreement is
forbidden. Zero fallback, fail fast.

| Machine | Command |
|---|---|
| Windows | `pwsh -ExecutionPolicy Bypass -File scripts\git-pq\git-quantum-ready.ps1` |
| macOS, Linux | `bash scripts/git-pq/git-quantum-ready.sh` |

Add `-CheckOnly` / `--check-only` to verify without installing or changing
anything.

## What it enforces

1. **Git with the 2026-11-10 security fixes**: 2.56.1, or the patched release of your series (2.55.1, 2.54.1, 2.53.1, 2.52.1, 2.51.3, 2.50.2). The list is one constant at the top of each
   script). Older or missing: installs it (winget `Git.Git` on Windows,
   Homebrew on macOS, Guix on Linux), then checks again.
2. **OpenSSH 10 or newer** as the ssh Git runs (Windows: Win32-OpenSSH 10
   from `windows-len-yog-ARM64/scripts/install-openssh-pqc.ps1` first, Git's
   bundled ssh second).
3. **Global Git config:**
   - `core.sshCommand` = that ssh with `-o KexAlgorithms=mlkem768x25519-sha256`
   - `protocol.https.allow`, `protocol.http.allow`, `protocol.git.allow` = `never`
   - `protocol.ssh.allow` = `always`
   - `url.git@github.com:.insteadOf` = `https://github.com/`
4. **Live proof:** an SSH handshake with github.com must negotiate
   `mlkem768x25519-sha256` (GitHub enabled it on 2026-10-14).

## Why HTTPS is switched off for Git

With OpenSSL 3.5, HTTPS clients offer `X25519MLKEM768` first, but also
classical groups. If a server lacks ML-KEM, the connection quietly becomes
classical. Git has no setting to pin TLS groups, so the only fail-fast option
is: Git talks SSH only, pinned to ML-KEM.

## Consequences (intended)

- Every Git host must be reached over SSH with your key, also for public
  repositories. Clones with `https://github.com/...` remotes keep working
  through the rewrite.
- Hosts that do not offer `mlkem768x25519-sha256` (or other `https://` hosts)
  are refused. That is the policy, not a bug.
- Tools that drive the git command over HTTPS (for example Homebrew taps)
  follow the same rule. Guix does not use the git command (it uses libgit2),
  so `guix pull` is not affected; its own transport is covered by the FIDI
  attestations.
