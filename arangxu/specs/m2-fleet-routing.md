# M2: fleet routing (QUBO, QAOA, classical baselines, CLI)

Status: **ready to implement after M1**. Written 2026-12-03 (Paramaribo, UTC-3).
Read `AGENTS.md` and `SPEC.md` sections 2, 3, 5.5, 5.6 and 6.1 first.
Reuses M1's `circuit.py`, `statevector.py` and `optimize.py`.

## Goal

`arangxu fleet demo drones-2x6 --solver all` plans routes for a small drone
fleet with an exact solver, a classical heuristic and a two-stage QAOA
pipeline, and prints a side-by-side comparison with honest gaps.

## Files to create

```
src/arangxu/qubo.py                QUBO, Ising conversion, cost vector, brute force
src/arangxu/qaoa.py                run_qaoa
src/arangxu/fleet/__init__.py
src/arangxu/fleet/model.py         instance loading, validation, distance matrix
src/arangxu/fleet/classical.py     tsp_exact, held_karp, joint_exact, heuristic
src/arangxu/fleet/encode.py        assignment_qubo, tsp_qubo, decoders, feasibility
src/arangxu/fleet/solve.py         orchestration and report
src/arangxu/fleet/data/robots-2x4.json, drones-2x6.json, drones-3x6.json
tests/test_qubo.py, test_qaoa.py, test_fleet_classical.py,
tests/test_fleet_encode.py, test_fleet_solve.py, test_cli_fleet.py
```

## Instance schema `arangxu.fleet/1`

```json
{
  "schema": "arangxu.fleet/1",
  "name": "drones-2x6",
  "units": "km",
  "depot": {"id": "HQ", "xy": [0, 0]},
  "robots": [{"id": "drone-1"}, {"id": "drone-2"}],
  "sites": [
    {"id": "A", "xy": [2, 7]}, {"id": "B", "xy": [3, 9]}, {"id": "C", "xy": [8, 8]},
    {"id": "D", "xy": [9, 3]}, {"id": "E", "xy": [6, 1]}, {"id": "F", "xy": [1, 4]}
  ],
  "objective": "total-distance"
}
```

- `drones-3x6`: same depot and sites, robots `drone-1..drone-3`.
- `robots-2x4`: depot `HQ (0,0)`, sites `A (0,4)`, `B (4,4)`, `C (4,0)`,
  `D (2,6)`, robots `robot-1`, `robot-2`.
- Validation: unique ids, finite coordinates, `1 <= k <= 3`, `1 <= n <= 10`.
  Distances are Euclidean; index 0 is the depot, sites are 1..n in file order.

## qubo.py

```python
class QUBO:
    n: int
    Q: numpy.ndarray        # upper triangular, diagonal = linear terms
    offset: float
    def energy(self, x) -> float
    def cost_vector(self) -> numpy.ndarray     # cost[b] = energy(bits of b), x_i = bit i of b
    def to_ising(self) -> tuple[float, numpy.ndarray, numpy.ndarray]   # (const, h, J upper)
    def brute_force(self) -> tuple[float, list[int]]                   # min, all argmin indices
```

Ising conversion with `x_i = (1 - z_i) / 2` (SPEC 5.5):
`Q[i,i] x_i` gives `const += Q[i,i]/2`, `h_i -= Q[i,i]/2`;
`Q[i,j] x_i x_j` (i < j) gives `const += Q[i,j]/4`, `h_i -= Q[i,j]/4`,
`h_j -= Q[i,j]/4`, `J[i,j] += Q[i,j]/4`.

## qaoa.py

```python
def run_qaoa(qubo, *, p=2, starts=8, maxiter=300, shots=2048, seed=7,
             feasible=None, optimal_indices=None) -> dict
```

- State: start from `|+>^n`, then per layer `DIAGPHASE(cost_norm, gamma_l)`
  followed by `RX(2 beta_l)` on every qubit. `cost_norm = cost / max|cost|`.
- Objective: `sum_b |psi_b|^2 * cost_norm[b]`, minimized with COBYLA from
  `starts` seeded initial points (`gamma` in `[0, pi]`, `beta` in `[0, pi/2]`).
- `feasible(index) -> bool` is supplied by the caller for decoding.
- Result: `parameters`, `expected_cost` (original units), `prob_optimal`
  (needs `optimal_indices`), `prob_feasible`, `most_probable_index`,
  `best_feasible_sample` (lowest cost feasible index among `shots` samples,
  or `null`), `evaluations`, `wall_time_s`, `n_qubits`, `p`, `seed`.

## fleet/classical.py

- `tsp_exact(dist, sites)`: permutations for `m <= 8`, otherwise Held-Karp
  (`m <= 12`). Routes start and end at the depot (index 0).
- `held_karp(dist, sites)`: dynamic programming, used to cross-check `tsp_exact`.
- `joint_exact(instance)`: all `k**n` assignments times `tsp_exact` per robot;
  allowed for `n <= 8`, `k <= 3`. Returns the exact joint optimum.
