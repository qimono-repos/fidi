# SPEC.md: ARANGXU master specification

Status: **M0, design only**. Written 2026-12-03 (Paramaribo, UTC-3) by
Claude_at_Qimono for Albert Gruning, Qimono (TM). No code exists yet.
Implementation happens task by task from the files in `specs/`.

Read order for an implementing agent: `AGENTS.md`, this file, then the task
spec you were given (`specs/m1-chemistry-core.md`, `specs/m2-fleet-routing.md`, ...).

## 1. Product truth and scope

**One sentence:** ARANGXU turns a molecule or a robot fleet into a Hamiltonian
and finds its lowest-energy arrangement with classical and quantum solvers
side by side, reporting cost, accuracy and resources honestly.

Maturity vocabulary used in this repository:

| Term | Meaning here |
|---|---|
| research experiment | answers one question, may be thrown away (for example R1 in section 8.3) |
| proof of concept | shows one technique works end to end on one tiny instance |
| demo | a reproducible command that shows the comparison to another person |
| MVP | the smallest installable package a stranger can use: M1 to M4 plus packaging |
| production | out of scope for 0.x |

ARANGXU 0.1 is a **demo-grade MVP**: installable, tested, signed, small.

## 2. Principles and honesty rules

1. Every quantum result is printed next to a classical baseline on the same instance.
2. Distinguish four things in every output: exact statevector expectation,
   finite-shot estimate, simulator, real hardware.
3. No number is typed into docs or tests from memory. Reference values come
   from the engine's own exact solver or from fixture provenance.
4. Instances are small on purpose (at most 20 qubits on the statevector).
   Small instances are a teaching and verification tool, not evidence of advantage.
5. Penalty-based formulations (QUBO) must be validated by brute force on small
   instances: the minimum of the QUBO must decode to the true optimum.
6. Heuristic decompositions (section 5.6) report their gap to the exact joint optimum.

## 3. Conventions

These conventions are fixed for the whole code base. Tests pin them.

- **Qubit order:** qubit 0 is the least significant bit of the basis-state
  index (little-endian, same as Qiskit). Bitstrings print as `q[n-1]...q[0]`.
- **Pauli labels:** written `P[n-1]...P[0]`, so `"IZ"` on two qubits is Z on
  qubit 0. The dense matrix is `kron(P[n-1], ..., P[0])`.
- **Z eigenvalues:** `Z|0> = +|0>`, `Z|1> = -|1>`.
- **Binary to spin:** `x = (1 - z) / 2`, so `x = 0` is `z = +1` is `|0>`.
- **Rotations:** `RX(t) = exp(-i t X / 2)`, `RY(t) = exp(-i t Y / 2)`,
  `RZ(t) = exp(-i t Z / 2)`.
- **Units:** energies in hartree (Ha) for chemistry, kilometres for fleets,
  bond lengths in angstrom, wall time in seconds. Every JSON field that carries
  a quantity says its unit in the field name (`energy_hartree`, `length_km`).
- **Randomness:** every stochastic routine takes `seed` (default 7) and uses
  `numpy.random.default_rng(seed)`. Same seed, same output.
- **JSON:** never emit NaN or Infinity. Use `null` plus a warning string.

## 4. Architecture

```
                 arangxu CLI            MCP client (Claude, other models)
                     |                          |  MCP, JSON-RPC over stdio
                     |                  arangxu.mcp  (stdlib only)
                     |                          |
                     +-----------+--------------+
                                 |  one JSON object per line (PROXORA envelope)
                          arangxu.bridge
                                 |
   +-------------+-------------+---------+-----------+------------+-------------+
   | pauli       | statevector | exact   | vqe       | qubo, qaoa | estimate    |
   | circuit     | optimize    | chem/   | fleet/    | report     | crypto/     |
   +-------------+-------------+---------+-----------+------------+-------------+
                                 |
             optional backends (extras, lazy imports): qiskit, braket, ocean, pyquil
```

