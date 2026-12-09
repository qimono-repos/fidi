# Proposal: post-quantum attestation of the channel itself

Status: **required for badge level 1** since 2026-12-09 (Q-day game,
`../threat-model-qday.md`). Answers the question "the channel's own commits
are only protected by classical signatures; how do we close that gap?"

## The gap

`guix pull` authenticates every commit of an authenticated channel against
the OpenPGP keys in `.guix-authorizations`. Guix implements this with its own
OpenPGP code, which supports classical algorithms (Ed25519) and no ML-DSA. So
the package **definitions** FIDI ships (which URL, which hash, which pinned
certificate) are protected classically. A forger with a quantum computer could,
in principle, forge a channel commit that pins a different certificate.

Release tarballs are already post-quantum (level 1). This proposal covers the
channel.

## Three layers, from today to upstream

1. **Today, already decided:** packages build from signed tarballs and the
   certificate is pinned in the channel. An attacker must forge a channel
   commit (classical) to swap the certificate. Under the Q-day game that is not
   enough: with a quantum computer, forging Ed25519 is easy, so layer 2 is
   mandatory.
2. **Required (P1): a post-quantum channel attestation.**
   - At every channel release, compute the SHA-256 of `git archive` of the
     channel commit (avoids relying on git's SHA-1 object IDs) and sign a small
     manifest `{commit, tree_sha256, date}` with the ML-DSA release key.
   - Store manifests and signatures on a separate branch `attestations`
     (like Guix's `keyring` branch), so they never change the channel content.
   - `fidi check` and the MCP tool read `guix describe`, find the pulled commit
     of `qimono-guix-channel`, fetch its attestation, verify it with `sq`, and
     report `channel: pass/fail`.
   - `guix pull` does not enforce this, so FIDI does: `fidi check` fails
     (and `fidi` refuses to report level 1) without a valid attestation. The
     same mechanism pins and attests the Guix revision itself.
   - Trust on first use comes from the out-of-band certificate fingerprint
     (`../key-policy.md`), not from the classical channel introduction.
3. **Upstream, long term:** contribute ML-DSA support to the OpenPGP code
   Guix uses for channel authentication (and, separately, research whether
   `guix archive` can sign substitutes with ML-DSA now that libgcrypt 1.12 has
   it). That would make `guix pull` itself post-quantum. A good portfolio
   contribution, and a long road.

## Open questions

- Attest every commit (automation needed, key offline makes that hard) or only
  tagged channel releases (fits the offline key)? Proposal: tagged releases.
- Should `fidi-suite` refuse to report level 1 when the channel attestation
  fails, or report it as a separate line? Proposal: separate line until it is
  proven in practice.
