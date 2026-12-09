# M1 report: chemistry core

Date: 2026-12-09 (Paramaribo, UTC-3). Task spec: `specs/m1-chemistry-core.md`.
Implemented by Claude (commit author `Claude_at_Qimono`) for Albert Gruning,
Qimono (TM).

## What exists now

| Module | What it does |
|---|---|
| `conventions.py` | Bit order helpers. Qubit 0 is the least significant bit; labels and bitstrings read `q[n-1]...q[0]`. |
| `pauli.py` | `PauliSum`: Pauli strings applied as bit flips and phases (`P|b> = i^ny (-1)^popcount(b & zmask) |b ^ xmask>`), never via a dense matrix. Dense `to_matrix()` only for tests and the exact solver. |
| `circuit.py`, `statevector.py` | Gate IR and a NumPy statevector simulator (H, X, Y, Z, S, SDG, RX, RY, RZ, CX, CZ, TWOLEVEL, DIAGPHASE), seeded sampling, 20-qubit default cap. |
| `exact.py` | Exact diagonalization restricted to an electron sector (particle number, alpha and beta counts). |
| `ansatz.py` | `givens1` (HF plus one Givens rotation) and `ry-cx` (hardware-efficient layers). |
| `optimize.py`, `vqe.py` | VQE with COBYLA or Nelder-Mead, energy trace, statevector or finite-shot estimation (qubit-wise commuting groups, standard error), particle-number penalty for `ry-cx`, variational check. |
| `chem/fixtures.py`, `chem/data/h2_sto3g_jw.json` | 46 H2 STO-3G Hamiltonians (0.30 to 2.50 angstrom in 0.05 steps, plus 0.735), Jordan-Wigner, interleaved spin orbitals. |
| `cli.py` | `arangxu chem h2` and `arangxu chem scan h2`, human tables or `--json`. |
| `tools/make_h2_fixtures.py` | Development-only fixture generator. |

Runtime dependencies: Python >= 3.11, NumPy, SciPy. Nothing else.

## Fixture provenance

Generated with `tools/make_h2_fixtures.py` through the preferred path
(`openfermionpyscf`): PySCF 2.15.1, OpenFermion 1.8.1, NumPy 2.5.5,
Python 3.13.18, created 2026-12-09T15:30:30-03:00. The fallback path
(PySCF integrals mapped directly) was also run at 0.735 and 2.0 angstrom and
produced identical Pauli coefficients (maximum difference 0.0). Each
Hamiltonian has 15 Pauli terms. No energy was typed by hand.

## Commands run and results

`python3 -m unittest discover -s tests -v`: 31 tests, all passed (about 4.5 s).
The installed package was also checked from a clean virtual environment
(`pip install .`, then `arangxu --version` and `arangxu chem h2 --json` run
outside the repository).

`arangxu chem h2 --bond 0.735 --solver all` (exact statevector):

| Solver | Energy (Ha) | Error vs exact (mHa) | Evaluations |
|---|---|---|---|
| Hartree-Fock (PySCF reference) | -1.1169989968 | 20.307039 | |
| Exact, sector-restricted | -1.1373060358 | 0 | |
| VQE, `givens1`, statevector | -1.1373060351 | 0.000001 | 22 |

`arangxu chem h2 --shots 20000` (seed 7): VQE estimate -1.1367644393 Ha,
error +0.54 mHa, standard error 1.52 mHa, so the estimate is within 0.4
standard errors of the exact value. This is a finite-shot estimate on a
simulated statevector, not hardware.

`arangxu chem scan h2`: across all 46 bond lengths the largest `givens1` VQE
error was 3.5e-6 mHa (at 0.40 angstrom). The Hartree-Fock error grows from
8.0 mHa at 0.30 angstrom to 20.3 mHa at 0.735 and 233.1 mHa at 2.50
angstrom: mean-field theory fails as the bond breaks (static correlation),
while the two-determinant VQE tracks the exact curve. Exact energy minimum on
the grid: -1.13730604 Ha at 0.735 angstrom.

## Observation: `ry-cx` gets stuck

M1 has no accuracy gate for `ry-cx`, but its behaviour matters for the demo.
At 0.735 angstrom with the default COBYLA and the spec's initial parameters
in [-0.1, 0.1]:

| Layers | maxiter 500 | maxiter 3000 |
|---|---|---|
| 1 | +612.7 mHa | +612.7 mHa |
| 2 (CLI default) | +612.7 mHa | +612.7 mHa |
| 3 | +1.49 mHa | 0.000 mHa (2356 evaluations) |

With 1 or 2 layers the optimizer settles in a two-electron state far above
the ground state (penalty is 0, so it is not a particle-number problem). With
3 layers it reaches the exact energy. This is the textbook barren-landscape
and local-minimum story of hardware-efficient ansatze, and it is worth
showing next to `givens1` rather than hiding.

## Decisions taken during M1

- `chem h2 --solver all` prints three rows: the PySCF Hartree-Fock reference
  (from the fixture), the sector-restricted exact energy and VQE.
- In shot mode the optimizer runs on noisy estimates, then the final energy is
  re-estimated once at the optimum with fresh shots and reported with its
  standard error.
- The `ry-cx` penalty energy is reported in `penalty_hartree`; the reported
  `estimated_energy_hartree` is the physical `<H>` only.
- JSON output passes through a NaN/Infinity filter and is written with
  `allow_nan=False`.

## Open questions

1. Should the CLI default for `--layers` move from 2 to 3 so that `ry-cx`
   converges out of the box, or should 2 stay as the "it gets stuck" example?
2. `SPEC.md` section 10 says each milestone ends with a report in `reports/`,
   but `.gitignore` excludes `reports/`. This report lives in
   `docs/milestones/` instead. Suggested rule: generated run reports go to the
   ignored `reports/`, milestone reports go to `docs/milestones/`.

## Next step

M2 fleet routing (`specs/m2-fleet-routing.md`): QUBO and Ising mapping,
`DIAGPHASE`-based QAOA (the gate already exists), exact and heuristic
baselines.
