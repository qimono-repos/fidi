# Qimono Quantum-Ready Badge

Other developers can “win” the Qimono quantum-ready badge with minimal effort by composing with FIDI utilities.

## How to qualify (draft)

1. Depend on the FIDI suite or use the `with-pqc-verified-source` utility.
2. Provide a detached signature that `sequoia-sq verify` accepts.
3. The build must hard-fail if verification fails.
4. Declare the dependency so the guarantee is visible in the package graph.

## Why a badge?

FIDI is designed as a protocol, not only an application. Projects that include the verification utility inherit the quantum-ready property and can display the badge.

## Future

- Automated check via the MCP interface.
- Clear public criteria and a small badge image.
