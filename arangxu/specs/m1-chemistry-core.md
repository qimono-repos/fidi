# M1: chemistry core (Pauli algebra, statevector, exact solver, H2 VQE, CLI)

Status: **ready to implement**. Written 2026-12-03 (Paramaribo, UTC-3).
Read `AGENTS.md` and `SPEC.md` sections 2, 3, 5.1 to 5.4 and 6.1 first.

## Goal

`arangxu chem h2` and `arangxu chem scan h2` compute the H2 (STO-3G) ground
state with an exact solver and with VQE on our own NumPy statevector simulator,
and print both side by side. No quantum SDK is needed at runtime.

## Files to create

```
pyproject.toml
src/arangxu/__init__.py            __version__ = "0.1.0.dev0"
src/arangxu/__main__.py            python -m arangxu -> cli.main()
src/arangxu/conventions.py         bit and label helpers (SPEC section 3)
src/arangxu/pauli.py               PauliSum
src/arangxu/circuit.py             Op, Circuit
src/arangxu/statevector.py         simulate, sample
src/arangxu/exact.py               ground_state with sector restriction
src/arangxu/optimize.py            minimize wrapper: trace, seeds, multi-start
src/arangxu/ansatz.py              givens1, ry_cx
src/arangxu/vqe.py                 run_vqe
src/arangxu/chem/__init__.py
src/arangxu/chem/fixtures.py       load and validate fixtures
src/arangxu/chem/data/h2_sto3g_jw.json
src/arangxu/cli.py                 argparse; chem subcommands only in M1
tools/make_h2_fixtures.py          development only
tests/test_conventions.py, test_pauli.py, test_statevector.py, test_exact.py,
tests/test_fixtures.py, test_vqe.py, test_cli_chem.py
```

## pyproject.toml

- Build backend: `setuptools>=61` (`setuptools.build_meta`), `src/` layout,
  package data `arangxu/chem/data/*.json`.
- `requires-python = ">=3.11"`, `dependencies = ["numpy>=1.24", "scipy>=1.10"]`.
- Extras: `fixtures = ["pyscf", "openfermion", "openfermionpyscf"]` (dev only),
  `qiskit = ["qiskit>=1.0", "qiskit-aer"]` (declared now, used in M7).
- Script: `arangxu = "arangxu.cli:main"`. License `AGPL-3.0-or-later`.

## conventions.py

- `bitstring_to_index("0011") == 3` (the string is `q[n-1]...q[0]`, so it is
  plain base-2).
- `index_to_bitstring(3, 4) == "0011"`.
- `label_qubit(label, q)` returns the letter acting on qubit `q`, which is
  `label[n-1-q]`.
- NumPy pitfall to document in a comment: `psi.reshape([2]*n)` in C order puts
  qubit `n-1` on axis 0, so qubit `q` is axis `n-1-q`.

## pauli.py: `PauliSum`

```python
class PauliSum:
    def __init__(self, terms, n_qubits=None): ...   # merge duplicates, drop |c| < 1e-14
    n_qubits: int
    terms: list[tuple[str, float]]
    def is_diagonal(self) -> bool
    def diagonal(self) -> numpy.ndarray            # only for I/Z sums, length 2**n
    def apply(self, psi) -> numpy.ndarray           # H |psi>
    def expectation(self, psi) -> float             # assert |imag| < 1e-10
    def to_matrix(self)                             # dense n<=12, scipy.sparse n<=16
    def one_norm(self, include_identity=False) -> float
    def __add__(self, other); def __mul__(self, scalar)
```

Applying one Pauli string `P` to `psi` without a matrix:

- `xmask` = bits where the letter is X or Y; `zmask` = bits where it is Z or Y;
  `ny` = number of Y letters.
- For every basis index `b`: `P|b> = i**ny * (-1)**popcount(b & zmask) * |b ^ xmask>`.
- Vectorized: `idx = arange(2**n)`; `out[idx ^ xmask] = phase(idx) * psi[idx]`.
- Check: `Y|0> = i|1>` and `Y|1> = -i|0>`.

