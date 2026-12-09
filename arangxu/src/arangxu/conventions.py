"""Bit and label conventions (SPEC.md section 3).

Qubit 0 is the least significant bit of a basis-state index. Bitstrings and
Pauli labels are both written from qubit n-1 down to qubit 0, so a bitstring
reads as plain base 2 and label position k acts on qubit n-1-k.

NumPy pitfall: ``psi.reshape([2] * n)`` in C order puts qubit n-1 on axis 0,
so qubit q lives on axis n-1-q. Every reshape in this code base uses
:func:`qubit_axis` instead of guessing.
"""

from __future__ import annotations

PAULI_LETTERS = frozenset("IXYZ")


def bitstring_to_index(bits: str) -> int:
    if not bits or set(bits) - {"0", "1"}:
        raise ValueError(f"not a bitstring: {bits!r}")
    return int(bits, 2)


def index_to_bitstring(index: int, n_qubits: int) -> str:
    if not 0 <= index < 2 ** n_qubits:
        raise ValueError(f"index {index} out of range for {n_qubits} qubits")
    return format(index, f"0{n_qubits}b")


def label_qubit(label: str, q: int) -> str:
    """Letter of ``label`` that acts on qubit ``q``."""
    n = len(label)
    if not 0 <= q < n:
        raise ValueError(f"qubit {q} out of range for label {label!r}")
    return label[n - 1 - q]


def qubit_axis(q: int, n_qubits: int) -> int:
    """Axis of qubit ``q`` in ``psi.reshape([2] * n_qubits)`` (C order)."""
    return n_qubits - 1 - q


def popcount(x: int) -> int:
    return bin(x).count("1")
