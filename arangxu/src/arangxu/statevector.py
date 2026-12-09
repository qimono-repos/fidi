"""NumPy statevector simulator (SPEC.md section 5.2).

Gates act by index arithmetic, not by building 2**n matrices: for a gate on
qubit q, pair every index with bit q clear (a0) with the index that has bit q
set (a1) and apply the 2x2 matrix to (a0, a1).
"""

from __future__ import annotations

import numpy as np

from .circuit import Circuit
from .conventions import bitstring_to_index

DEFAULT_MAX_QUBITS = 20
HARD_MAX_QUBITS = 24
NORM_TOL = 1e-10

_S2 = 1 / np.sqrt(2)
_FIXED = {
    "H": np.array([[_S2, _S2], [_S2, -_S2]], dtype=complex),
    "X": np.array([[0, 1], [1, 0]], dtype=complex),
    "Y": np.array([[0, -1j], [1j, 0]], dtype=complex),
    "Z": np.array([[1, 0], [0, -1]], dtype=complex),
    "S": np.array([[1, 0], [0, 1j]], dtype=complex),
    "SDG": np.array([[1, 0], [0, -1j]], dtype=complex),
}


def gate_matrix(name: str, params=()) -> np.ndarray:
    """2x2 matrix of a single-qubit gate. RX/RY/RZ(t) = exp(-i t P / 2)."""
    if name in _FIXED:
        return _FIXED[name]
    (t,) = params
    c, s = np.cos(t / 2), np.sin(t / 2)
    if name == "RX":
        return np.array([[c, -1j * s], [-1j * s, c]], dtype=complex)
    if name == "RY":
        return np.array([[c, -s], [s, c]], dtype=complex)
    if name == "RZ":
        return np.array([[np.exp(-1j * t / 2), 0], [0, np.exp(1j * t / 2)]], dtype=complex)
    raise ValueError(f"no 2x2 matrix for {name}")


def _pairs(n: int, q: int) -> tuple[np.ndarray, np.ndarray]:
    idx = np.arange(2 ** n)
    i0 = idx[(idx >> q) & 1 == 0]
    return i0, i0 | (1 << q)


def apply_single(psi: np.ndarray, u: np.ndarray, q: int, n: int) -> None:
    i0, i1 = _pairs(n, q)
    a0, a1 = psi[i0].copy(), psi[i1].copy()
    psi[i0] = u[0, 0] * a0 + u[0, 1] * a1
    psi[i1] = u[1, 0] * a0 + u[1, 1] * a1


def initial_state(n: int, initial=None) -> np.ndarray:
    dim = 2 ** n
    if initial is None:
        psi = np.zeros(dim, dtype=complex)
        psi[0] = 1.0
        return psi
    if isinstance(initial, str):
        if len(initial) != n:
            raise ValueError(f"bitstring {initial!r} does not have {n} bits")
        psi = np.zeros(dim, dtype=complex)
        psi[bitstring_to_index(initial)] = 1.0
        return psi
    psi = np.array(initial, dtype=complex)
    if psi.shape != (dim,):
        raise ValueError(f"initial state has shape {psi.shape}, expected ({dim},)")
    if abs(np.linalg.norm(psi) - 1) > NORM_TOL:
        raise ValueError("initial state is not normalized")
    return psi


def simulate(circuit: Circuit, initial=None, *, max_qubits: int = DEFAULT_MAX_QUBITS) -> np.ndarray:
    n = circuit.n_qubits
    cap = min(max_qubits, HARD_MAX_QUBITS)
    if n > cap:
        raise ValueError(f"{n} qubits exceeds the simulator cap of {cap}")
    psi = initial_state(n, initial)
    idx = None
    for op in circuit.ops:
        name = op.name
        if name == "CX":
            c, t = op.qubits
            if idx is None:
                idx = np.arange(2 ** n)
            sel = idx[((idx >> c) & 1 == 1) & ((idx >> t) & 1 == 0)]
            other = sel | (1 << t)
            psi[sel], psi[other] = psi[other].copy(), psi[sel].copy()
        elif name == "CZ":
            a, b = op.qubits
            if idx is None:
                idx = np.arange(2 ** n)
            psi[((idx >> a) & 1 == 1) & ((idx >> b) & 1 == 1)] *= -1
        elif name == "TWOLEVEL":
            i, j, t = op.params
            i, j = int(i), int(j)
            ai, aj = psi[i], psi[j]
            c, s = np.cos(t / 2), np.sin(t / 2)
            psi[i] = c * ai - s * aj
            psi[j] = s * ai + c * aj
        elif name == "DIAGPHASE":
            cost, gamma = op.params
            cost = np.asarray(cost, dtype=float)
            if cost.shape != psi.shape:
                raise ValueError("DIAGPHASE cost vector has the wrong length")
            psi *= np.exp(-1j * gamma * cost)
        else:
            apply_single(psi, gate_matrix(name, op.params), op.qubits[0], n)
    norm = np.linalg.norm(psi)
    if abs(norm - 1) > NORM_TOL:
        raise RuntimeError(f"state norm drifted to {norm!r}")
    return psi


def probabilities(psi: np.ndarray) -> np.ndarray:
    p = np.abs(psi) ** 2
    return p / p.sum()


def sample(psi: np.ndarray, shots: int, rng: np.random.Generator) -> np.ndarray:
    """Basis-state indices drawn from |psi|^2."""
    if shots < 1:
        raise ValueError("shots must be at least 1")
    p = probabilities(psi)
    return rng.choice(len(p), size=int(shots), p=p)