## circuit.py and statevector.py

- `Op(name, qubits, params)`; `Circuit(n_qubits, ops)`.
- Gates: `H X Y Z S SDG RX RY RZ CX CZ`, `TWOLEVEL(i, j, theta)` and
  `DIAGPHASE(cost_vector, gamma)` (the latter is used in M2).
- `TWOLEVEL(i, j, t)`: `a_i' = cos(t/2) a_i - sin(t/2) a_j`,
  `a_j' = sin(t/2) a_i + cos(t/2) a_j`, all other amplitudes unchanged.
- `simulate(circuit, initial=None)`: initial is `None` (all zeros), a bitstring
  or a normalized vector. Default cap 20 qubits, hard cap 24. Check the norm
  within 1e-10 at the end.
- `sample(psi, shots, rng)`: indices drawn from `|psi|^2`.

## exact.py

```python
def ground_state(h: PauliSum, sector: dict | None = None) -> tuple[float, numpy.ndarray]
```

- `sector=None`: lowest eigenvalue of the full matrix (`numpy.linalg.eigh`).
- `sector={"particles": 2}`: keep basis states with Hamming weight 2.
- `sector={"alpha": 1, "beta": 1, "order": "interleaved"}`: alpha electrons on
  even qubits, beta on odd qubits.
- Return the energy and the eigenvector embedded back into the full space.

## ansatz.py

- `givens1(hf="0011", excited="1100")`: one parameter, circuit = prepare `hf`,
  then `TWOLEVEL(index(hf), index(excited), theta)`.
- `ry_cx(n, layers)`: `layers` blocks of (RY on every qubit, CX ladder
  `0->1, 1->2, ..., n-2 -> n-1`) plus a final RY layer; `n*(layers+1)`
  parameters; initial parameters from the seeded RNG in `[-0.1, 0.1]`.

## vqe.py

```python
def run_vqe(h, ansatz, *, n_electrons=None, sector=None, optimizer="COBYLA",
            maxiter=500, shots=None, seed=7, penalty_mu=1.0, compute_exact=True) -> dict
```

- Statevector mode (`shots=None`): exact expectation.
- Shot mode: greedy qubit-wise commuting grouping (terms sorted by `|c|`
  descending); per group rotate (`X`: H, `Y`: SDG then H), sample `shots`
  bitstrings, compute per sample `sum_i c_i * prod_{q in support_i} (1 - 2 bit_q)`;
  group mean and standard error `std / sqrt(shots)`; total standard error is
  the root sum of squares over groups; the identity term is added exactly.
- `ry_cx` runs on `H + penalty`, with the penalty as a diagonal vector
  `penalty_mu * (popcount(b) - n_electrons)**2` (no Pauli products needed).
  Report the penalty contribution separately and add a warning.
- Variational check (statevector, `givens1`): `E_vqe >= E_exact - 1e-9`,
  otherwise return `status = "error"` with a clear message.
- Result keys: `estimated_energy_hartree`, `exact_energy_hartree`,
  `error_millihartree`, `standard_error_hartree` (shots only), `parameters`,
  `evaluations`, `trace` (list of `[evaluation, energy]`), `status`, `ansatz`,
  `backend` (`"statevector"` or `"statevector-shots"`), `shots`, `seed`, `warnings`.

## Fixtures: tools/make_h2_fixtures.py (development only)

- Install in a throwaway environment: `pip install pyscf openfermion openfermionpyscf`.
- Grid: 0.30 to 2.50 angstrom in steps of 0.05, plus 0.735. Atoms at
  `(0, 0, 0)` and `(0, 0, R)`, STO-3G, charge 0, multiplicity 1.
- Preferred path: OpenFermion `MolecularData` + `openfermionpyscf.run_pyscf`
  (SCF and FCI) + `get_fermion_operator` + `jordan_wigner`. If
  `openfermionpyscf` does not install against current PySCF, compute the MO
  integrals with PySCF directly, build an `InteractionOperator` in the
  interleaved spin-orbital order and map it; record which path ran.
