# qiskit on cloud-container-linux-x86_64, installed with uv

Written by `lab/break/break.clj`, not by hand. 2026-12-28.

- Platform: `Linux-6.18.44-fc-v5796-x86_64-with-glibc2.39`, `x86_64`
- Python: 3.12.3

**X** means that the line fails. `none` means that this version did not install or start here.

| Code | 0.46.3 | 1.0.2 | 1.1.2 | 1.2.4 | 1.3.3 | 1.4.6 | 2.0.3 | 2.1.2 | 2.2.3 | 2.3.1 | 2.4.2 | 2.5.2 | 2.6.0 | 2.6.3 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `from qiskit import execute` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit import Aer` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit import BasicAer` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit import IBMQ` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `circuit.cnot(0, 1)` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `circuit.qasm()` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `circuit.bind_parameters(...)` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit.tools.visualization import ...` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit.opflow import ...` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit.utils import QuantumInstance` | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit import assemble` | ok | ok | ok | ok | ok | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit import pulse` | ok | ok | ok | ok | ok | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit.primitives import Sampler` | ok | ok | ok | ok | ok | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `gate.c_if(...)` | ok | ok | ok | ok | ok | ok | **X** | **X** | **X** | **X** | **X** | **X** | **X** | **X** |
| `from qiskit.primitives import StatevectorSampler` | **X** | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok |
| `from qiskit import generate_preset_pass_manager` | **X** | **X** | **X** | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok |
| `from qiskit.circuit.library import real_amplitudes` | **X** | **X** | **X** | **X** | ok | ok | ok | ok | ok | ok | ok | ok | ok | ok |
| `from qiskit.circuit import BoxOp` | **X** | **X** | **X** | **X** | **X** | **X** | ok | ok | ok | ok | ok | ok | ok | ok |
| `from qiskit.circuit.annotation import ...` | **X** | **X** | **X** | **X** | **X** | **X** | **X** | ok | ok | ok | ok | ok | ok | ok |

## The exact errors

- `from qiskit import execute`, in 2.6.3: `ImportError: cannot import name 'execute' from 'qiskit'`
- `from qiskit import Aer`, in 2.6.3: `ImportError: cannot import name 'Aer' from 'qiskit'`
- `from qiskit import BasicAer`, in 2.6.3: `ImportError: cannot import name 'BasicAer' from 'qiskit'`
- `from qiskit import IBMQ`, in 2.6.3: `ImportError: cannot import name 'IBMQ' from 'qiskit'`
- `circuit.cnot(0, 1)`, in 2.6.3: `AttributeError: 'QuantumCircuit' object has no attribute 'cnot'`
- `circuit.qasm()`, in 2.6.3: `AttributeError: 'QuantumCircuit' object has no attribute 'qasm'`
- `circuit.bind_parameters(...)`, in 2.6.3: `AttributeError: 'QuantumCircuit' object has no attribute 'bind_parameters'`
- `from qiskit.tools.visualization import ...`, in 2.6.3: `ModuleNotFoundError: No module named 'qiskit.tools'`
- `from qiskit.opflow import ...`, in 2.6.3: `ModuleNotFoundError: No module named 'qiskit.opflow'`
- `from qiskit.utils import QuantumInstance`, in 2.6.3: `ImportError: cannot import name 'QuantumInstance' from 'qiskit.utils'`
- `from qiskit import assemble`, in 2.6.3: `ImportError: cannot import name 'assemble' from 'qiskit'`
- `from qiskit import pulse`, in 2.6.3: `ImportError: cannot import name 'pulse' from 'qiskit'`
- `from qiskit.primitives import Sampler`, in 2.6.3: `ImportError: cannot import name 'Sampler' from 'qiskit.primitives'`
- `gate.c_if(...)`, in 2.6.3: `AttributeError: 'InstructionSet' object has no attribute 'c_if'`
- `from qiskit.primitives import StatevectorSampler`, in 0.46.3: `ImportError: cannot import name 'StatevectorSampler' from 'qiskit.primitives'`
- `from qiskit import generate_preset_pass_manager`, in 1.1.2: `ImportError: cannot import name 'generate_preset_pass_manager' from 'qiskit'`
- `from qiskit.circuit.library import real_amplitudes`, in 1.2.4: `ImportError: cannot import name 'real_amplitudes' from 'qiskit.circuit.library'`
- `from qiskit.circuit import BoxOp`, in 1.4.6: `ImportError: cannot import name 'BoxOp' from 'qiskit.circuit'`
- `from qiskit.circuit.annotation import ...`, in 2.0.3: `ModuleNotFoundError: No module named 'qiskit.circuit.annotation'`
