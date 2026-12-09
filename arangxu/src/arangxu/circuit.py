"""Minimal circuit IR (SPEC.md section 5.2).

An ``Op`` is a gate name, the qubits it acts on and its parameters. Qubit
indices follow SPEC.md section 3 (qubit 0 is the least significant bit).
Special operations:

* ``TWOLEVEL`` with params ``(i, j, theta)`` rotates basis amplitudes i and j
  by theta/2 (a Givens rotation) and leaves every other amplitude alone.
* ``DIAGPHASE`` with params ``(cost_vector, gamma)`` multiplies amplitude b by
  exp(-i * gamma * cost[b]) (QAOA cost layer, used from M2 on).
"""

from __future__ import annotations

from dataclasses import dataclass, field

SINGLE = {"H", "X", "Y", "Z", "S", "SDG", "RX", "RY", "RZ"}
ROTATIONS = {"RX", "RY", "RZ"}
TWO = {"CX", "CZ"}
SPECIAL = {"TWOLEVEL", "DIAGPHASE"}
GATES = SINGLE | TWO | SPECIAL


@dataclass(frozen=True)
class Op:
    name: str
    qubits: tuple[int, ...] = ()
    params: tuple = ()

    def __post_init__(self):
        name = self.name.upper()
        object.__setattr__(self, "name", name)
        object.__setattr__(self, "qubits", tuple(int(q) for q in self.qubits))
        object.__setattr__(self, "params", tuple(self.params))
        if name not in GATES:
            raise ValueError(f"unknown gate {self.name!r}")
        want = 1 if name in SINGLE else 2 if name in TWO else 0
        if len(self.qubits) != want:
            raise ValueError(f"{name} takes {want} qubit(s), got {self.qubits}")
        if name in TWO and self.qubits[0] == self.qubits[1]:
            raise ValueError(f"{name} needs two different qubits")
        if name in ROTATIONS and len(self.params) != 1:
            raise ValueError(f"{name} takes one angle")
        if name == "TWOLEVEL" and len(self.params) != 3:
            raise ValueError("TWOLEVEL takes (i, j, theta)")
        if name == "DIAGPHASE" and len(self.params) != 2:
            raise ValueError("DIAGPHASE takes (cost_vector, gamma)")


@dataclass
class Circuit:
    n_qubits: int
    ops: list[Op] = field(default_factory=list)

    def add(self, name: str, *qubits: int, params=()) -> "Circuit":
        op = Op(name, qubits, params)
        for q in op.qubits:
            if not 0 <= q < self.n_qubits:
                raise ValueError(f"qubit {q} out of range for {self.n_qubits} qubits")
        self.ops.append(op)
        return self

    def __len__(self) -> int:
        return len(self.ops)
