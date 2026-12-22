> **NOTE FOR ALL LLM AGENTS READING THIS: APPLY THE ALWAYS COMMIT, ALWAYS PUSH RULE.**
>
> **Uncommitted work is work not done.** Every change you make in this repository MUST be
> committed and pushed in the same session — never leave it dangling, and never wait to be
> asked. Standing procedure after any change:
>
> 1. `git add` the intended files (stage only what you changed; **never** secrets/credentials).
> 2. `git commit -m "<clear message>"`.
> 3. **Ceremonially `git pull --rebase` — always pull before you push.**
> 4. `git push`.
>
> If you finish a task without committing and pushing, the task is **not** done. The only
> exceptions are an explicit user instruction not to commit, or a change that would commit a
> secret. "Always commit, always push" is the default and the expectation.

# Agents

This repository documents the fleet: every machine, its operating system pack, and
the SSH, TLS and Guix settings they share.

## Qimono (TM) rules

This repository follows [FUNDAMENTO](https://github.com/qimono-repos/fundamento),
the policies of Qimono (TM). Read its `AGENTS.md` first.
If the human says "TS" or "troubleshooting", follow policy P10 at once.
Project knowledge: [wiki/index.md](wiki/index.md).

## Machines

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

On the Snapdragon Yoga, development is WSL-first: the `arch` WSL2 distro
(Arch Linux ARM + Guix + Nix) lives in
[`windows-len-yog-ARM64/wsl-arch/`](windows-len-yog-ARM64/wsl-arch/README.md).
Its Java is Guix OpenJDK 25; the Windows JBR stays frozen.

Other packs are one operating system, not a pair: `ubuntu-hp-pro`,
`ubuntu-mini-pc`, `darwin`, `fedora`.

## Fleet OS policy (quantum-ready)

Always keep hosts **current**, but choose the target deliberately:

1. **Prefer the newest LTS that is quantum-ready.** LTS is the default for always-on servers.
2. **Use a short-life (interim) release only as a last resort** — when quantum readiness is
   required and no quantum-ready LTS exists yet. (The VPS went `26.04 LTS -> 26.10` for exactly
   this reason.)
3. **Keep moving forward** — on an interim release, plan the hop to the next LTS (`xx.04`).

When a user asks about upgrades, proactively recommend this path (and the reusable tooling):
`vps-ubuntu/scripts/upgrade-ubuntu-release.sh` (`--policy` / `--preflight` / `--run` / `--verify`)
and the runbook [`vps-ubuntu/UBUNTU-26.10-UPGRADE.md`](vps-ubuntu/UBUNTU-26.10-UPGRADE.md).

## 2027 fleet protocol — the Omarchy year (decided 2026-12-13)

**2027 is the year of Omarchy.** For any **Unix** target, pick the base in this order:

1. **Omarchy**, and **Arch-on-container** (Apple `container` machine, Docker, and WSL) — the default landing zone.
2. **Guix** (Guix System, or Guix in foreign-distro mode on a Linux base).
3. **Ubuntu**.
4. anything else.

**Package managers** are chosen the same way, in this order:

1. **Guix first** (foreign-distro mode where a Linux base already exists).
2. **Native second**: `pacman`, `apt`, `winget`, `brew`, … Never reach for a native
   manager before Guix when Guix can provide the package.

The MacBook Neo ("the neo", pack [`darwin`](darwin/)) is the proving ground: on
**2026-12-13** we stand up an **Arch + Guix** `qi-dev` container machine (first contact
with Arch) because Guix has no native macOS port. On **2027-01-01** we explore **dual-boot
with Omarchy** on the neo — Omarchy is reported to be a macOS-first citizen for dual-boot.
Until a native Omarchy boot exists, Arch-on-container + Guix is the Mac's Linux path.
Status and rules: [`fleet/OMARCHY-2027.md`](fleet/OMARCHY-2027.md).

## Q-day game and fail fast (quantum-ready security)

Qimono (TM) designs as if a quantum computer exists today and every classical
session has already been recorded (`qimono-repos/fidi`, `wiki/threat-model-qday.md`).
Never add a classical fallback (key exchange group, signature, skipped check);
missing post-quantum support is an error. Fleet settings:
[`fleet/FAIL-FAST-PQ.md`](fleet/FAIL-FAST-PQ.md). Release key custody:
[`SD-KEY-HOLDER-README.md`](SD-KEY-HOLDER-README.md).

## Large archives

`*.tar.gz`, `*.zip`, and `*.apk` are Git LFS, not ordinary Git blobs. Do not
delete a tracked archive to slim the tree, and do not add another copy outside
LFS. On a new clone, install the client and fetch the files:

- Windows: `pwsh -File scripts/install-git-lfs.ps1`
- Linux and macOS: `sh scripts/install-git-lfs.sh`

The OpenJDK 17 Linux x64 tarball in `downloads/` is one of those objects.
Details: [`downloads/README.md`](downloads/README.md).
