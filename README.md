# FIDI

**The quantum-ready libre suite: the Guix channel, its trust chain, and the members that ship with it.**

> The artwork is on its way: [QIM-49](https://linear.app/qimono-workspace/issue/QIM-49) adds `assets/fidi-mascots.png`.

The elephant holds the golden key, the hummingbird buzzes an alert to the watch on its trunk, the ant arranges molecules and routes, and the hermit crab carries the configuration scrolls. They pass the key along a chain.

A FIDI group of Qimono (TM): one Linear initiative, one monorepo, one wiki.

- **Linear initiative:** [FIDI](https://linear.app/qimono-workspace/initiative/fidi-06de30204be3)
- **Rules:** [FUNDAMENTO](https://github.com/qimono-repos/fundamento)

## What lives here

| Folder | Member | What it is | Mascot | Linear project |
|---|---|---|---|---|
| root | FIDI core | the Guix channel and the Guile runtime (this repository root) | Elephant (proposed) | [FIDI](https://linear.app/qimono-workspace/project/fidi-b76be12248fb) |
| [`arangxu/`](arangxu/) | ARANGXU | chemistry simulation and fleet routing engine | Ant (proposed) | [FIDI](https://linear.app/qimono-workspace/project/fidi-b76be12248fb) |
| [`specs/zumi/`](specs/zumi/) | ZUMI | post-quantum alerts you can feel, on the phone and the wrist | Hummingbird (proposed) | [ZUMI](https://linear.app/qimono-workspace/project/zumi-9eabf9395921) |
| [`dotfiles/`](dotfiles/) | dotfiles | the fleet: every machine, the Guix lobby, SSH and TLS settings | Hermit crab (proposed) | [dotfiles](https://linear.app/qimono-workspace/project/dotfiles-2cd38b72eaa3) |

Each member keeps its own README, `AGENTS.md` and `wiki/` in its folder. Their
full Git history came along: `git log -- <folder>` shows it.

## The name

**FIDI** is Esperanto for *to trust*.

## The mascots

- **Elephant** (FIDI core): holds the key and never forgets; elephants carry the world on the FUNDAMENTO turtle. Proposed on 2026-12-21; confirm it in STILo.
- **Ant** (ARANGXU): arranges molecules and routes. Proposed on 2026-12-21; confirm it in STILo.
- **Hummingbird** (ZUMI): buzzes (*zumi*). Proposed on 2026-12-21; confirm it in STILo.
- **Hermit crab** (dotfiles): its shell is its config, and it changes homes. Proposed on 2026-12-21; confirm it in STILo.

`dotfiles/downloads/` (vendored JDK, Android tools, .NET SDK and Gradle, stored in Git LFS) is not merged: those binaries stay in the archived `dotfiles` repository, and Q6 says build from source anyway.

## How this repository works

- **One monorepo per group.** No submodules, no subtrees: every member is a
  plain folder with its history merged in.
- **Agents start at** [AGENTS.md](AGENTS.md), then the [wiki](wiki/index.md).
- **Work is tracked in Linear**, never in a file (FUNDAMENTO P13). Put the
  issue key in the branch name (`qim-12-short-title`) and `Fixes QIM-12` in the
  pull request.
- **Anti-web** (FUNDAMENTO P8): every product here ships on a
  non-conventional screen, mobile first.

<!-- qimono-group -->
---

# FIDI core

![FIDI Logo](fidi-logo.png)
# FIDI — A quantum-ready software suite by Qimono

**A Guix package suite with Sequoia-backed post-quantum signature validation and an MCP interface.**

[![ci](https://github.com/qimono-repos/fidi/actions/workflows/ci.yml/badge.svg?branch=trunk)](https://github.com/qimono-repos/fidi/actions/workflows/ci.yml)
CI builds Sequoia `sq` 1.5.1 with OpenSSL 3.5 and proves on every push that an
ML-DSA-65+Ed25519 signature verifies, a tampered file is rejected and a
classical signature is rejected. CI is evidence, not trust: nothing built
there is released.

FIDI brings together a suite of Guix packages whose software signatures can be validated through Sequoia. Its validation process checks the packages included in the suite and succeeds only when every included package has a valid post-quantum signature from the pinned Qimono (TM) release key.

FIDI also exposes this capability through an MCP server, allowing users and AI agents to ask whether the package suite is quantum-ready, trigger the validation, and receive the result in natural language.

> **Design basis: the Q-day game** ([wiki/threat-model-qday.md](wiki/threat-model-qday.md)):
> assume a quantum computer exists today and everything harvestable is already
> harvested. Classical cryptography counts for nothing; fail fast, never fall back.
>
> **Status (2026-12-09, Paramaribo UTC-3): badge level 0, honestly.**
> The verification machinery is real, but the Qimono (TM) release key has not
> been generated yet and no release has been signed, so `fidi check` answers
> "Not yet" with the reasons. See [wiki/plan.md](wiki/plan.md).

### Where is QUANTUM-READY.md?

It does not exist yet, and that is the honest answer. A program writes that file,
never a person, and only for a release that passes its ML-DSA signature check. If
the file is here, the check passed. PROXORA has the first generator
(`packaging/write-quantum-ready.sh`); FIDI gets its own with `fidi verify`
([QIM-60](https://linear.app/qimono-workspace/issue/QIM-60)).

## About the name

FIDI takes its name from the Esperanto verb **fidi**, meaning **to trust**, **to rely on**, or **to have confidence in**.

Esperanto infinitive verbs end in `-i`:

- **fid-**: the root associated with trust
- **-i**: the infinitive ending
- **fidi**: to trust

FIDI names an action rather than an abstract concept. Trust is something the suite puts into practice through verifiable package signatures.

## About the mascot

The secretary bird is FIDI’s guardian.

It is terrestrial hunter bird, endemic to Africa. Its long legs, upright posture eagle-like head and distinctive crest give it a silhouette that is immediately recognisable. The metaphor is a guardian with its feet on the ground:

- Vigilance: constantly observing its surroundings.
- Precision: deliberate, controlled action rather than brute force.
- Protection: a territorial guardian that takes threats seriously.

The bird remains a bird. Its natural anatomy already carries the guardian personality. In the illustration one foot is firmly planted on the rock, reinforcing the idea of trust that is grounded and verifiable.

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
| [ZUMI](specs/zumi/README.md) | *zumi*, to buzz: post-quantum alerts on your wrist (Wear OS, Apple Watch); mascot the hummingbird. Specs first, code after | ClojureDart on Flutter (Kotlin only inside plugins), Rust core (proposed) | none (F-Droid, TestFlight) |
| [fidi-pq-probe](rust/pq-probe/README.md) | post-quantum-only TLS probe; the weekly whitelist, with a [Prometheus and Grafana report](lab/grafana/README.md) | Rust (rustls, aws-lc-rs) | not yet |

## How it works

FIDI is a Guix channel that carries a post-quantum verification policy.

- Packages are built only from **signed release tarballs**.
- The signature must verify with the pinned Qimono (TM) release key (ML-DSA-65+Ed25519).
- Verification is a hard fail: if it fails, nothing builds.
- Post-quantum verification uses Sequoia's OpenSSL backend (OpenSSL 3.5 or later). Guix's own `sequoia-sq` uses Nettle, so FIDI ships a `sequoia-sq-pqc` variant.

FIDI is an independent Qimono project that uses Sequoia tooling.

## The FIDI MCP (Guile)

`fidi mcp` is a Model Context Protocol server written in Guile directly against the protocol (JSON-RPC 2.0 over stdio, revision 2025-11-25 lifecycle). Tools:

| Tool | Does |
|---|---|
| `fidi_is_quantum_ready` | computes the badge status of the whole suite, with reasons |
| `sq_version`, `sq_inspect`, `sq_verify` | the Sequoia CLI, made agent-reachable (`sq_verify` is hard fail) |
| `arangxu_chem_h2`, `arangxu_chem_scan` | ARANGXU chemistry results as JSON |
| `fidi_howto` | short how-to answers about the suite ("how do I debug the frontend?"), with the doc page for the details |

`summarize_this_project` gives FIDI in one page; every Qimono (TM) MCP is to have this topic (QIM-54, a FUNDAMENTO policy to come). The same answers are the `howto` prompt, which clients show as a slash command (Claude Code: `/mcp__fidi__howto how do I debug the frontend?`). They live in `guile/fidi/howto.scm`.

Example MCP client entry:

```json
{ "command": "fidi", "args": ["mcp"] }
```

From a checkout: `bin/fidi mcp` (needs `guile` and `guile-json`; set `FIDI_ARANGXU="python3 -m arangxu"` and `PYTHONPATH=arangxu/src` to run ARANGXU from source).

## Guix channel

This repository is a Guix channel. Recommended name when you add it:

```scheme
(channel
  (name 'qimono-guix-channel)
  (url "https://github.com/qimono-repos/fidi.git")
  (branch "trunk"))
```

A channel introduction (first signed commit and key fingerprint) will be published with the first release, after the key ceremony.

## Public key

The release certificate is embedded in the channel (`(fidi packages keyring)`) and published at `https://www.qimono.online/fidi/keyring.pgp`. Its fingerprint is listed on www.qimono.online and in this README, two independent places. The secret key lives offline on an encrypted SD card and is only used inside the Guix lobby ([wiki/key-policy.md](wiki/key-policy.md)).

## Qimono quantum-ready badge

FIDI is designed so other developers can win the **Qimono quantum-ready badge** with minimal effort: wrap your source with `pqc-verified-origin`, sign your release with a post-quantum key that `sq verify` accepts, and the quantum-ready property becomes part of the package graph.

## Licence

AGPL-3.0-or-later for the whole repository ([LICENSE](LICENSE), [wiki/licensing.md](wiki/licensing.md)).

## FIDI — by Qimono

FIDI is part of the Qimono ecosystem.

**Trust, made verifiable.**
