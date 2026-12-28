# ImportError: cannot import name 'execute' from 'qiskit' (and other old Qiskit code)

The code was written for an older Qiskit than the one installed. AI assistants
write such code often, because much of what they read is old.

- **Seen on:** Linux container, x86_64, Python 3.12, 14 versions from 0.46.3 to
  2.6.3, 2026-12-28. [The full table](../../lab/break/results/qiskit--cloud-container-linux-x86_64--uv.md).
- **Status:** the errors are reproduced. **The replacements below were run once
  on 2.6.3, except the two marked "not run".**

## Date the code by its names

Take the oldest and the newest version each name allows. Where they meet is the
version the code was written for.

| If the code has | it needs Qiskit |
|---|---|
| `execute`, `Aer`, `BasicAer` or `IBMQ` from `qiskit`, `.cnot()`, `.qasm()`, `.bind_parameters()`, `qiskit.tools`, `qiskit.opflow`, `QuantumInstance` | below 1.0 |
| `assemble` or `pulse` from `qiskit`, `.c_if()`, `Sampler` from `qiskit.primitives` | below 2.0 |
| `StatevectorSampler` | 1.0 or later |
| `generate_preset_pass_manager` from `qiskit` | 1.2 or later |
| `real_amplitudes` | 1.3 or later |
| `BoxOp` | 2.0 or later |
| `qiskit.circuit.annotation` | 2.1 or later |

**If one file has names from both sides, no version runs it.** That is a sign
that an assistant mixed two eras. Do not hunt for a version: fix the old names.

## Fix

| Old | Now |
|---|---|
| `qc.cnot(0, 1)` | `qc.cx(0, 1)` |
| `qc.qasm()` | `from qiskit import qasm2`, then `qasm2.dumps(qc)` |
| `qc.bind_parameters(d)` | `qc.assign_parameters(d)` |
| `from qiskit.tools.visualization import plot_histogram` | `from qiskit.visualization import plot_histogram` |
| `from qiskit import Aer` | `pip install qiskit-aer`, then `from qiskit_aer import AerSimulator` |
| `execute(qc, backend, shots=n)` | `backend.run(transpile(qc, backend), shots=n)` |
| `qc.x(0).c_if(c, 1)` | `with qc.if_test((c, 1)): qc.x(0)` |
| `Sampler()` | `StatevectorSampler()`; its results have another shape |
| `from qiskit import IBMQ` | the separate package `qiskit-ibm-runtime` (not run: needs an account) |
| `qiskit.pulse` | no replacement in Qiskit 2 (not run) |

To run old code unchanged, use a separate environment with the old version:
`uv run --with "qiskit==0.46.3" python old.py`.

## Check

`bb lab/break/break.clj lab/break/probes/qiskit.edn --machine NAME` runs every
line of the first table again on your machine.

SIGNED Claude Opus 5.6, 2026-12-28
