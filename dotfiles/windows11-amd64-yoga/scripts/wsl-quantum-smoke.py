#!/usr/bin/env python3
"""Smoke the WSL quantum venv: Qiskit, Aer, PennyLane, and qdk."""
from qiskit import QuantumCircuit
from qiskit_aer import AerSimulator
import pennylane as qml
from qdk import qsharp

qc = QuantumCircuit(2)
qc.h(0)
qc.cx(0, 1)
qc.measure_all()
counts = AerSimulator().run(qc, shots=64).result().get_counts()
print("aer", counts)

dev = qml.device("default.qubit", wires=2)

@qml.qnode(dev)
def circuit():
    qml.Hadamard(0)
    qml.CNOT([0, 1])
    return qml.probs(wires=[0, 1])

print("pennylane", circuit())

qsharp.eval(
    """
operation Bell() : (Result, Result) {
    use (a, b) = (Qubit(), Qubit());
    H(a);
    CNOT(a, b);
    let r = (M(a), M(b));
    Reset(a);
    Reset(b);
    r
}
"""
)
print("qdk", qsharp.run("Bell()", shots=8))
