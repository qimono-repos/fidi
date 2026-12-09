# ARANGXU

*arangxu* /a-RAN-joo/, from Esperanto *aranĝu*: **"arrange!"**

ARANGXU by Qimono (TM) finds the **lowest-energy arrangement** of a system.
It turns two very different problems into the same mathematical object, an
energy function over qubits (a Hamiltonian), and solves it with classical
methods and with variational quantum algorithms, side by side:

- **Chemistry:** the ground-state energy of small molecules (H2 first),
  VQE versus exact diagonalization, including a bond dissociation curve.
- **Robotics:** routes for a fleet of robots or drones that must visit a set
  of sites (multi-robot TSP), QAOA versus exact and heuristic classical solvers.

Everything ARANGXU ships is signed twice: classically, so that today's package
managers accept it, and post-quantum (ML-DSA-65, FIPS 204 / RFC 9980), so that
it stays verifiable after a cryptographically relevant quantum computer exists.

> **Status: M1, chemistry core** (2026-12-09, Paramaribo UTC-3).
> `arangxu chem h2` and `arangxu chem scan h2` work on our own NumPy
> statevector simulator; fleet routing, MCP and packaging are still specs.
> Results: [docs/milestones/m1-chemistry-core.md](docs/milestones/m1-chemistry-core.md).
> Read [SPEC.md](SPEC.md), then the task specs in [specs/](specs/).
>
> Since 2026-12-09 ARANGXU is a member of the FIDI suite by Qimono (TM)
> (`qimono-repos/fidi`, folder `arangxu/`). Signing, verification, the MCP
> server and Guix packaging are FIDI's job; see [../docs/plan.md](../docs/plan.md).

## Try it (M1)

```bash
python3 -m venv .venv && .venv/bin/pip install -e .   # or: guix shell -m manifest.scm
.venv/bin/arangxu chem h2 --bond 0.735 --solver all
.venv/bin/arangxu chem h2 --shots 20000                # finite-shot estimate with standard error
.venv/bin/arangxu chem scan h2                          # dissociation curve, HF vs exact vs VQE
python3 -m unittest discover -s tests -v
```

## Why one product

Both problems ask the same question: *which arrangement has the lowest energy?*

| | Chemistry (H2) | Robotics (drone fleet) |
|---|---|---|
| What is arranged | 2 electrons in 4 spin-orbitals | which drone visits which site, in which order |
| Energy | electronic Hamiltonian (hartree) | route length plus constraint penalties (km) |
| Hamiltonian shape | non-diagonal Pauli sum | diagonal (QUBO / Ising) |
| Quantum algorithm | VQE | QAOA |
| Classical baseline | exact diagonalization | exact search, Held-Karp, heuristics |

VQE and QAOA are the two flagship variational algorithms for these two shapes
of Hamiltonian. They share one engine: Pauli algebra, a statevector simulator,
a classical optimizer loop, a resource estimator and a comparison report.

## Interfaces (chem: M1, the rest planned)

```bash
arangxu chem h2 --bond 0.735 --solver all          # VQE vs exact, one geometry
arangxu chem scan h2                                # dissociation curve
arangxu fleet demo drones-2x6 --solver all          # QAOA vs exact vs heuristic
arangxu estimate fleet drones-2x6                   # qubits, depth, CX count, shots
arangxu crypto inventory ./examples/fleet-config    # CycloneDX CBOM, quantum risk
arangxu crypto handshake-bench                      # X25519 vs X25519MLKEM768 vs MLKEM768
arangxu mcp                                         # MCP server over stdio
```

The engine is also reachable through a line-delimited JSON bridge
(`python -m arangxu.bridge`) that uses the same envelope as PROXORA.

## Capability map

| Capability | ARANGXU feature |
|---|---|
| Quantum risk assessment, crypto inventory and discovery | `arangxu crypto inventory` (CycloneDX 1.6 CBOM, quantum-vulnerability flags) |
| Hybrid key exchange testing | `arangxu crypto handshake-bench` (OpenSSL 3.5 groups, handshake time and bytes) |
| PQC prototyping, crypto-agility | dual release signatures (classical + ML-DSA), documented key rotation |
| Quantum algorithms for optimization | multi-robot routing with QAOA |
| Quantum simulation | H2 ground state with VQE, dissociation curve |
| Resource estimation | `arangxu estimate` |
| Classical vs quantum comparison | `arangxu fleet ... --solver all`, `arangxu chem ... --solver all` |
| Reproducible environments | Guix manifest, signed packages for Debian, Arch and Guix |

## Principles

Inherited from PROXORA:

- **One job, done well:** find the lowest-energy arrangement, and say how sure we are.
- **Same task, comparable evaluation:** quantum and classical solvers get the same instance and the same metrics.
- **Clear mathematics and reproducible results:** explicit conventions, seeds, provenance for every number.
- **No claims of quantum advantage without evidence.** The instances are deliberately tiny; an ideal simulator is not hardware.
- **Implementation independence:** the name survives any change of backend, vendor or language.

## Packaging targets

| Platform | Format | Post-quantum status today |
|---|---|---|
| Ubuntu 26.10 / Debian | native `.deb`, optional APT repository | apt verifies with Sequoia `sqv`, which supports RFC 9980 |
| Arch Linux / Omarchy | PKGBUILD, AUR, signed `[qimono]` repository | pacman verifies with GnuPG (no PQC signatures yet): dual signatures |
| Guix | package in a Qimono (TM) channel | channel commits and substitutes are classical: PQC is a research spike |

Details and sources: [SPEC.md](SPEC.md) section 8 and
[docs/pqc-packaging-research.md](docs/pqc-packaging-research.md).

## Relationship to PROXORA

PROXORA's `VQUE_SPEC.md` proposed, as Option B, a separate Qimono (TM)
ground-state application that reuses PROXORA's console and MCP architecture
instead of stretching a next-value predictor. ARANGXU is that application,
extended to combinatorial ground states (fleet routing). It reuses PROXORA's
bridge envelope and its ML-DSA release-signing scheme.

## Name

See [docs/naming.md](docs/naming.md) for the full naming-game worksheet.

## License

ARANGXU is free software licensed under the GNU Affero General Public License,
version 3 or (at your option) any later version. See [LICENSE](LICENSE).

Copyright (C) 2026 Qimono (TM)

---

*ARANGXU: the lowest-energy arrangement, found and checked.*