- Convert each OpenFermion term `((q, "X"), ...)` to our label with qubit `q`
  at string position `n-1-q`. Coefficients must be real (`|imag| < 1e-12`).
- Output `src/arangxu/chem/data/h2_sto3g_jw.json`:

```json
{
  "schema": "arangxu.hamiltonian-set/1",
  "molecule": "H2",
  "basis": "sto-3g",
  "mapping": "jordan-wigner",
  "spin_orbital_order": "interleaved-alpha-beta",
  "n_qubits": 4,
  "n_electrons": 2,
  "hf_bitstring": "0011",
  "doubly_excited_bitstring": "1100",
  "entries": [
    {
      "bond_length_angstrom": 0.735,
      "geometry_angstrom": [["H", [0, 0, 0]], ["H", [0, 0, 0.735]]],
      "nuclear_repulsion_hartree": "<from PySCF>",
      "terms": [{"pauli": "IIII", "coefficient": "<number>"}],
      "hf_energy_hartree": "<from PySCF>",
      "fci_energy_hartree": "<from PySCF>"
    }
  ],
  "provenance": {
    "generator": "tools/make_h2_fixtures.py",
    "path": "openfermionpyscf | pyscf-direct",
    "versions": {"python": "", "pyscf": "", "openfermion": ""},
    "created": "<ISO 8601, Paramaribo UTC-3>"
  }
}
```

The strings in angle brackets are placeholders for generated numbers. Never
type energies by hand. The constant (`IIII`) term includes nuclear repulsion.

## CLI (M1 part)

```
arangxu chem h2 [--bond 0.735] [--solver exact|vqe|all] [--ansatz givens1|ry-cx]
                [--layers 2] [--shots N] [--seed 7] [--json]
arangxu chem scan h2 [--solver exact|vqe|all] [--json]
```

- `--bond` must match a grid value within 1e-9; otherwise exit 3 and list the
  three nearest available values. Never interpolate Hamiltonians.
- Human output: a small table with solver, energy (Ha), error (mHa),
  evaluations, wall time. `chem scan` prints R, HF, exact, VQE, error per row.
- Exit codes per `SPEC.md` 6.1.

## Tests (unittest)

1. Conventions: `<01|IZ|01> = -1`, `<10|IZ|10> = +1`, `<01|ZI|01> = +1`.
2. `PauliSum.apply` equals `to_matrix() @ psi` for random 3-qubit sums and
   states (seeded), within 1e-12. `Y|0> = i|1>`.
3. Gates: `RY(pi)|0> = |1>` up to 1e-12; CX with control q0 and target q1 maps
   index 1 to index 3; `TWOLEVEL` preserves the norm.
4. Sector restriction: for `H = -N` (N = number operator on 4 qubits) the full
   minimum is -4 and the `particles=2` minimum is -2.
5. Fixtures, for every entry: sector-restricted exact energy equals
   `fci_energy_hartree` within 1e-8; `<HF|H|HF>` equals `hf_energy_hartree`
   within 1e-8; all coefficients finite and real.
6. VQE `givens1`, every entry: `|E_vqe - E_exact| < 1e-6` Ha and the
   variational check holds.
7. VQE shots at 0.735 with `shots=20000, seed=7`: reported standard error is
   positive and `|E_shots - E_exact| < 5 * standard_error`.
8. `ry_cx` with 2 layers runs, returns a status and the penalty warning (no
   accuracy gate in M1).
9. CLI: `chem h2 --bond 0.735 --solver all --json` exits 0 with the documented
   keys; `--bond 0.7351` exits 3; an unknown flag exits 2; JSON has no NaN.

## Acceptance

```bash
python3 -m unittest discover -s tests -v
python3 -m arangxu chem h2 --bond 0.735 --solver all
python3 -m arangxu chem scan h2 --solver all
```

All tests pass; the scan shows HF drifting away from the exact energy as the
bond stretches while `givens1` VQE tracks the exact curve. Report the actual
numbers you observed in the handoff, not expected ones.

## Out of scope for M1

Bridge, MCP, fleet routing, packaging, optional SDK backends, LiH.
