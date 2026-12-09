#!/usr/bin/env python3
"""Generate the H2 STO-3G Jordan-Wigner fixtures shipped with ARANGXU.

Development only. Run it in a throwaway environment:

    python3 -m venv /tmp/fxenv
    /tmp/fxenv/bin/pip install pyscf openfermion openfermionpyscf
    /tmp/fxenv/bin/python tools/make_h2_fixtures.py

Output: src/arangxu/chem/data/h2_sto3g_jw.json (schema arangxu.hamiltonian-set/1).

Conventions (SPEC.md section 3): qubit 0 is the least significant bit and a
Pauli label is written P[n-1]...P[0], so OpenFermion's qubit q lands at string
position n-1-q. Spin orbitals are interleaved: even qubits alpha, odd qubits
beta, which is OpenFermion's native order. Energies are never typed by hand:
every number in the output comes from PySCF.
"""

from __future__ import annotations

import datetime as _dt
import json
import pathlib
import platform
import sys
import tempfile

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "src" / "arangxu" / "chem" / "data" / "h2_sto3g_jw.json"
N_QUBITS = 4


def bond_grid() -> list[float]:
    grid = [round(0.30 + 0.05 * k, 2) for k in range(int(round((2.50 - 0.30) / 0.05)) + 1)]
    grid.append(0.735)
    return sorted(set(grid))


def qubit_operator_to_terms(qop) -> list[dict]:
    terms = []
    for ops, coeff in sorted(qop.terms.items()):
        c = complex(coeff)
        if abs(c.imag) > 1e-12:
            raise ValueError(f"non-real coefficient {c} for {ops}")
        label = ["I"] * N_QUBITS
        for q, letter in ops:
            label[N_QUBITS - 1 - q] = letter
        terms.append({"pauli": "".join(label), "coefficient": float(c.real)})
    return terms


def via_openfermionpyscf(r: float, workdir: str) -> dict:
    from openfermion import MolecularData, get_fermion_operator, jordan_wigner
    from openfermionpyscf import run_pyscf

    geometry = [("H", (0.0, 0.0, 0.0)), ("H", (0.0, 0.0, r))]
    mol = MolecularData(geometry, "sto-3g", multiplicity=1, charge=0,
                        filename=f"{workdir}/h2_{r:.3f}")
    mol = run_pyscf(mol, run_scf=True, run_fci=True)
    qop = jordan_wigner(get_fermion_operator(mol.get_molecular_hamiltonian()))
    return {
        "nuclear_repulsion_hartree": float(mol.nuclear_repulsion),
        "terms": qubit_operator_to_terms(qop),
        "hf_energy_hartree": float(mol.hf_energy),
        "fci_energy_hartree": float(mol.fci_energy),
    }


def via_pyscf_direct(r: float) -> dict:
    """Fallback: MO integrals from PySCF, mapped with OpenFermion."""
    from openfermion import InteractionOperator, get_fermion_operator, jordan_wigner
    from openfermion.chem.molecular_data import spinorb_from_spatial
    from pyscf import ao2mo, fci, gto, scf

    mol = gto.M(atom=f"H 0 0 0; H 0 0 {r}", basis="sto-3g", charge=0, spin=0, unit="Angstrom")
    mf = scf.RHF(mol).run(verbose=0)
    c = mf.mo_coeff
    h1 = c.T @ mf.get_hcore() @ c
    n = h1.shape[0]
    eri = ao2mo.restore(1, ao2mo.kernel(mol, c), n)  # chemist notation (pq|rs)
    # OpenFermion stores two-body integrals as (pq|rs) -> [p, r, s, q], the same
    # transpose openfermionpyscf applies, then expands to interleaved spin orbitals.
    two_spatial = np.asarray(eri.transpose(0, 2, 3, 1), order="C")
    one, two = spinorb_from_spatial(h1, two_spatial)
    iop = InteractionOperator(float(mol.energy_nuc()), one, 0.5 * two)
    qop = jordan_wigner(get_fermion_operator(iop))
    e_fci = fci.FCI(mf).kernel()[0]
    return {
        "nuclear_repulsion_hartree": float(mol.energy_nuc()),
        "terms": qubit_operator_to_terms(qop),
        "hf_energy_hartree": float(mf.e_tot),
        "fci_energy_hartree": float(e_fci),
    }


def main() -> int:
    import openfermion
    import pyscf

    path = "openfermionpyscf"
    entries = []
    with tempfile.TemporaryDirectory() as workdir:
        for r in bond_grid():
            try:
                data = via_openfermionpyscf(r, workdir) if path == "openfermionpyscf" else via_pyscf_direct(r)
            except ImportError:
                path = "pyscf-direct"
                data = via_pyscf_direct(r)
            entries.append({
                "bond_length_angstrom": r,
                "geometry_angstrom": [["H", [0.0, 0.0, 0.0]], ["H", [0.0, 0.0, r]]],
                **data,
            })

    paramaribo = _dt.timezone(_dt.timedelta(hours=-3))
    doc = {
        "schema": "arangxu.hamiltonian-set/1",
        "molecule": "H2",
        "basis": "sto-3g",
        "mapping": "jordan-wigner",
        "spin_orbital_order": "interleaved-alpha-beta",
        "n_qubits": N_QUBITS,
        "n_electrons": 2,
        "hf_bitstring": "0011",
        "doubly_excited_bitstring": "1100",
        "entries": entries,
        "provenance": {
            "generator": "tools/make_h2_fixtures.py",
            "path": path,
            "versions": {
                "python": platform.python_version(),
                "pyscf": pyscf.__version__,
                "openfermion": openfermion.__version__,
                "numpy": np.__version__,
            },
            "created": _dt.datetime.now(paramaribo).replace(microsecond=0).isoformat(),
        },
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(doc, indent=1) + "\n", encoding="utf-8")
    print(f"wrote {OUT} ({len(entries)} entries, path {path})", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
