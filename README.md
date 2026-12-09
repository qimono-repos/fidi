![FIDI Logo](fidi-logo.png)
# FIDI — A quantum-ready software suite by Qimono

**A Guix package suite with Sequoia-backed post-quantum signature validation and an MCP interface.**

FIDI brings together a suite of Guix packages whose software signatures can be validated through Sequoia. Its validation process checks the packages included in the suite and succeeds only when every included package has a valid post-quantum signature from the pinned Qimono (TM) release key.

FIDI also exposes this capability through an MCP server, allowing users and AI agents to ask whether the package suite is quantum-ready, trigger the validation, and receive the result in natural language.

> **Design basis: the Q-day game** ([docs/threat-model-qday.md](docs/threat-model-qday.md)):
> assume a quantum computer exists today and everything harvestable is already
> harvested. Classical cryptography counts for nothing; fail fast, never fall back.
>
> **Status (2026-12-09, Paramaribo UTC-3): badge level 0, honestly.**
> The verification machinery is real, but the Qimono (TM) release key has not
> been generated yet and no release has been signed, so `fidi check` answers
> "Not yet" with the reasons. See [docs/plan.md](docs/plan.md).

## About the name

FIDI takes its name from the Esperanto verb **fidi**, meaning **to trust**, **to rely on**, or **to have confidence in**.

Esperanto infinitive verbs end in `-i`:

- **fid-**: the root associated with trust
- **-i**: the infinitive ending
- **fidi**: to trust

FIDI names an action rather than an abstract concept. Trust is something the suite puts into practice through verifiable package signatures.

## The FIDI claim

**Software whose origin and integrity are validated for quantum-readiness, and whose status can be checked at any time.**

"Quantum-ready" in FIDI means **quantum-safe**: each release is signed with an
ML-DSA-65+Ed25519 key (OpenPGP, RFC 9980), a signature a future quantum
computer cannot forge, and Guix refuses to build the package unless that
signature verifies. The exact criteria are in
[Qimono-quantum-ready-badge.md](Qimono-quantum-ready-badge.md).

## The suite

| Member | What it is | Language | Guix package |
|---|---|---|---|
| FIDI | trust layer: verifier, suite check, MCP server, Guix utilities | Guile | `fidi` |
| [ARANGXU](arangxu/README.md) | lowest-energy arrangements: H2 ground state with exact diagonalization and VQE (fleet routing with QAOA next) | Python (NumPy, SciPy) | `python-arangxu` |

`fidi-suite` installs every member and builds only when every member verifies.

ARANGXU is also **quantum-capable** (it runs quantum algorithms on a simulator).
That is a different property from quantum-safe; see
[docs/proposals/label-quantum-capable.md](docs/proposals/label-quantum-capable.md).

## Repository layout (monorepo, branch `trunk`)

```
.guix-channel, .guix/modules/fidi/packages/   the Guix channel (Guile)
guile/fidi/                                   FIDI runtime: suite check, MCP server
bin/fidi                                      command line: fidi check | fidi mcp
arangxu/                                      ARANGXU, a suite member (Python)
keys/                                         public release certificate (no secrets, ever)
docs/                                         plan, key policy, release, licensing, proposals
tests/                                        Guile tests
```

## Sequoia-backed validation

FIDI uses Sequoia's OpenPGP tooling (`sequoia-sq`) as the foundation of its validation workflow.

- `pqc-verified-origin` (in `(fidi packages utilities)`) wraps a release tarball and its detached signature in a derivation that runs `sq verify` against the pinned certificate. Hard fail: if verification fails, nothing builds.
- Packages build from **signed release tarballs**, not from the channel's working tree, because Guix authenticates channel commits with classical signatures only.
- Post-quantum verification needs Sequoia's OpenSSL backend (OpenSSL 3.5 or later). Guix's own `sequoia-sq` uses Nettle, so FIDI ships a `sequoia-sq-pqc` variant (phase P1, [spec](docs/proposals/sequoia-sq-pqc-package.md)).

FIDI is an independent Qimono project that uses Sequoia tooling.

## The FIDI MCP (Guile)

`fidi mcp` is a Model Context Protocol server written in Guile directly against
the protocol (JSON-RPC 2.0 over stdio, revision 2025-11-25 lifecycle). Tools:

| Tool | Does |
|---|---|
| `fidi_is_quantum_ready` | computes the badge status of the whole suite, with reasons |
| `sq_version`, `sq_inspect`, `sq_verify` | the Sequoia CLI, made agent-reachable (`sq_verify` is hard fail) |
| `arangxu_chem_h2`, `arangxu_chem_scan` | ARANGXU chemistry results as JSON |

Example MCP client entry:

```json
{ "command": "fidi", "args": ["mcp"] }
```

From a checkout: `bin/fidi mcp` (needs `guile` and `guile-json`; set
`FIDI_ARANGXU="python3 -m arangxu"` and `PYTHONPATH=arangxu/src` to run ARANGXU
from source).

## Guix channel

This repository is a Guix channel. Recommended name when you add it:

```scheme
(channel
  (name 'qimono-guix-channel)
  (url "https://github.com/qimono-repos/fidi.git")
  (branch "trunk"))
```

A channel introduction (first signed commit and key fingerprint) will be
published with the first release, after the key ceremony.

## Public key

The release certificate is embedded in the channel
(`(fidi packages keyring)`) and published at
`https://www.qimono.online/fidi/keyring.pgp`. Its fingerprint is listed on
www.qimono.online and in this README, two independent places. The secret key
lives offline on an encrypted SD card and is only used inside the Guix lobby
([docs/key-policy.md](docs/key-policy.md)).

## Qimono quantum-ready badge

FIDI is designed so other developers can win the **Qimono quantum-ready badge**
with minimal effort: wrap your source with `pqc-verified-origin`, sign your
release with a post-quantum key that `sq verify` accepts, and the quantum-ready
property becomes part of the package graph.

## Licence

AGPL-3.0-or-later for the whole repository ([LICENSE](LICENSE),
[docs/licensing.md](docs/licensing.md)).

## FIDI — by Qimono

FIDI is part of the Qimono ecosystem.

**Trust, made verifiable.**
