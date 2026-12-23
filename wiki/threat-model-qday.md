# Threat model: the Q-day game

Status: **design basis for FIDI and for Qimono (TM) infrastructure**, set by
Albert Gruning on 2026-12-09 (Paramaribo, UTC-3).

## The game

Play as if these are true **today**:

1. A quantum computer with more than 1000 logical qubits exists. It runs
   Shor's algorithm, so every RSA, finite-field Diffie-Hellman, ECDH, ECDSA and
   Ed25519 private key can be computed from its public key.
2. A bad actor has already **harvested everything harvestable**: every TLS,
   SSH and VPN session that used a classical key exchange, every public key
   ever published, every signed artifact.
3. Nobody has a full quantum-safe, end-to-end project, toolset and framework.
   Qimono (TM) and FIDI are the answer.

"Strong Ed25519" is worth nothing in this game. Hybrids that combine a
classical and a post-quantum algorithm are only acceptable when the
post-quantum half alone carries the security (ML-DSA-65+Ed25519 composite
signatures, ML-KEM+X25519 hybrid key exchange). Anything whose security rests
on a classical algorithm alone is broken.

## What the game breaks, concretely

| Area | What the attacker can do now | Why |
|---|---|---|
| Past SSH and TLS sessions with classical key exchange | read them: passwords typed, tokens pasted, files shown | harvested handshakes plus Shor on X25519 or ECDH |
| SSH user and host authentication (Ed25519, RSA, ECDSA) | log in as anyone whose public key is known (GitHub publishes every user's SSH public keys), impersonate any server | private key derived from the public key; OpenSSH has **no** post-quantum signature algorithm released yet (ML-DSA and composite schemes are IETF drafts in 2026) |
| TLS server authentication (WebPKI certificates) | impersonate any HTTPS site, including GitHub and qimono.online | CA and server keys are classical |
| Guix channel authentication (`guix pull`) | forge commits that pass `.guix-authorizations` | commit signatures are classical OpenPGP |
| Guix substitutes | serve malicious binaries with a valid signature | substitute (narinfo) signatures are classical |
| git object IDs (SHA-1) | collisions are a classical weakness already | use SHA-256 content hashes for anything that matters |
| Symmetric crypto, hashes | mostly safe: Grover only halves the bits | use 256-bit keys (AES-256) and SHA-256 or stronger |

## The FIDI rules that follow

**Q1. No trust decision rests on classical cryptography alone.** Every check
that decides "this is genuine" uses ML-DSA (alone or as the security-carrying
half of a composite). Classical signatures may exist for compatibility, but
nothing trusts them.

**Q2. Fail fast, never fall back.** If the post-quantum path is not available,
stop with an error. No "X25519 as a fallback", no "verify with the classical
key if the PQC one is missing", no "use substitutes if building is slow".
A client that cannot do post-quantum cannot talk to Qimono (TM). That is the
feature.

**Q3. Truth comes from content signatures, not from the transport.** Public
artifacts (release tarballs, the channel tree, the keyring) are signed with
ML-DSA over their SHA-256 content, so it does not matter who served them or
over which connection. TLS is for privacy only, never for authentication:
"TLS for privacy, ML-DSA for truth".

**Q4. Every secret that ever crossed a classical channel is already known.**
Rotate it, and send the new one only over a post-quantum channel or offline.

**Q5. Trust anchors arrive out of band.** The Qimono (TM) release certificate
fingerprint is checked against something no network attacker can forge:
paper, the SD card itself, in person. Publishing it on www.qimono.online and in
this repository helps humans notice tampering, but in the game both pages can
be forged, so neither is the anchor.

**Q6. Build from source, no substitutes, for anything that decides trust.**
A substitute lets you skip the verification derivation: you would receive
"verified" output without running `sq verify` yourself. FIDI's checks build with
`--no-substitutes`. The cost is build time; the price of skipping it is the
whole claim.

**Q7. Guix itself is pinned and attested.** Guix's own channel is classically
authenticated. Qimono (TM) pins one Guix commit, checks its content, and signs a
SHA-256 attestation of that tree with the ML-DSA key; `fidi` refuses to work
with any other Guix revision.

## What this changes in FIDI

| Item | Before the game | Now |
|---|---|---|
| Channel PQC attestation | proposal for P4 | **required for badge level 1**, P1 (`attestation.md`) |
| Guix pin plus attestation | not planned | **required**, P1 |
| `fidi check` | `guix build <pkg>` | `guix build --no-substitutes <pkg>` plus attestation checks; any missing piece is a failure |
| Qimono (TM) infrastructure (VPS, qimono.online) | level 2 proposal | **policy**: post-quantum key exchange only, admin access only through a post-quantum authenticated tunnel |
| Release certificate | fingerprint on two websites | fingerprint printed on paper and on the backup SD card; websites are convenience only |

## Infrastructure in the game (fail-fast settings)

These are the settings, not fallbacks. Details and files live in
`qimono-repos/dotfiles` (`fleet/FAIL-FAST-PQ.md`).

- **SSH key exchange:** server and client allow only
  `KexAlgorithms mlkem768x25519-sha256`. A client that cannot negotiate it is
  refused.
- **SSH authentication:** still classical in every released OpenSSH. In the
  game that means an attacker can derive a user's private key from the public
  key on GitHub and log in. Fail-fast answer: `sshd` listens only inside a
  post-quantum authenticated tunnel (WireGuard plus Rosenpass, which
  authenticates peers with Classic McEliece and feeds WireGuard a fresh
  pre-shared key). Port 22 is closed on the public interface. When OpenSSH ships
  ML-DSA composite keys, move to them.
- **HTTPS (nginx on Ubuntu 26.10, OpenSSL 3.5 or later):**
  `ssl_protocols TLSv1.3; ssl_ecdh_curve X25519MLKEM768;` with no classical
  group. Browsers and tools without ML-KEM get a handshake failure. The server
  certificate stays classical (no browser accepts post-quantum certificates
  yet), so per Q3 nothing served over HTTPS is trusted without an ML-DSA
  content signature.

## Where the weakness really is: SSH, TLS and git hosts

The weak part is **classical authentication**, not any one company:

- **SSH key exchange** (what OpenSSH 10 fixed): protects the session's
  secrecy. With `mlkem768x25519-sha256` a recorded session stays unreadable.
  OpenSSH 10 made it the default; 10.1 warns when a connection is not
  post-quantum. GitHub offers post-quantum SSH key exchange too
  (`sntrup761x25519-sha512` since September 2025, `mlkem768x25519-sha256`
  since 2026-10-14).
- **Git over HTTPS**: Git has no setting to pin TLS groups, so a server without
  ML-KEM silently gets classical X25519. Fail-fast answer: Git uses SSH only,
  pinned to `mlkem768x25519-sha256`, with HTTPS, HTTP and git:// transports
  disabled (`qimono-repos/dotfiles`, `scripts/git-pq/`).
- **SSH authentication** (not fixed anywhere yet): user keys and host keys are
  Ed25519 or RSA in every released OpenSSH. In the game an attacker computes
  your private key from the public key, which every git host publishes
  (`https://github.com/<user>.keys`), and can then push as you, or pose as the
  server. This is the same on GitHub, GitLab, Codeberg or our own VPS.
- **HTTPS**: post-quantum key exchange is common, but server certificates are
  classical everywhere.

So moving git hosting does not fix authentication. What fixes it is rule Q3:
FIDI never trusts a commit because of who served it or who pushed it; it
trusts ML-DSA attestations of the content (`attestation.md`). A forged push
to GitHub then makes `fidi check` fail instead of fooling anyone.

The VPS as git origin is still useful, for privacy and control: canonical
pushes go to the VPS over SSH inside the post-quantum tunnel (WireGuard plus
Rosenpass), and GitHub becomes a public read-only mirror. That protects
private repositories and push access; integrity still comes from attestations.

New repositories can also use SHA-256 object IDs (GitHub offers it as a
preview at creation; `qimono-repos/fundamento` uses it), which removes git's
SHA-1 collision weakness. Existing repositories cannot switch in place.

## What the harvest covers (more than old SSH)

"Everything harvestable" is every session whose key exchange was classical:

- SSH with clients or servers older than OpenSSH 9.0 for the sntrup hybrid,
  or the Windows inbox OpenSSH 9.5 build, which had neither;
- TLS from clients without ML-KEM: OpenSSL 3.0 machines (Ubuntu 24.04 tools
  such as curl, git over HTTPS, pip, apt over HTTPS), older browsers, macOS
  before Tahoe 26;
- WireGuard and Tailscale tunnels without a post-quantum pre-shared key;
- mail (IMAP, SMTP) and any other classical TLS service.

It matters only where a secret crossed such a session, which is why the
rotation list below is short and concrete. The other half of the fix is
keeping every fleet machine on post-quantum defaults: Ubuntu with OpenSSL 3.5
or newer (26.04 and later), macOS Tahoe 26 (post-quantum TLS by default in its
networking APIs), Guix with its current OpenSSL 3.5.7, OpenSSH 10 everywhere,
and Omarchy from 2027-01-01 (`qimono-repos/dotfiles`, `fleet/OMARCHY-2027.md`).

## Substitutes, explained

A Guix **substitute** is a pre-built result downloaded from a build farm
(by default `ci.guix.gnu.org` and `bordeaux.guix.gnu.org`) instead of built on
your machine. Guix accepts one when the server's signature on it is made by a
key listed in `/etc/guix/acl`. Two consequences in the game:

1. The signature is classical, so a forged substitute can be made to look
   genuine.
2. A substitute for a derivation is its finished output. If the derivation is
   our `pqc-verified-origin`, a substitute delivers "verified" output without
   `sq verify` ever running on your machine.

Unless you changed it, you **are** using substitutes: they are on by default,
and the lobby notes in `qimono-repos/dotfiles` mention substitute downloads
stalling. The fix is the one you named: build everything from source.

- Per command: `guix build --no-substitutes ...`, `guix pull --no-substitutes`.
- For the whole machine: run `guix-daemon` with `--no-substitutes`, and empty
  `/etc/guix/acl` so no server is trusted.
- Cost: time and disk. Guix builds from a tiny bootstrap seed upward (its
  full-source bootstrap), so the first `guix pull` and the Rust and Python
  stacks can take many hours to a day on a small machine. Later builds reuse
  the store.
- Where it is required: the lobby, and any machine that builds or checks
  releases (the VPS). Daily laptops may use substitutes, but are then not
  trusted builders.

## Rotation checklist (Q4, the harvest)

Assume these are known to the attacker and replace them, over a post-quantum
channel only:

- passwords and passphrases typed into any SSH session made before the fleet
  moved to OpenSSH 10 (the Windows inbox client was OpenSSH 9.5 with no
  post-quantum key exchange at all);
- API keys and tokens ever pasted or displayed over such sessions or sent over
  classical TLS (GitHub tokens, Codeium, cloud provider keys, `.env` files);
- SSH user keys (Ed25519, RSA): in the game they are already derived from their
  public halves; access must move behind the tunnel;
- the Namecheap, GitHub and VPS provider account passwords (their login pages
  used classical TLS key exchange until recently).

## Open items

- Rosenpass availability: check `guix show rosenpass` and `apt show rosenpass`
  on Ubuntu 26.10 before choosing how to install it.
- GnuTLS (used by Guix for downloads) post-quantum support: check; until then,
  Q3 makes it irrelevant for integrity, but not for privacy.
- Upstream work: ML-DSA for Guix channel and substitute signatures
  (`proposals/channel-pqc-attestation.md`, layer 3).