**Dependency policy (decision):** the core needs only Python >= 3.11, NumPy and
SciPy. Reasons:

1. NumPy and SciPy are in the official repositories of Debian/Ubuntu, Arch
   and Guix, so ARANGXU can be a native package everywhere instead of a
   self-contained 88 MB bundle like PROXORA 0.1.
2. On the Guix fleet, Guix-built NumPy/SciPy avoid the wheel and glibc static
   TLS problems that PROXORA needed a `sitecustomize.py` shim for.
3. The mathematics stays visible: the statevector simulator, Pauli algebra and
   QUBO-to-Ising mapping are ours and tested, not hidden behind an SDK.

Quantum SDKs (Qiskit, Braket, Ocean, pyQuil) are **optional extras**, imported
only when a backend is selected (section 9). The fixture generator (PySCF,
OpenFermion) is a **development-only** tool, never a runtime dependency.

**MCP decision:** ARANGXU ships its MCP server in Python using only the
standard library. PROXORA's Kotlin adapter is not reproducibly buildable yet
and is not part of its `.deb`; a JVM plus Gradle build is also impractical in
Guix, which builds from source. The bridge envelope stays identical to
PROXORA's, so a Kotlin adapter can still front ARANGXU later.

## 5. Engine: mathematical contracts

### 5.1 Pauli algebra and exact solver

- `PauliSum`: list of `(label, coefficient)`; coefficients real for the
  Hermitian Hamiltonians in scope. Validates label alphabet `IXYZ` and length.
- Expectation on a statevector is computed by applying each Pauli string as
  bit flips and phases, never by building the dense matrix. Diagonal sums
  (only `I` and `Z`) use a precomputed diagonal vector.
- `to_matrix()` dense for n <= 12, `scipy.sparse` for 13 <= n <= 16.
- **Exact solver** with optional **sector restriction**: restrict to basis
  states with a given Hamming weight (particle number under Jordan-Wigner) and
  optionally given alpha and beta counts (from the fixture's spin-orbital
  order). This matters: the lowest eigenvalue over the full Fock space is not
  automatically the N-electron ground state. Chemistry always uses the sector.

### 5.2 Circuit IR and statevector simulator

- Gates: `H X Y Z S SDG RX RY RZ CX CZ`, plus two special operations:
  - `TwoLevelRotation(i, j, t)`: rotates the amplitudes of basis states `i`
    and `j` by angle `t/2` and leaves all others untouched (a Givens rotation;
    used for the H2 double excitation).
  - `DiagonalPhase(cost_vector, gamma)`: multiplies amplitude `b` by
    `exp(-i * gamma * cost[b])` (the QAOA cost layer).
- Statevector: `complex128`, hard cap 24 qubits, default cap 20. Norm checked
  after simulation within 1e-10.
- Sampling: draw bitstrings from `|amplitude|^2` with the seeded RNG.

### 5.3 VQE

- Energy `E(theta) = <psi(theta)|H|psi(theta)>`, exact on the statevector, or
  estimated with shots: greedy qubit-wise commuting grouping, basis rotation per
  group (`X`: H, `Y`: SDG then H), seeded sampling, standard error reported.
- Optimizers through `scipy.optimize.minimize`: COBYLA (default), Nelder-Mead.
  Record the trace (evaluation index, energy).
- Ansatze:
  - `givens1`: from the Hartree-Fock state, one `TwoLevelRotation` between the
    HF bitstring and the doubly excited bitstring. For H2 in STO-3G this is
    expected to reach the full-CI energy of the fixture Hamiltonian, because
    the singlet ground state lies in the span of those two determinants.
  - `ry-cx`: hardware-efficient layers (RY on every qubit, CX ladder), L layers
    plus a final RY layer. It does not conserve particle number, so it runs on
    `H + mu * (N - n_e)^2` with `mu = 1.0` Ha by default and reports the penalty.
