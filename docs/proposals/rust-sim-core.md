# Proposal: Rust in FIDI (post-quantum probe and simulation core)

Status: **proposed**, 2026-12-13 (Paramaribo, UTC-3). Albert marked all four
steps of Part B and the whole of Part A as **must have**, not nice to have.
Nothing here is a decision until it moves to `docs/plan.md`.

## Summary

FIDI gets a Rust workspace in `rust/` with two products:

- **Part A, now:** `fidi-pq-probe`, a memory-safe Rust replacement for the
  OpenSSL subprocess inside `scripts/pq-probe.scm`. It builds the weekly
  post-quantum whitelist.
- **Part B, in four steps:** a Rust quantum simulation core (working title
  `fidi-sim`, real name to come from the naming game) with noise models and
  error mitigation, reachable from Python (ARANGXU), from Guile (the MCP
  server) and from a React Native app, plus Q# packaged in the Qimono (TM)
  Guix channel.

## Why

1. **Language rule (P1, `qimono-repos/fundamento`).** Non-Lisp code needs a
   written reason. Both parts qualify:
   - the simulator is a *performance-critical kernel (C or Rust)*;
   - the probe is network code that parses handshakes from untrusted
     servers, where memory safety is the point.
2. **Where the quantum ecosystem is going.** Qiskit has been moving its core
   data model and transpiler to Rust since 1.x and exposes that Rust core
   through a C API since 2.0. The Modern QDK (Q# compiler, simulator,
   resource estimator) is written mostly in Rust and compiles to native code
   and WebAssembly from one codebase. FIDI already depends on Rust: Sequoia
   `sq`, which verifies every ML-DSA signature in CI, is a Rust program.
3. **Quantum-ready race (2027).** B2B buyers and end users start asking for
   proof of post-quantum readiness across the whole chain. A Rust probe that
   cannot fall back to classical key exchange, by construction, is a stronger
   artefact than a script that shells out to OpenSSL.
4. **Portfolio.** Rust (and C ABI work) is the missing systems language in
   Albert's public repositories; quantum runtime roles ask for it.

## Layout

```
fidi/
├── arangxu/              Python suite member (exists)
├── guile/fidi/           Guile runtime and MCP server (exists)
├── rust/                 NEW, Cargo workspace, AGPL-3.0-or-later
│   ├── pq-probe/         Part A: fidi-pq-probe CLI
│   ├── sim-core/         Part B: statevector, density matrix, noise, mitigation
│   ├── sim-py/           PyO3 module, used by ARANGXU as a backend
│   └── sim-capi/         C ABI + generated header (cbindgen), used by Guile
│                         and by the app's native module
└── app/                  NEW, React Native (TypeScript), first frontend
```

Each folder gets the one-line language reason in its README
("Rust because ...", "TypeScript because ...").

## Part A: `fidi-pq-probe` (now)

**What it does.** Same input and output as today: one host per line, writes
`out/pq-probe.csv` and `out/pq-whitelist.md` with the same columns, so the
whitelist history continues without a break.

**How.**

- TLS 1.3 client on `rustls` with a crypto provider whose key exchange list
  contains **only post-quantum groups**. No classical group is compiled into
  the offer list, so "fail fast, never fall back" (principle 9) is enforced by
  the type system, not by a flag.
- Two modes, reported separately:
  - `hybrid`: offers only `X25519MLKEM768` (RFC 10024). This is what the
    current OpenSSL probe offers.
  - `pure`: offers only `MLKEM768`. A host passes only if it accepts a
    handshake with no classical component at all.
- Extra columns: negotiated group, handshake time, bytes on the wire, and the
  **certificate signature algorithm**. That last one is an honest finding: a
  host can be post-quantum in key exchange while its certificate chain is
  still classical (quantum-safe confidentiality, not quantum-safe
  authentication).
- Exit code is non-zero if the probe binary itself cannot offer the
  requested group (fail fast), never "report every host as classical".

