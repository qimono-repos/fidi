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
| Channel PQC attestation | proposal for P4 | **required for badge level 1**, P1 |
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
