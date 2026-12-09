"""Load and validate the shipped Hamiltonian fixtures (SPEC.md section 5.4)."""

from __future__ import annotations

import json
import math
from functools import lru_cache
from importlib import resources

from ..pauli import PauliSum

SCHEMA = "arangxu.hamiltonian-set/1"
BOND_TOL = 1e-9
FIXTURES = {"h2": "h2_sto3g_jw.json"}


class FixtureError(ValueError):
    """The fixture file is missing, malformed or does not have the requested entry."""


@lru_cache(maxsize=None)
def load(molecule: str = "h2") -> dict:
    name = FIXTURES.get(molecule.lower())
    if name is None:
        raise FixtureError(f"no fixture for {molecule!r}; available: {sorted(FIXTURES)}")
    text = resources.files("arangxu.chem").joinpath("data", name).read_text(encoding="utf-8")
    doc = json.loads(text)
    validate(doc)
    return doc


def validate(doc: dict) -> None:
    if doc.get("schema") != SCHEMA:
        raise FixtureError(f"unexpected schema {doc.get('schema')!r}")
    n = doc["n_qubits"]
    for key in ("hf_bitstring", "doubly_excited_bitstring"):
        if len(doc[key]) != n:
            raise FixtureError(f"{key} does not have {n} bits")
    if not doc.get("entries"):
        raise FixtureError("fixture has no entries")
    for e in doc["entries"]:
        for t in e["terms"]:
            c = t["coefficient"]
            if not isinstance(c, (int, float)) or not math.isfinite(c):
                raise FixtureError(f"bad coefficient {c!r} at R={e['bond_length_angstrom']}")
            if len(t["pauli"]) != n or set(t["pauli"]) - set("IXYZ"):
                raise FixtureError(f"bad Pauli label {t['pauli']!r}")


def bond_lengths(molecule: str = "h2") -> list[float]:
    return [e["bond_length_angstrom"] for e in load(molecule)["entries"]]


def entry(molecule: str, bond: float) -> dict:
    """Fixture entry for ``bond`` (angstrom). Never interpolates."""
    for e in load(molecule)["entries"]:
        if abs(e["bond_length_angstrom"] - bond) <= BOND_TOL:
            return e
    near = sorted(bond_lengths(molecule), key=lambda r: abs(r - bond))[:3]
    raise FixtureError(
        f"no {molecule.upper()} Hamiltonian at {bond} angstrom (Hamiltonians are never "
        f"interpolated); nearest available: {', '.join(f'{r:g}' for r in sorted(near))}")


def hamiltonian(e: dict, n_qubits: int) -> PauliSum:
    return PauliSum([(t["pauli"], t["coefficient"]) for t in e["terms"]], n_qubits)


def sector(doc: dict) -> dict:
    """Electron sector of a closed-shell fixture in interleaved order."""
    if doc["spin_orbital_order"] != "interleaved-alpha-beta":
        raise FixtureError(f"unsupported spin-orbital order {doc['spin_orbital_order']!r}")
    ne = doc["n_electrons"]
    return {"alpha": ne // 2, "beta": ne - ne // 2, "order": "interleaved"}
