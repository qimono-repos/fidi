"""Pauli sums applied as bit flips and phases (SPEC.md section 5.1).

For one Pauli string P and a basis index b:

    P|b> = i**ny * (-1)**popcount(b & zmask) * |b ^ xmask>

where xmask marks qubits carrying X or Y, zmask marks qubits carrying Z or Y,
and ny counts the Y letters. (Y = i X Z, so the Z part acts first on |b>.)
"""

from __future__ import annotations

from collections import OrderedDict

import numpy as np

from .conventions import PAULI_LETTERS

_DENSE_MAX = 12
_SPARSE_MAX = 16

_I = np.eye(2, dtype=complex)
_X = np.array([[0, 1], [1, 0]], dtype=complex)
_Y = np.array([[0, -1j], [1j, 0]], dtype=complex)
_Z = np.array([[1, 0], [0, -1]], dtype=complex)
_MATS = {"I": _I, "X": _X, "Y": _Y, "Z": _Z}


def _masks(label: str) -> tuple[int, int, int]:
    n = len(label)
    xmask = zmask = ny = 0
    for pos, letter in enumerate(label):
        q = n - 1 - pos
        if letter in "XY":
            xmask |= 1 << q
        if letter in "ZY":
            zmask |= 1 << q
        if letter == "Y":
            ny += 1
    return xmask, zmask, ny


def _parity(values: np.ndarray) -> np.ndarray:
    """popcount(values) mod 2 for a non-negative integer array."""
    v = values.copy()
    p = np.zeros_like(v)
    while np.any(v):
        p ^= v & 1
        v >>= 1
    return p


class PauliSum:
    def __init__(self, terms, n_qubits: int | None = None):
        merged: "OrderedDict[str, float]" = OrderedDict()
        for label, coeff in terms:
            if not isinstance(label, str) or not label or set(label) - PAULI_LETTERS:
                raise ValueError(f"invalid Pauli label {label!r}")
            if n_qubits is None:
                n_qubits = len(label)
            if len(label) != n_qubits:
                raise ValueError(f"label {label!r} does not have {n_qubits} letters")
            c = complex(coeff)
            if abs(c.imag) > 1e-12:
                raise ValueError(f"coefficient of {label} is not real: {coeff}")
            merged[label] = merged.get(label, 0.0) + float(c.real)
        if n_qubits is None:
            raise ValueError("empty PauliSum needs n_qubits")
        self.n_qubits = int(n_qubits)
        self.terms = [(lab, c) for lab, c in merged.items() if abs(c) >= 1e-14]
        self._compiled = [(*_masks(lab), c) for lab, c in self.terms]
        self._diag = None

    # structure
    def is_diagonal(self) -> bool:
        return all(set(lab) <= {"I", "Z"} for lab, _ in self.terms)

    def identity_coefficient(self) -> float:
        return sum(c for lab, c in self.terms if set(lab) == {"I"})

    def diagonal(self) -> np.ndarray:
        if not self.is_diagonal():
            raise ValueError("diagonal() needs a sum of I and Z strings")
        if self._diag is None:
            idx = np.arange(2 ** self.n_qubits)
            d = np.zeros(2 ** self.n_qubits)
            for _, zmask, _, c in self._compiled:
                d += c * (1 - 2 * _parity(idx & zmask))
            self._diag = d
        return self._diag

    # action
    def apply(self, psi: np.ndarray) -> np.ndarray:
        psi = np.asarray(psi, dtype=complex)
        if psi.shape != (2 ** self.n_qubits,):
            raise ValueError(f"state has shape {psi.shape}, expected ({2 ** self.n_qubits},)")
        if self.is_diagonal():
            return self.diagonal() * psi
        idx = np.arange(2 ** self.n_qubits)
        out = np.zeros_like(psi)
        for xmask, zmask, ny, c in self._compiled:
            phase = (1j ** ny) * (1 - 2 * _parity(idx & zmask))
            out[idx ^ xmask] += c * phase * psi
        return out

    def expectation(self, psi: np.ndarray) -> float:
        psi = np.asarray(psi, dtype=complex)
        val = np.vdot(psi, self.apply(psi))
        if abs(val.imag) > 1e-10:
            raise ValueError(f"expectation has imaginary part {val.imag}")
        return float(val.real)

    def to_matrix(self):
        n = self.n_qubits
        if n > _SPARSE_MAX:
            raise ValueError(f"to_matrix supports at most {_SPARSE_MAX} qubits")
        if n <= _DENSE_MAX:
            m = np.zeros((2 ** n, 2 ** n), dtype=complex)
            for lab, c in self.terms:
                k = np.array([[1.0 + 0j]])
                for letter in lab:  # kron(P[n-1], ..., P[0])
                    k = np.kron(k, _MATS[letter])
                m += c * k
            return m
        from scipy import sparse

        mats = {k: sparse.csr_matrix(v) for k, v in _MATS.items()}
        m = sparse.csr_matrix((2 ** n, 2 ** n), dtype=complex)
        for lab, c in self.terms:
            k = sparse.csr_matrix(np.array([[1.0 + 0j]]))
            for letter in lab:
                k = sparse.kron(k, mats[letter], format="csr")
            m = m + c * k
        return m

    def one_norm(self, include_identity: bool = False) -> float:
        return float(sum(abs(c) for lab, c in self.terms
                         if include_identity or set(lab) != {"I"}))

    # arithmetic
    def __add__(self, other: "PauliSum") -> "PauliSum":
        if not isinstance(other, PauliSum):
            return NotImplemented
        if other.n_qubits != self.n_qubits:
            raise ValueError("qubit counts differ")
        return PauliSum(self.terms + other.terms, self.n_qubits)

    def __mul__(self, scalar: float) -> "PauliSum":
        return PauliSum([(lab, c * float(scalar)) for lab, c in self.terms], self.n_qubits)

    __rmul__ = __mul__

    def __len__(self) -> int:
        return len(self.terms)

    def __repr__(self) -> str:
        return f"PauliSum({len(self.terms)} terms, {self.n_qubits} qubits)"
