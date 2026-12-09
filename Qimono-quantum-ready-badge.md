# Qimono Quantum-Ready Badge

Other developers can “win” the Qimono quantum-ready badge with minimal effort by composing with FIDI utilities.

## What the badge claims

"Quantum-ready" here means **quantum-safe supply chain**: nobody, including
someone with a future quantum computer, can make Guix install a release that
Qimono (TM), or the badge holder, did not sign.

It does not claim that the software runs quantum algorithms (that is the
separate *quantum-capable* label, proposed in
`docs/proposals/label-quantum-capable.md`), and it does not yet claim anything
about the cryptography the software itself uses at runtime (that is the
proposed level 2, `docs/proposals/badge-level-2-quantum-safe-in-use.md`).

## Level 1: post-quantum signed releases (adopted 2026-12-09)

Level 1 is judged under the **Q-day game** (`docs/threat-model-qday.md`): a
quantum computer exists today and everything harvestable has been harvested.
Classical cryptography counts for nothing, and a missing piece is a failure,
never a fallback.

A package is at level 1 when all of these hold:

1. **Post-quantum key.** The release is signed with an OpenPGP key whose
   signing algorithm is ML-DSA-65+Ed25519 (RFC 9980 composite, OpenPGP v6 /
   RFC 9580 profile).
2. **Pinned certificate.** The verifying certificate is pinned in the channel
   (for FIDI itself: `(fidi packages keyring)`), so a signature made by any other
   key fails, classical or not.
3. **Signed artifact, not a tree.** The package's source is a release tarball
   with a detached signature, wrapped with `pqc-verified-origin`.
4. **Hard fail.** Verification runs inside the Guix derivation with a
   post-quantum capable `sequoia-sq` (OpenSSL backend); a failure stops the build.
5. **Visible in the graph.** The dependency on the FIDI utility is declared,
   so the guarantee shows up in the package graph.
6. **Built from source.** The check builds with `--no-substitutes`: a
   substitute would deliver the "verified" output without running the
   verification, and substitute signatures are classical.
7. **Attested foundation.** The Guix revision and the channel commit in use
   carry ML-DSA attestations of their SHA-256 content
   (`docs/proposals/channel-pqc-attestation.md`, now required).

## How to qualify

```scheme
(use-modules (fidi packages utilities))

(source
 (pqc-verified-origin "mytool-1.0.tar.gz"
   (origin (method url-fetch) (uri ".../mytool-1.0.tar.gz") (sha256 (base32 "...")))
   (origin (method url-fetch) (uri ".../mytool-1.0.tar.gz.sig") (sha256 (base32 "...")))
   #:certificate (plain-file "mytool-release.cert" %mytool-certificate-text)))
```

## How to check

- `fidi check` (or the MCP tool `fidi_is_quantum_ready`) computes the status of the FIDI suite.
- Tamper test: change one byte of the tarball; `guix build` must fail.

## Why a badge?

FIDI is designed as a protocol, not only an application. Projects that include the verification utility inherit the quantum-ready property and can display the badge.

## Future

- Level 2 and the quantum-capable label: see `docs/proposals/`.
- A small badge image with public criteria on www.qimono.online.