- **Variational check:** in statevector mode the VQE energy must not fall below
  the sector-restricted exact energy minus 1e-9 Ha. A violation is a bug
  (usually a sector or ordering mismatch) and is reported as an error.
- Result fields: `estimated_energy_hartree`, `exact_energy_hartree`,
  `error_millihartree`, `parameters`, `evaluations`, `status`, `backend`,
  `shots`, `seed`, `ansatz`, `warnings`.

### 5.4 Chemistry fixtures and provenance

- Runtime reads JSON fixtures shipped inside the package
  (`arangxu/chem/data/`). Fixtures are generated offline by
  `tools/make_h2_fixtures.py` (PySCF for integrals and reference energies,
  OpenFermion for the Jordan-Wigner mapping).
- H2: atoms on the z axis, STO-3G, charge 0, singlet, interleaved spin-orbital
  order (even qubit alpha, odd qubit beta), 4 qubits, HF bitstring `0011`.
  Bond grid 0.30 to 2.50 angstrom in steps of 0.05, plus 0.735.
- Every entry stores: geometry, basis, mapping, spin-orbital order, nuclear
  repulsion, Pauli terms (constant term includes nuclear repulsion), PySCF HF
  and FCI reference energies, software versions, creation time.
- Validation tests: sector-restricted exact energy equals the stored FCI
  energy within 1e-8 Ha, and `<HF|H|HF>` equals the stored HF energy within
  1e-8 Ha, for every grid point.
- LiH (active space, 4 to 6 qubits) is a later milestone, not 0.1.

### 5.5 QUBO, Ising and QAOA

- QUBO: minimize `f(x) = sum_{i<=j} Q[i,j] x_i x_j + c`, `x` in `{0,1}^n`.
- Ising conversion with `x_i = (1 - z_i) / 2`:
  - `Q[i,i] x_i` adds `Q[i,i]/2` to the constant and `-Q[i,i]/2` to `h_i`;
  - `Q[i,j] x_i x_j` (i < j) adds `Q[i,j]/4` to the constant, `-Q[i,j]/4` to
    `h_i` and to `h_j`, and `+Q[i,j]/4` to `J[i,j]`.
  - Test: `f(x)` equals the Ising energy for every `x` of random small instances.
- Cost vector: `cost[b] = f(x(b))` where `x_i` is bit `i` of index `b`
  (vectorized, n <= 20).
- QAOA with p layers: `|psi(gamma, beta)> = prod_l exp(-i beta_l B) exp(-i gamma_l C) |+>^n`,
  `B = sum_i X_i` (applied as `RX(2 beta)` on each qubit), `C = diag(cost)`.
  `<C> = sum_b |psi_b|^2 cost[b]`. Optimize `2p` parameters with COBYLA and
  seeded multi-start (default 8 starts). Normalize costs by `max |cost|` during
  optimization; report results in original units.
- Report: expected cost, probability of the optimal bitstring(s), probability
  of a feasible bitstring, most probable bitstring, best feasible solution among
  `shots` samples, gap to optimum in percent `(found - optimal) / optimal * 100`.

### 5.6 Fleet routing model

Instance (JSON, schema `arangxu.fleet/1`): one depot, `k` robots, `n` sites
with planar coordinates in km, Euclidean distances, every route starts and ends
at the depot, objective `total-distance` (makespan is a later option).

**Two-stage decomposition** (a heuristic, reported as such):

1. **Assignment QUBO**, variables `x[i,r]` (site i to robot r), `n*k` qubits:
   `A * sum_i (1 - sum_r x[i,r])^2 + B * sum_r (sum_i x[i,r] - n/k)^2 + C * sum_r sum_{i<j} d[i,j] x[i,r] x[j,r]`.
   One-hot per site, load balance, and intra-cluster compactness as a proxy for
   route length.
