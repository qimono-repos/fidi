"""Exact diagonalization with optional sector restriction (SPEC.md section 5.1).

Under Jordan-Wigner, the Hamming weight of a basis state is the number of
electrons. The lowest eigenvalue over the whole Fock space is not automatically
the N-electron ground state, so chemistry always restricts to a sector first.
"""

from __future__ import annotations

import numpy as np

from .pauli import PauliSum


def sector_indices(n_qubits: int, sector: dict | None) -> np.ndarray:
    idx = np.arange(2 ** n_qubits)
    if not sector:
        return idx
    keep = np.ones(len(idx), dtype=bool)
    weight = np.array([bin(b).count("1") for b in idx])
    if "particles" in sector:
        keep &= weight == int(sector["particles"])
    if "alpha" in sector or "beta" in sector:
        order = sector.get("order", "interleaved")
        if order != "interleaved":
            raise ValueError(f"unsupported spin-orbital order {order!r}")
        even = sum(1 << q for q in range(0, n_qubits, 2))
        odd = sum(1 << q for q in range(1, n_qubits, 2))
        n_alpha = np.array([bin(b & even).count("1") for b in idx])
        n_beta = np.array([bin(b & odd).count("1") for b in idx])
        if "alpha" in sector:
            keep &= n_alpha == int(sector["alpha"])
        if "beta" in sector:
            keep &= n_beta == int(sector["beta"])
    unknown = set(sector) - {"particles", "alpha", "beta", "order"}
    if unknown:
        raise ValueError(f"unknown sector keys {sorted(unknown)}")
    out = idx[keep]
    if len(out) == 0:
        raise ValueError(f"sector {sector} is empty for {n_qubits} qubits")
    return out


def ground_state(h: PauliSum, sector: dict | None = None) -> tuple[float, np.ndarray]:
    """Lowest eigenvalue in the sector and its eigenvector in the full space."""
    keep = sector_indices(h.n_qubits, sector)
    m = h.to_matrix()
    if not isinstance(m, np.ndarray):
        m = m.toarray()
    sub = m[np.ix_(keep, keep)]
    vals, vecs = np.linalg.eigh(sub)
    psi = np.zeros(2 ** h.n_qubits, dtype=complex)
    psi[keep] = vecs[:, 0]
    return float(vals[0]), psi