**Honest status (principle 6).** Public texts today say "30 of 36 hosts passed
an ML-KEM-only handshake". The current probe offers only the hybrid group
`X25519MLKEM768`. Until `pure` mode has run, the precise wording is "30 of 36
passed a handshake that offered only the post-quantum hybrid group
X25519MLKEM768".

**Integration.**

- `scripts/pq-probe.scm` calls `fidi-pq-probe` instead of `openssl`. For one
  weekly run both probes run and their CSVs are diffed; any disagreement
  fails CI. After that run the OpenSSL path is removed.
- `fidi mcp` exposes a `pq_probe` tool.
- Guix: `cargo-build-system`, crate inputs imported with
  `guix import crate --recursive`, built from the signed FIDI release tarball
  (principle 7).

**Done when:** weekly CI publishes the whitelist from the Rust probe, with
both modes, and the OpenSSL path is gone.

## Part B: simulation core

### Conventions

- Little-endian qubit order: qubit 0 is the least significant bit of a basis
  index. This is ARANGXU's convention (`arangxu/src/arangxu/conventions.py`)
  and Qiskit's, so comparisons are like with like.
- Amplitudes are `Complex<f64>`. Seeds are explicit for every sampled result.

### Step 1, prototype: `sim-core` + `sim-py`

- Statevector simulator: H, X, Y, Z, S, Sdg, T, Tdg, RX, RY, RZ, CX, CZ,
  SWAP, plus a generic 1-qubit and 2-qubit unitary. A gate on qubit *k* is
  applied by walking the index pairs that differ only in bit *k* and
  multiplying each pair by the 2x2 matrix.
- Shot sampling and Pauli-string expectation values (what VQE needs).
- PyO3 module with the same interface as ARANGXU's NumPy statevector, so
  `arangxu chem h2 --backend rust` works.

**Tests.** Rust unit tests (norm preservation, unitarity, known states);
golden tests: H2 VQE energy at bond 0.735 from the Rust backend equals the
NumPy backend to 1e-10; QAOA expectation values on the fleet instances match.

**Done when:** CI green and a benchmark table (4 to 20 qubits, Rust vs NumPy,
same machine, same circuits) is committed, including the sizes where Rust is
not faster.

### Step 2, MVP: noise, characterization, mitigation, C ABI

This step targets the skills that quantum runtime and quantum software roles
ask for: noise characterization and error mitigation.

**2a. Noise models** (in `sim-core`):

| Channel | Physical meaning | Parameter |
|---|---|---|
| Depolarizing, 1 and 2 qubit | gate error, random Pauli | p |
| Amplitude damping | energy relaxation | T1 |
| Phase damping | dephasing | T2 |
| Readout error | wrong classical bit | confusion matrix |

Two simulation methods, cross-checked against each other in tests:

- **Density matrix** (exact, 4^n memory, fine up to about 12 qubits): applies
  each channel through its Kraus operators.
- **Monte Carlo trajectories** on the statevector (scales like the ideal
  simulator): samples a Kraus branch per gate. Averages must converge to the
  density matrix result within the statistical error.

**2b. Noise characterization** (`arangxu noise ...`), each one a closed loop
on the simulator: inject a known noise parameter, run the experiment, fit,
and assert that the fitted value recovers the injected one within tolerance.

- Readout calibration: prepare each basis state, measure, build the confusion
  matrix.
- Randomized benchmarking: random Clifford sequences of length m, fit
  `A p^m + B`, report error per Clifford.
- T1 and T2 (Ramsey / echo style) decay fits.

This closed loop is the evidence that the characterization code is right
before it ever touches hardware.

**2c. Error mitigation** (`arangxu mitigate ...`):

- Readout mitigation: invert the confusion matrix (least squares, clipped to
  a valid distribution).
- Zero-noise extrapolation (ZNE): global and local unitary folding
  (G becomes G G† G) at scale factors 1, 3, 5; Richardson and exponential
  extrapolation to zero noise.
- Pauli twirling for 2-qubit gates (turns coherent errors into stochastic
  ones that ZNE handles better).
- Later: probabilistic error cancellation, once a learned noise model exists.