2. **Per-robot TSP QUBO**, position encoding `y[i,t]` (site i at step t), `m^2`
   qubits for a robot with m sites:
   `A2 * sum_i (1 - sum_t y[i,t])^2 + A2 * sum_t (1 - sum_i y[i,t])^2 + sum_t sum_{i!=j} d[i,j] y[i,t] y[j,t+1] + sum_i d[0,i] y[i,1] + sum_i d[i,0] y[i,m]`.

Penalty weights have defaults in the task spec and are **validated by brute
force**: for every bundled instance the QUBO minimum must be feasible and, for
stage 2, equal to the exact tour length.

Classical solvers: exact per-robot TSP (permutations for m <= 8, Held-Karp for
m <= 12), exact joint optimum (all `k^n` assignments times exact TSP) for
n <= 8 and k <= 3, and a heuristic (polar sweep clustering, nearest neighbour,
2-opt). The **decomposition gap** (two-stage result versus exact joint
optimum) is always reported.

Bundled instances: `robots-2x4` (tests), `drones-2x6` (default demo: stage 1
has 12 qubits, stage 2 has 9 qubits per drone), `drones-3x6` (18 qubits in
stage 1).

### 5.7 Resource estimation

For each circuit: qubits, parameters, gate counts by name, two-qubit gate
count, depth (ASAP layering on the engine IR). QAOA layers are also estimated
in a decomposed form: each `J[i,j] Z_i Z_j` term costs 2 CX and 1 RZ, each `h_i Z_i`
term 1 RZ. `TwoLevelRotation` is reported as one logical gate, with the
decomposed count taken from Qiskit's transpiler when that extra is installed.
Shot estimate for target precision `eps`: `N ~ (sum_i |c_i|)^2 / eps^2`,
labelled as a simple upper-bound estimate.

### 5.8 Comparison report

JSON plus a Markdown table: solver, cost or energy, error or gap, feasibility,
evaluations, wall time, qubits, depth, CX estimate, shots, seed. Written to
`reports/` by `arangxu ... --report`.

## 6. Interfaces

### 6.1 CLI

```
arangxu chem h2 [--bond 0.735] [--solver exact|vqe|all] [--ansatz givens1|ry-cx]
                [--layers 2] [--shots N] [--seed 7] [--json] [--report]
arangxu chem scan h2 [--solver exact|vqe|all] [--json]
arangxu fleet demo NAME [--solver exact|heuristic|qaoa|all] [--p 2] [--shots N] [--seed 7] [--json]
arangxu fleet solve INSTANCE.json [same options]
arangxu estimate chem h2 [--bond 0.735] | estimate fleet NAME|INSTANCE.json
arangxu crypto inventory PATH [--format cyclonedx|markdown]
arangxu crypto handshake-bench [--groups X25519,X25519MLKEM768,MLKEM768] [--rounds 200]
arangxu verify ARTIFACT [--pq-cert FILE] [--mldsa-pub FILE]
arangxu bridge      # JSONL engine loop
arangxu mcp         # MCP server over stdio
arangxu --version
```

Exit codes: 0 success, 2 usage error, 3 invalid input, 4 solver failure,
5 verification failure. Human output by default, `--json` for machines.

### 6.2 Bridge (PROXORA envelope)

- Request: `{"id": 1, "tool": "chem_ground_state", "args": {...}}`
- Success: `{"id": 1, "ok": true, "result": {...}}`
- Failure: `{"id": 1, "ok": false, "error": {"code": "invalid_input", "message": "..."}}`
- One JSON object per line. Standard output is protocol only; logs go to
  standard error. The process survives bad requests and keeps serving.
- Tools: `ping`, `chem_ground_state`, `chem_bond_scan`, `fleet_plan`,
  `estimate_resources`, `crypto_inventory`.

### 6.3 MCP server

> **Superseded by FIDI (2026-12-09):** the MCP server is FIDI's Guile server
> (`../guile/fidi/mcp.scm`), which calls `arangxu ... --json`.

- `python -m arangxu.mcp` (also `arangxu mcp`), standard library only,
  JSON-RPC 2.0 over stdio, one message per line.
