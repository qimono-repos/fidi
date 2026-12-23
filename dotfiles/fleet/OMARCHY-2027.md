# Omarchy joins the fleet: brainstorm for 2027-01-01

Start date: **1 January 2027** (Paramaribo, UTC-3). Written 2026-12-09.
Status: **DECIDED 2026-12-13** — the 2027 fleet protocol now lives in
[`../AGENTS.md`](../AGENTS.md#2027-fleet-protocol--the-omarchy-year-decided-2026-12-13).

## The decision (2026-12-13)

For any **Unix** target, the base is chosen in this order:

1. **Omarchy**, and **Arch-on-container** (Apple `container` machine, Docker, WSL).
2. **Guix** (Guix System, or foreign-distro mode on a Linux base).
3. **Ubuntu**.
4. anything else.

And **package managers** in this order: **1 Guix, 2 native** (`pacman`/`apt`/`winget`/`brew`).

**The neo (`darwin`) is the proving ground**, in two steps:

- **2026-12-13 (tonight):** stand up an **Arch + Guix** `qi-dev` container machine on the
  MacBook Neo — first contact with Arch, and a working Guix (Guix has no native macOS
  port, so a Linux machine is the only way to have it on the neo).
- **2027-01-01:** explore **dual-boot with Omarchy** on the neo, since Omarchy is reported
  to be a macOS-first citizen for dual-boot. This is the bridge from "Arch in a container"
  to "Omarchy booted on hardware".


Omarchy is an opinionated desktop setup on top of **Arch Linux**. Arch changes
the quantum-ready picture compared with Ubuntu, Guix and macOS, mostly for the
better on versions and for the worse on package trust. The rules are the same
as everywhere (`qimono-repos/fundamento`: Q-day game, fail fast).

## What Arch gives us for free

- **Rolling release:** current OpenSSH (10.x) and OpenSSL (3.5 or newer) arrive
  without a release upgrade. No "interim release as last resort" dance like the
  VPS's 26.10 jump.
- **Post-quantum key exchange by default** in OpenSSH 10 (`mlkem768x25519-sha256`)
  and in OpenSSL-based TLS clients.

## What the Q-day game breaks on Arch

| Area | Problem | Idea |
|---|---|---|
| pacman package signatures | classical OpenPGP keys (packager keys): forgeable in the game | treat Arch packages as "base OS only"; anything Qimono (TM) installs comes from Guix plus the FIDI channel, verified with ML-DSA; follow Arch's work on new verification tooling (VOA) |
| AUR | no signatures at all, build scripts from anyone | not allowed for trust-relevant tools |
| Omarchy installer | installed by downloading a script over HTTPS (classical authentication) | pin the Omarchy git commit we install and attest it with the release key, like the Guix revision (FIDI `docs/attestation.md`) |
| mirrors | HTTPS with classical certificates | integrity comes from signatures (still classical, see first row); use few, known mirrors |
| WireGuard and Tailscale | Curve25519 handshake is classical | Rosenpass pre-shared keys (fleet/FAIL-FAST-PQ.md) |

## Day-1 checklist (draft)

- [ ] Install Arch plus Omarchy from a pinned, attested commit.
- [ ] Full-disk encryption with LUKS2 (symmetric, survives the game). Confirm what Omarchy's installer sets up.
- [ ] Install Guix as a second package manager; add `qimono-guix-channel`; no substitutes for trust-relevant builds.
- [ ] Apply `fleet/pq-only/ssh_config.d/10-qimono-pq-only.conf`; run the acceptance tests in `fleet/SSH-POST-QUANTUM.md` and `fleet/FAIL-FAST-PQ.md`.
- [ ] Browser: confirm X25519MLKEM768 is negotiated (`chrome://net-internals` or a test site); refuse classical-only sites for Qimono (TM) services.
- [ ] Machine pack in this repository (`arch-omarchy-<machine>/`) with evidence (`ssh -V`, `openssl version`, kex line).

## Open questions

- Which machine is first?
- Omarchy's default tools that talk to the network (sync services, password
  manager, browser): which of them are post-quantum today?
- Do we run the Guix lobby image on the Omarchy machine too, or keep the lobby
  on its own boot medium (recommended: own medium)?