**Evidence report** (`docs/milestones/`): H2 ground-state energy and one
fleet instance, each as ideal vs noisy vs mitigated, with error bars, over a
sweep of noise strength. Independent oracle: the same circuits run through
Mitiq's ZNE (Python) must agree within error bars. Real-device run: the same
H2 circuit on IBM Quantum (open plan) with our ZNE, compared with the
Estimator's built-in resilience options.

**2d. C ABI and Guile.** `sim-capi` exposes create circuit, apply gate, set
noise model, run, expectation value. Header generated by cbindgen.
`guile/fidi/sim.scm` binds it through Guile's FFI, and `fidi mcp` gains
`sim_run` and `sim_expectation` tools.

**Done when:** the evidence report is committed, the closed-loop
characterization tests pass, and the MCP tools work from an MCP client.

### Step 3, demo: React Native app (non-web first)

**Qimono (TM) rule** (Albert, 2026-12-13): the first release of a full-stack
app ships on a non-conventional screen first (mobile, tablet, wearable,
headset, Amazon Fire TV on Vega OS, Apple TV), not on the web.

- **App:** React Native + TypeScript in `app/`. Targets in order: Android
  tablet, Fire TV on Vega OS (React Native for Vega), then iPad.
- **3D:** Three.js through react-three-fiber/native and a GL surface: Bloch
  sphere per qubit, the effect of a noise slider on the state and on the ZNE
  estimate, drone routes in 3D, the post-quantum whitelist as a board.
  Ambition: the first Three.js quantum app on Vega OS.
- **Engine on device:** the Rust core is compiled for each target and called
  through `sim-capi` from a native module (JNI on Android, a C++ Turbo Module
  on Vega, Swift/C on iOS). No server is required for the simulator; the MCP
  server stays on the Guix side.
- **Tests:** Jest + React Native Testing Library for components; on-device
  end-to-end with Maestro or Detox. Playwright only covers web targets, so it
  applies here only if a web build is added later.

**Done when:** the app runs on an Android tablet and on a Vega device, with
the noise and ZNE screen working against the on-device Rust engine.

### Step 4: Q# in the Qimono (TM) Guix channel

- Package the `qsc` command-line compiler from the Modern QDK (Rust
  workspace). Scope: compiler and simulator only, not the VS Code or npm
  parts.
- Upstream first. Fork only if the Guix build needs patches, and send those
  patches upstream.
- Dependencies through `guix import crate --recursive`; the build must be
  reproducible (`guix build --check`).
- `fidi mcp` gains a `qsharp_run` tool and, if packaged, the resource
  estimator.

**Done when:** `guix install qsc` from the channel compiles and runs the Q#
samples, and the package passes `guix build --check`.

## Order

| # | Work | Level |
|---|---|---|
| A | `fidi-pq-probe` in Rust | now, in parallel with step 1 |
| 1 | `sim-core` + `sim-py`, golden tests vs NumPy | prototype |
| 2 | noise, characterization, mitigation, C ABI, Guile MCP tools | MVP |
| 3 | React Native app, Android tablet then Vega OS | demo |
| 4 | Q# (`qsc`) in the Guix channel | must have |

## Licensing

All new code is AGPL-3.0-or-later, like the rest of FIDI. Crate dependencies
must have AGPL-compatible licences (MIT, Apache-2.0, BSD, MPL-2.0); CI checks
this with `cargo deny`.

## Open questions

1. Does the Vega OS React Native runtime expose a GL surface that
   react-three-fiber can use? Needs a spike on a Vega device before step 3
   starts.
2. Which Rust target triple and toolchain build native code for Vega OS
   devices?
3. The Modern QDK releases are not ML-DSA signed, which clashes with
   principle 7 (build from signed releases). Option: pin the upstream tarball
   by hash and publish a Qimono (TM) ML-DSA attestation of that hash.
4. Which IBM Quantum plan and how many minutes are available for the
   real-device run in step 2?
5. Real name for `fidi-sim` through the naming game
   (`the-naming-game-002.pdf`).
6. Does any whitelist host pass in `pure` (MLKEM768 only) mode?