- Target the current stable MCP revision **2026-07-28** (stateless:
  `server/discover`, protocol version carried in each request's `_meta`,
  `resultType` on results) and keep **backward compatibility with the
  initialization-based revision 2025-11-25** (`initialize`,
  `notifications/initialized`), following the specification's own
  backward-compatibility section. Read the specification pages before coding;
  do not implement from memory.
- `tools/list` and `tools/call` map one to one to the bridge tools, with JSON
  Schema `inputSchema` and `structuredContent` results. Tool failures are
  results with `isError: true`; protocol failures are JSON-RPC errors.
- Security: no filesystem path arguments, except `crypto_inventory`, which is
  disabled unless `ARANGXU_ALLOWED_ROOT` is set and then only accepts paths
  that resolve inside it. Size caps (20 qubits, 10 sites, 3 robots) and a
  per-call timeout (60 s default) are enforced server-side.
- Verify with the MCP Inspector and with
  `claude mcp add arangxu -- arangxu mcp`.

## 7. Quantum-safe layer

> **Superseded by FIDI (2026-12-09):** this section now lives in the FIDI
> suite (`../docs/plan.md`, `../Qimono-quantum-ready-badge.md`). Kept for history.

### 7.1 Release signing (crypto-agility in practice)

Every release artifact gets three independent signatures:

| File | Algorithm | Verified by | Why |
|---|---|---|---|
| `X.pq.sig` | OpenPGP RFC 9980, ML-DSA-65+Ed25519 composite | `sqv` (Sequoia, built with OpenSSL >= 3.5) | post-quantum and standard OpenPGP |
| `X.sha256`, `X.sha256.sig`, `X.sig.json` | raw ML-DSA-65 (FIPS 204) over a SHA-256 manifest, OpenSSL 3.5 | `arangxu verify` or PROXORA's `verify-release.sh` | continuity with PROXORA, works without Sequoia |
| `X.sig` | OpenPGP Ed25519 | GnuPG, pacman, makepkg | today's package managers |

Key management: separate keys per purpose (package files, repository metadata,
git commits), private keys offline, fingerprints published on three
independent channels (qimono.vip, GitHub profile, LinkedIn page of
Qimono (TM)), documented rotation and revocation. Key generation example
(Sequoia, check `sq key generate --help` on your version):
`sq key generate --own-key --profile rfc9580 --cipher-suite mldsa65-ed25519 ...`.

### 7.2 Crypto inventory (`arangxu crypto inventory`)

Scans a directory and reports cryptographic assets as a **CycloneDX 1.6 CBOM**
plus a Markdown risk summary:

- X.509 certificates and private keys (PEM/DER): algorithm, key size, curve,
  expiry (parsed with `openssl` when available).
- SSH keys, `authorized_keys`, `known_hosts`, `sshd_config` (KexAlgorithms,
  HostKeyAlgorithms).
