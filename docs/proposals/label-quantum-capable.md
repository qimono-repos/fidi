# Proposal: the "quantum-capable" label

Status: proposed (2026-12-09).

"Quantum-ready" is ambiguous. FIDI uses it for **quantum-safe** (post-quantum
signatures). ARANGXU is **quantum-capable**: it runs quantum algorithms (VQE,
QAOA). Mixing the two would confuse readers, recruiters and users.

## Proposal

A separate label, not a badge level, with honest sub-labels:

| Label | Meaning | ARANGXU today |
|---|---|---|
| quantum-capable: simulator | runs quantum algorithms on a classical simulator, results labelled as simulated | yes (NumPy statevector, exact and finite-shot) |
| quantum-capable: hardware | can submit circuits to real quantum hardware through a named backend | not yet (planned optional backends: Qiskit/IBM, Braket) |
| quantum advantage | measured advantage over the best classical method | never claimed |

Rules: every output says which backend produced it; no claim of quantum
advantage.

## Open question

Where to show it: README badges only, or also in `fidi check` output?
