# Attestations: what they are and how FIDI uses them

Status: specification v1 (2026-12-09, Paramaribo UTC-3). Required for badge
level 1 (`plan.md`, D13). Implementation: phase P1.

## The word

An **attestation** is a signed statement that something is true. A notary's
stamp on a document is an attestation: the notary does not write your
contract, the notary signs a statement "this is the document that was shown to
me, on this date".

A signature on a file says "I made this file". An attestation says "I state
this fact about that thing". FIDI's attestations state:

> "The Guix source tree whose content hash is X, at commit Y, is the one
> Qimono (TM) uses."

and the statement is signed with the ML-DSA release key.

## Why we need them (the gap, in one picture)

```
guix pull ──► downloads Guix's git history
           ──► checks every commit against Guix's .guix-authorizations
               (OpenPGP signatures: RSA / Ed25519 = classical)
```

In the Q-day game an attacker can compute those classical private keys, so
they can produce commits that `guix pull` accepts. The same holds for the FIDI
channel's own commits. Release tarballs are already safe (ML-DSA signatures,
`pqc-verified-origin`), but the **code that decides what to build** (Guix
itself and the FIDI channel) is protected only classically.

An attestation closes that gap without changing Guix: we compute a SHA-256
fingerprint of the exact source tree, sign a statement about it with ML-DSA,
and refuse to work with any tree whose fingerprint does not match.

## What gets attested

| Subject | Attested when | Effect |
|---|---|---|
| Guix itself (one pinned commit) | when Qimono (TM) moves to a new Guix revision | `fidi check` fails unless the Guix in use is exactly that tree |
| The FIDI channel (one commit per channel release) | at every channel release tag | `fidi check` fails unless the channel in use is an attested tree |

## The tree hash (why not just the commit ID?)

Git names commits with SHA-1 (this repository) or SHA-256 (newer
repositories). SHA-1 has practical classical collision attacks, and a commit ID
is only as strong as its hash. So the attestation carries our own hash of the
content:

1. List every file in the commit with its mode: `git ls-tree -r --full-tree <commit>`.
2. For each file, compute SHA-256 of its bytes (`git cat-file blob <id> | sha256sum`).
3. Build a manifest: one line per file, `<mode> <sha256> <path>`, sorted by
   path (byte order), each line ending in `\n`.
4. `tree_sha256` = SHA-256 of that manifest.

Anyone can recompute it with standard tools, and it does not trust SHA-1 for
content: a collision that swaps a file changes our SHA-256.

## The statement (format `qimono.attestation/1`)

```json
{
  "schema": "qimono.attestation/1",
  "subject": {
    "name": "guix",
    "url": "https://git.savannah.gnu.org/git/guix.git",
    "commit": "28f81558522962614fdb46f8e6baa3d7f0c36340",
    "tree_sha256": "<64 hex characters>"
  },
  "claim": "pinned-revision",
  "checked_via": ["savannah", "codeberg-mirror"],
  "signer_fingerprint": "<fingerprint of the Qimono (TM) release key>",
  "date": "2026-12-10T10:00:00-03:00"
}
```

Detached signature: `<name>-<commit>.json.sig`, made with
`sq sign --signer <FINGERPRINT> --signature-file ...` in the lobby.

Storage: a separate branch `attestations` of this repository, so attestations
never change the channel content:

```
attestations/
  guix/28f81558522962614fdb46f8e6baa3d7f0c36340.json
  guix/28f81558522962614fdb46f8e6baa3d7f0c36340.json.sig
  fidi/<commit>.json
  fidi/<commit>.json.sig
```

## The two-path rule (making the statement worth signing)

The attestation is only as good as the tree that was hashed. If the machine
that fetched Guix was fed a forged tree, signing its hash would bless the
forgery. So before the key holder signs:

1. Fetch the commit over **two independent paths** (for example Savannah from
   the VPS, and a public mirror from a fleet laptop on another network).
2. Compute `tree_sha256` on both machines.
3. Sign only if both hashes are equal. Write both paths in `checked_via`.

An attacker now has to forge both paths at once, for us specifically.

## The workflow

| Step | Where | What |
|---|---|---|
| 1 | VPS and one laptop | fetch the commit, compute `tree_sha256`, compare |
| 2 | any machine | write the statement JSON, copy it to the transfer stick |
| 3 | Guix lobby (offline) | `sq sign` the statement with the release key |
| 4 | any machine | push statement and signature to the `attestations` branch |
| 5 | every machine, always | `fidi check` reads `guix describe`, recomputes `tree_sha256` of the checkouts it uses, verifies the signature with the pinned certificate; any mismatch is a failure |

Pinning the revision for daily use: a `channels.scm` with the attested Guix
commit and `guix time-machine -C channels.scm -- ...` (or `guix pull -C`), so
every machine runs the same, attested Guix.

## Honest limits

- `guix pull` itself still accepts classical signatures; FIDI enforces the
  attestation after the fact (fail fast: `fidi check` refuses), not inside
  `guix pull`. Upstream ML-DSA support in Guix is the long-term fix
  (`proposals/channel-pqc-attestation.md`, layer 3).
- An attestation says "this is the tree we use", not "we reviewed every line
  of Guix". It pins and detects; it does not audit.
- The very first trust comes from the release certificate fingerprint on paper
  (`key-policy.md`).
