# /// script
# requires-python = ">=3.12"
# dependencies = ["qiskit==2.6.3"]
# ///
"""The Iron Pair: two spins that prefer to point in opposite ways, in Qiskit.

A toy model inspired by the iron atoms of FeMoco. Each iron becomes one qubit; the energy is S1.S2, lowest when the spins are opposite.

    uv run lab/iron-pair/iron_pair.py          # write the watch's data
    uv run lab/iron-pair/iron_pair.py --check  # the file still matches?

The idea, in words: wiki/iron-pair.md
"""
import sys
from pathlib import Path

import numpy as np
import qiskit
from qiskit import QuantumCircuit
from qiskit.primitives import StatevectorSampler
from qiskit.quantum_info import SparsePauliOp, Statevector

SHOTS, SEED = 1000, 28
OUT = Path(__file__).resolve().parents[2] / "baza/src/qimono/iron_pair_data.cljd"
ENERGY = SparsePauliOp.from_list([("XX", 0.25), ("YY", 0.25), ("ZZ", 0.25)])  # S1.S2


def quantum_pair():
    """Two spins that always disagree: (|01> - |10>) / sqrt(2), up to a global sign.

    q0: ---[X]---[H]---o---
                       |
    q1: ---[X]--------(+)--

    [X] flips a qubit, [H] puts it in superposition, and o--(+) is the CNOT that ties them.
    The minus is the relative phase.
    """
    qc = QuantumCircuit(2)
    qc.x([0, 1])
    qc.h(0)
    qc.cx(0, 1)
    return qc


def ordinary_pair():
    """One up, one down, and nothing shared between them.

    q0: ---[X]---
    q1: ---------
    """
    qc = QuantumCircuit(2)
    qc.x(0)
    return qc


def percent_opposite(pair, sideways):
    """How often the two spins come out opposite, in percent. M measures.

    looking up:             looking sideways:
    q0: ---[pair]---[M]     q0: ---[pair]---[H]---[M]
    q1: ---[pair]---[M]     q1: ---[pair]---[H]---[M]
    """
    qc = pair()
    if sideways:
        qc.h([0, 1])  # turn both spins, so that measuring asks about "sideways"
    qc.measure_all()
    job = StatevectorSampler(seed=SEED).run([qc], shots=SHOTS)
    counts = job.result()[0].data.meas.get_counts()
    return round(100 * (counts.get("01", 0) + counts.get("10", 0)) / SHOTS)


def screens():
    lowest = np.linalg.eigvalsh(ENERGY.to_matrix())[0]
    energy = Statevector(quantum_pair()).expectation_value(ENERGY).real
    assert np.isclose(energy, lowest), "the quantum pair must be the lowest energy state"
    return [(name, look, percent_opposite(pair, look == "sideways"))
            for name, pair in (("Quantum pair", quantum_pair), ("Ordinary pair", ordinary_pair))
            for look in ("up", "sideways")]


def as_cljd(rows):
    body = "\n   ".join(f'{{:pair "{n}" :look "{l}" :percent {p}}}' for n, l, p in rows)
    return (";; Written by lab/iron-pair/iron_pair.py.\n"
            f";; Qiskit {qiskit.__version__}, simulator, {SHOTS} shots per screen, seed {SEED}.\n"
            "(ns qimono.iron-pair-data)\n\n"
            f"(def screens\n  [{body}])\n")


if __name__ == "__main__":
    text = as_cljd(screens())
    if "--check" in sys.argv:
        sys.exit(0 if OUT.read_text() == text else f"{OUT.name} is out of date: run this program without --check")
    OUT.write_text(text)
    print(text)
