"""Variational quantum eigensolver on the NumPy statevector (SPEC.md section 5.3).

Two estimation modes, always labelled in the result:

* ``statevector``: exact expectation <psi|H|psi>, no sampling noise.
* ``statevector-shots``: the same simulated state, measured with a finite
  number of seeded shots per qubit-wise commuting group. This imitates what
  hardware returns; it is still a simulation, not hardware.
"""

from __future__ import annotations

import math

import numpy as np

from . import exact as _exact
from . import optimize as _opt
from .ansatz import Ansatz
from .pauli import PauliSum
from .statevector import apply_single, gate_matrix, sample, simulate

VARIATIONAL_TOL = 1e-9


# measurement grouping
def qwc_groups(h: PauliSum) -> list[list[tuple[str, float]]]:
    """Greedy qubit-wise commuting groups, terms sorted by |c| descending.

    The identity term is left out; it is added to the estimate exactly.
    """
    terms = [(lab, c) for lab, c in h.terms if set(lab) != {"I"}]
    terms.sort(key=lambda t: -abs(t[1]))
    groups: list[list[tuple[str, float]]] = []
    bases: list[list[str]] = []
    for lab, c in terms:
        for g, basis in zip(groups, bases):
            if all(a == "I" or b == "I" or a == b for a, b in zip(lab, basis)):
                g.append((lab, c))
                for k, a in enumerate(lab):
                    if a != "I":
                        basis[k] = a
                break
        else:
            groups.append([(lab, c)])
            bases.append(list(lab))
    return groups


def _rotate_into(psi: np.ndarray, basis: list[str], n: int) -> np.ndarray:
    out = psi.copy()
    for pos, letter in enumerate(basis):
        q = n - 1 - pos
        if letter == "X":
            apply_single(out, gate_matrix("H"), q, n)
        elif letter == "Y":
            apply_single(out, gate_matrix("SDG"), q, n)
            apply_single(out, gate_matrix("H"), q, n)
    return out


def shot_estimate(h: PauliSum, psi: np.ndarray, shots: int,
                  rng: np.random.Generator) -> tuple[float, float]:
    """Finite-shot estimate of <H> and its standard error."""
    n = h.n_qubits
    total = h.identity_coefficient()
    var = 0.0
    for group in qwc_groups(h):
        basis = ["I"] * n
        for lab, _ in group:
            for k, a in enumerate(lab):
                if a != "I":
                    basis[k] = a
        idx = sample(_rotate_into(psi, basis, n), shots, rng)
        values = np.zeros(shots)
        for lab, c in group:
            prod = np.ones(shots)
            for pos, a in enumerate(lab):
                if a != "I":
                    q = n - 1 - pos
                    prod *= 1 - 2 * ((idx >> q) & 1)
            values += c * prod
        total += float(values.mean())
        if shots > 1:
            var += float(values.std(ddof=1)) ** 2 / shots
    return total, math.sqrt(var)


# driver
def run_vqe(h: PauliSum, ansatz: Ansatz, *, n_electrons: int | None = None,
            sector: dict | None = None, optimizer: str = "COBYLA", maxiter: int = 500,
            shots: int | None = None, seed: int = 7, penalty_mu: float = 1.0,
            compute_exact: bool = True) -> dict:
    if ansatz.n_qubits != h.n_qubits:
        raise ValueError("ansatz and Hamiltonian have different qubit counts")
    if sector is None and n_electrons is not None:
        sector = {"particles": n_electrons}
    warnings: list[str] = []
    rng = np.random.default_rng(seed)
    n = h.n_qubits

    penalty = None
    if not ansatz.conserves_particles:
        if n_electrons is None:
            raise ValueError(f"{ansatz.name} does not conserve particles; pass n_electrons")
        weights = np.array([bin(b).count("1") for b in range(2 ** n)])
        penalty = penalty_mu * (weights - n_electrons) ** 2.0
        warnings.append(
            f"{ansatz.name} does not conserve particle number: optimized H + "
            f"{penalty_mu} * (N - {n_electrons})^2; penalty reported separately")

    def energy_parts(params):
        psi = simulate(ansatz.circuit(params))
        if shots is None:
            e, se = h.expectation(psi), None
            pen = float(np.dot(np.abs(psi) ** 2, penalty)) if penalty is not None else 0.0
        else:
            e, se = shot_estimate(h, psi, shots, rng)
            if penalty is not None:
                pen = float(penalty[sample(psi, shots, rng)].mean())
            else:
                pen = 0.0
        return e, se, pen

    def objective(params):
        e, _, pen = energy_parts(params)
        return e + pen

    res = _opt.minimize(objective, ansatz.initial_params, method=optimizer,
                        maxiter=maxiter, seed=seed)
    params = res["x"]
    # Final report: one more evaluation at the optimum (fresh shots in shot mode).
    e, se, pen = energy_parts(params)
    if not res["success"]:
        warnings.append(f"optimizer did not report convergence: {res['message']}")

    result = {
        "status": "ok",
        "ansatz": ansatz.name,
        "backend": "statevector" if shots is None else "statevector-shots",
        "shots": shots,
        "seed": seed,
        "optimizer": optimizer,
        "estimated_energy_hartree": e,
        "standard_error_hartree": se,
        "penalty_hartree": pen if penalty is not None else None,
        "exact_energy_hartree": None,
        "error_millihartree": None,
        "parameters": [float(p) for p in params],
        "evaluations": res["evaluations"],
        "trace": res["trace"],
        "warnings": warnings,
    }
    if shots is not None:
        warnings.append(f"finite-shot estimate ({shots} shots per group) on a simulated "
                        "statevector, not hardware")

    if compute_exact:
        e_exact, _ = _exact.ground_state(h, sector)
        result["exact_energy_hartree"] = e_exact
        result["error_millihartree"] = (e - e_exact) * 1000.0
        if shots is None and ansatz.conserves_particles and e < e_exact - VARIATIONAL_TOL:
            result["status"] = "error"
            result["message"] = (
                f"variational check failed: VQE energy {e!r} is below the sector-restricted "
                f"exact energy {e_exact!r}; this points to a sector or qubit-order mismatch")
    return result
