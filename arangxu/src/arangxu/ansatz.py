"""Parameterized circuits for VQE (SPEC.md section 5.3)."""

from __future__ import annotations

from dataclasses import dataclass, field

import numpy as np

from .circuit import Circuit
from .conventions import bitstring_to_index


@dataclass
class Ansatz:
    name: str
    n_qubits: int
    n_params: int
    conserves_particles: bool
    initial_params: np.ndarray
    _build: object = field(repr=False)

    def circuit(self, params) -> Circuit:
        params = np.atleast_1d(np.asarray(params, dtype=float))
        if params.shape != (self.n_params,):
            raise ValueError(f"{self.name} needs {self.n_params} parameters, got {params.shape}")
        return self._build(params)


def givens1(hf: str = "0011", excited: str = "1100") -> Ansatz:
    """HF state plus one Givens rotation towards the doubly excited determinant.

    For H2 in STO-3G the singlet ground state lies in the span of these two
    determinants, so one angle reaches the full-CI energy of the fixture.
    """
    if len(hf) != len(excited):
        raise ValueError("hf and excited bitstrings differ in length")
    n = len(hf)
    i, j = bitstring_to_index(hf), bitstring_to_index(excited)

    def build(p):
        c = Circuit(n)
        for q in range(n):
            if (i >> q) & 1:
                c.add("X", q)
        c.add("TWOLEVEL", params=(i, j, float(p[0])))
        return c

    return Ansatz("givens1", n, 1, True, np.zeros(1), build)


def ry_cx(n: int, layers: int = 2, seed: int = 7) -> Ansatz:
    """Hardware-efficient layers: RY on every qubit, CX ladder; final RY layer."""
    if n < 1 or layers < 0:
        raise ValueError("ry_cx needs n >= 1 and layers >= 0")
    n_params = n * (layers + 1)
    init = np.random.default_rng(seed).uniform(-0.1, 0.1, size=n_params)

    def build(p):
        c = Circuit(n)
        k = 0
        for _ in range(layers):
            for q in range(n):
                c.add("RY", q, params=(float(p[k]),))
                k += 1
            for q in range(n - 1):
                c.add("CX", q, q + 1)
        for q in range(n):
            c.add("RY", q, params=(float(p[k]),))
            k += 1
        return c

    return Ansatz("ry-cx", n, n_params, False, init, build)