- `heuristic(instance)`: polar-angle sweep around the depot split into `k`
  contiguous balanced groups, nearest neighbour per group, then 2-opt.

## fleet/encode.py

Let `d_max` be the largest distance among all pairs including the depot.

- `assignment_qubo(instance, C=1.0, B=None, A=None)`: variables `x[i,r]` with
  qubit index `i*k + r` (sites `i = 0..n-1`).
  `A * sum_i (1 - sum_r x[i,r])^2 + B * sum_r (sum_i x[i,r] - n/k)^2 + C * sum_r sum_{i<j} d[i,j] x[i,r] x[j,r]`.
  Defaults: `B = d_max`, `A = C*(n-1)*d_max + B*(2n+1) + 1` (larger than any
  gain from breaking one site's one-hot constraint).
- `tsp_qubo(dist, sites, A2=None)`: variables `y[i,t]` with qubit index
  `i*m + t` (steps `t = 0..m-1`).
  `A2 * sum_i (1 - sum_t y[i,t])^2 + A2 * sum_t (1 - sum_i y[i,t])^2 + sum_t sum_{i!=j} d[i,j] y[i,t] y[j,t+1] + sum_i d[0,i] y[i,0] + sum_i d[i,0] y[i,m-1]`.
  The consecutive-step sum runs over `t = 0..m-2`.
  Default `A2 = (m+1)*d_max + 1` (larger than any valid tour length).
- Decoders: `decode_assignment(index)` returns a site-to-robot map or `None`
  if any site is not assigned exactly once; `decode_tour(index)` returns the
  visiting order or `None` if the bits are not a permutation matrix.
- Expand squared constraints into `Q` exactly; do not drop constant terms
  (keep them in `offset`) so that QUBO energies equal real costs on feasible bitstrings.

## fleet/solve.py

```python
def solve(instance, solver="all", *, p=2, shots=2048, seed=7) -> dict
```

- `exact`: `joint_exact`.
- `heuristic`: `heuristic`.
- `qaoa`: stage 1 QAOA on `assignment_qubo` (best feasible sample; if none,
  fall back to the heuristic assignment and set `fallback: true`), then stage 2
  QAOA on `tsp_qubo` per robot with `m >= 2` (a robot with one site has a
  trivial route; with zero sites it stays at the depot).
- `all`: all three, plus `gap_percent` of every solver against `exact`
  (`(total - exact) / exact * 100`) and the decomposition gap of the two-stage
  method with exact stages (stage 1 brute force plus `tsp_exact`), so the
  report separates "error from decomposition" and "error from QAOA".
- Report keys per solver: `routes` (`robot`, `sites`, `length_km`),
  `total_length_km`, `feasible`, `gap_percent`, `wall_time_s`, and for QAOA a
  `stages` list with the `run_qaoa` fields and resource counts
  (`n_qubits`, `cx_estimate = 2 * nonzero(J)` per layer, `p`).

## CLI (M2 part)

```
arangxu fleet demo NAME [--solver exact|heuristic|qaoa|all] [--p 2] [--shots N] [--seed 7] [--json]
arangxu fleet solve INSTANCE.json [same options]
arangxu fleet list                 # bundled instances
```

Human output: one table per solver with robot, route (`HQ > A > F > HQ`),
length (km), then a summary table with totals and gaps.

## Tests (unittest)

1. `QUBO.energy` equals the Ising energy for every `x` of random 5-variable
   instances (seeded); `cost_vector()[b]` uses `x_i = bit i of b`.
2. `brute_force` returns the true minimum and all minimizers.
3. QAOA on a 2-variable QUBO with a unique minimum: `prob_optimal > 0.25`
   (uniform) with `p=2, seed=7`; state norm 1 within 1e-10.
4. `tsp_exact` equals `held_karp` on seeded random instances with 6 sites.
5. Stage 2 penalty check: for every robot route with `m <= 4` produced from
   the bundled instances and for seeded random 3- and 4-site sets, the minimum
   of `tsp_qubo` equals the exact tour length within 1e-9 and every minimizer
   decodes to an optimal tour (either direction).
6. Stage 1 penalty check: for `robots-2x4` and `drones-2x6`, every minimizer of
   `assignment_qubo` is feasible (one robot per site).
7. `solve(..., "all")` on `robots-2x4` and `drones-2x6`: every total is
   `>= exact - 1e-9`, every gap `>= -1e-9`, routes cover every site exactly
   once, JSON has no NaN.
8. CLI: `fleet demo drones-2x6 --solver all --json` exits 0; unknown demo
   name exits 3; unknown flag exits 2.

## Acceptance

```bash
python3 -m unittest discover -s tests -v
python3 -m arangxu fleet demo drones-2x6 --solver all
python3 -m arangxu fleet demo drones-3x6 --solver all --p 1
```

Report the observed gaps (decomposition and QAOA) in the handoff. A QAOA gap
larger than zero is an honest result, not a failure.

## Out of scope for M2

Bridge, MCP, makespan objective, haversine distances, D-Wave or other
hardware backends, more than 3 robots or 10 sites.