- OpenPGP certificates: public-key algorithm IDs from the packet headers.
- TLS server configs (nginx, Apache): protocols, groups, curves.
- Source code patterns (Python, JavaScript, Java, C#, Go, Rust): calls that
  create RSA, ECDSA, ECDH, DH, DSA keys or use legacy hashes.

Classification per asset: `quantum-vulnerable` (RSA, DSA, DH, ECDH, ECDSA,
EdDSA, X25519: broken by Shor's algorithm), `reduced-margin` (symmetric keys
below 256 bits under Grover, informational), `classically-broken` (MD5, SHA-1,
DES), `post-quantum` (ML-KEM, ML-DSA, SLH-DSA and hybrids). Priority rises for
key exchange protecting long-lived data (harvest now, decrypt later).

Demo target: `examples/fleet-config/`, a made-up drone ground-station setup
(RSA certificate, TLS config, SSH host keys) with a migration plan as output.

### 7.3 Hybrid key exchange bench (`arangxu crypto handshake-bench`)

OpenSSL 3.5 `s_server` and `s_client` on loopback through a small Python TCP
relay that counts bytes. Groups: `X25519`, `X25519MLKEM768`, `MLKEM768`.
Report handshake time distribution and bytes per direction. Loopback numbers
measure CPU cost, not network latency; the size increase matters for MTU and
fragmentation on radio links, which is the drone-fleet angle.

## 8. Packaging and publishing

> **Superseded by FIDI (2026-12-09):** Guix-first packaging from signed
> releases is defined in `../docs/release.md`; Debian and Arch are deferred. Kept for history.

Common: `pyproject.toml` with setuptools (packaged in all three distributions),
version in one place, release tarball from `git archive`, signatures per 7.1.

Priority order follows the Qimono (TM) fleet plan for 2027 (Omarchy plus
Guix from 2027-01-01): **8.2 Arch first, then 8.3 Guix, then 8.1 Debian**.

### 8.1 Debian and Ubuntu (target Ubuntu 26.10)

- Native source package in `debian/` with `dh-python` and `pybuild`,
  `Architecture: all`, `Depends: python3, python3-numpy, python3-scipy`,
  `Recommends: openssl (>= 3.5), sqv`. Expected size: tens of kilobytes.
- Build `dpkg-buildpackage -us -uc -b`, check with `lintian`.
- **Experiment E1, post-quantum APT repository:** sign `InRelease` with the
  RFC 9980 key (Sequoia), point clients at it with `signed-by=`, and test on a
  clean Ubuntu 26.10 machine that `apt update` accepts it and rejects a
  tampered `Release`. Do not assume older clients skip signatures they cannot
  verify; serve them a separate classical-signed suite.

### 8.2 Arch Linux and Omarchy

- `PKGBUILD` for `python-arangxu`: `arch=(any)`,
  `depends=(python python-numpy python-scipy)`,
  `makedepends=(python-build python-installer python-setuptools python-wheel)`,
  source tarball plus `.sig` with `validpgpkeys` (Ed25519 key) and `b2sums`.
- Optional post-quantum check in `prepare()` when `ARANGXU_PQ_VERIFY=1`:
  `sqv --keyring qimono-release-pq.pgp ...pq.sig ...tar.gz`. First confirm that
  Arch's `sequoia-sqv` is built with a backend that supports RFC 9980
  (`sq version` shows the crypto backend).
- Publishing:
  1. **AUR** (`python-arangxu`, source build; on Omarchy install with `yay`).
  2. **Own binary repository `[qimono]`**: `makepkg --sign`,
     `repo-add --sign --verify`, hosted on GitHub Releases or Pages, clients use
     `SigLevel = Required` after importing and locally signing the key. Every
     package and database file also carries a `.pq.sig`. Do not copy the
     `SigLevel = Optional TrustAll` setting that Omarchy uses for its own repo.
- Watch Arch's ALPM project and VOA (`voa verify`), the Sequoia-based,
  stateless verification stack that is the likely path to native post-quantum
  verification of Arch packages.

### 8.3 Guix

- A Qimono (TM) channel repository (proposed `qimono-repos/guix-qimono`) with
  `.guix-channel`, `.guix-authorizations`, a `keyring` branch and a channel
  introduction; commits signed with an Ed25519 OpenPGP key.
- Package `python-arangxu` with `pyproject-build-system`,
  `propagated-inputs` NumPy and SciPy, `native-inputs` setuptools and wheel,
  unittest in the check phase, source by `git-fetch` of the release tag with
  its base32 hash from `guix hash -rx`.
- Reproducibility demo: `guix build --rounds=2 python-arangxu` and `--check`.
- Development shell: `guix shell -m manifest.scm` (Guix NumPy and SciPy, no
  wheels, no shim).
- **Research spike R1:** libgcrypt 1.12 added ML-DSA. Find out whether
  `guix archive --generate-key` accepts ML-DSA key parameters and whether
  `guix-daemon` can sign and verify substitutes with such a key. Report the
  result whatever it is; this is a question, not a promise.

### 8.4 Trust model summary

| Channel | Signed object | Today | Post-quantum path |
|---|---|---|---|
| GitHub release | tarball, `.deb`, `.pkg.tar.zst` | Ed25519 + RFC 9980 + raw ML-DSA | already post-quantum (7.1) |
| APT (Ubuntu 26.10) | `InRelease` | RFC 9980 via `sqv` (experiment E1) | native |
| pacman | packages and repo db | Ed25519 via GnuPG | `.pq.sig` side signatures; VOA later |
| AUR | source tarball | Ed25519 `validpgpkeys` | optional `sqv` check in `prepare()` |
| Guix channel | git commits | Ed25519 OpenPGP | none upstream yet |
| Guix substitutes | narinfo | Ed25519 (libgcrypt) | research spike R1 |

## 9. Optional backends (extras)

| Extra | Library | Reaches |
|---|---|---|
| `arangxu[qiskit]` | Qiskit, Qiskit Aer, IBM Runtime | IBM Quantum |
| `arangxu[braket]` | Amazon Braket SDK | IonQ, Rigetti and others via AWS |
| `arangxu[ocean]` | D-Wave Ocean (dimod, samplers) | local annealing samplers, D-Wave Leap |
| `arangxu[pyquil]` | pyQuil | Rigetti QVM and QPUs |

Adapters translate the engine's circuit IR, `PauliSum` or QUBO. They are
imported only when selected. Hardware access needs explicit credentials in the
environment and never runs in tests or CI.

## 10. Milestones and acceptance criteria

- **M0 (done 2026-12-03):** README, SPEC, AGENTS, naming, research, M1 and M2 task specs, manifest.
- **M1 chemistry core:** `specs/m1-chemistry-core.md`. Accept when the H2
  fixtures validate, `givens1` VQE matches the exact energy within 1e-6 Ha at
  every grid point, and `arangxu chem h2` and `chem scan h2` work.
  Done 2026-12-09, see `docs/milestones/m1-chemistry-core.md`.
- **M2 fleet routing:** `specs/m2-fleet-routing.md`. Accept when the
  brute-force penalty checks pass, the three solvers run on all bundled
  instances, and the decomposition gap is reported.
- **M3 bridge and MCP:** bridge tools, MCP server (2026-07-28 plus 2025-11-25
  compatibility), verified with MCP Inspector and Claude Code.
- **M4 estimate and reports:** `arangxu estimate`, `--report` Markdown and JSON.
- **M5 quantum-safe layer:** crypto inventory with CBOM on `examples/fleet-config/`,
  handshake bench, dual signing scripts and `arangxu verify`.
- **M6 packaging:** M6a Arch (PKGBUILD, AUR, `[qimono]`), M6b Guix (channel,
  package, R1), M6c Debian (`.deb`, E1).
- **M7 optional backends:** Qiskit first, then Braket, Ocean, pyQuil.

Each milestone ends with a short report in `reports/` and a handoff note.

## 11. Non-goals and security

- No claim of quantum advantage. No real hardware in tests or CI.
- No network access at runtime by default (except the handshake bench on loopback).
- No arbitrary code, no arbitrary paths, no credentials through MCP or the bridge.
- Statevector cap 20 qubits by default; larger requests are rejected, not truncated.

## 12. Open questions for Albert

1. Keep the repository public from M0 (like PROXORA), or private until M2?
2. Which machine holds the offline signing keys, and do you want a hardware token?
3. Fleet routing objective for 0.2: total distance (current) or makespan (fastest completion)?
4. Should the Guix channel be its own repository (`guix-qimono`) so PROXORA and future products share it?

## Sources

See [docs/pqc-packaging-research.md](docs/pqc-packaging-research.md) for every
external fact used in sections 6.3, 7 and 8, with links and dates.
