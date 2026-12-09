"""Command line interface (SPEC.md section 6.1). M1 ships the ``chem`` commands.

Exit codes: 0 success, 2 usage error, 3 invalid input, 4 solver failure,
5 verification failure.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
import time

from . import __version__
from . import exact as _exact
from .ansatz import givens1, ry_cx
from .chem import fixtures as fx
from .vqe import run_vqe

EXIT_OK, EXIT_USAGE, EXIT_INPUT, EXIT_SOLVER, EXIT_VERIFY = 0, 2, 3, 4, 5


class _Parser(argparse.ArgumentParser):
    def error(self, message):  # argparse already uses 2; keep it explicit
        self.print_usage(sys.stderr)
        self.exit(EXIT_USAGE, f"{self.prog}: error: {message}\n")


def _finite(obj, warnings: list[str], path: str = "$"):
    """Replace NaN and Infinity with None and record a warning (SPEC.md section 3)."""
    if isinstance(obj, float) and not math.isfinite(obj):
        warnings.append(f"non-finite value at {path} replaced by null")
        return None
    if isinstance(obj, dict):
        return {k: _finite(v, warnings, f"{path}.{k}") for k, v in obj.items()}
    if isinstance(obj, (list, tuple)):
        return [_finite(v, warnings, f"{path}[{i}]") for i, v in enumerate(obj)]
    return obj


def _emit_json(doc: dict) -> None:
    extra: list[str] = []
    clean = _finite(doc, extra)
    if extra:
        clean.setdefault("warnings", []).extend(extra)
    sys.stdout.write(json.dumps(clean, indent=2, allow_nan=False) + "\n")


def _vqe_ansatz(args, doc):
    if args.ansatz == "givens1":
        return givens1(doc["hf_bitstring"], doc["doubly_excited_bitstring"])
    return ry_cx(doc["n_qubits"], args.layers, seed=args.seed)


def _solve_point(args, doc, e) -> dict:
    n = doc["n_qubits"]
    h = fx.hamiltonian(e, n)
    sector = fx.sector(doc)
    rows = [{
        "solver": "hartree-fock",
        "method": "PySCF RHF reference stored in the fixture",
        "energy_hartree": e["hf_energy_hartree"],
        "error_millihartree": None,
        "evaluations": None,
        "wall_time_s": None,
    }]
    e_exact = None
    if args.solver in ("exact", "all") or args.solver == "vqe":
        t0 = time.perf_counter()
        e_exact, _ = _exact.ground_state(h, sector)
        dt = time.perf_counter() - t0
        if args.solver in ("exact", "all"):
            rows.append({
                "solver": "exact",
                "method": f"sector-restricted diagonalization ({sector['alpha']} alpha, "
                          f"{sector['beta']} beta electrons)",
                "energy_hartree": e_exact,
                "error_millihartree": 0.0,
                "evaluations": None,
                "wall_time_s": dt,
            })
        rows[0]["error_millihartree"] = (e["hf_energy_hartree"] - e_exact) * 1000.0
    vqe = None
    if args.solver in ("vqe", "all"):
        t0 = time.perf_counter()
        vqe = run_vqe(h, _vqe_ansatz(args, doc), n_electrons=doc["n_electrons"], sector=sector,
                      shots=args.shots, seed=args.seed)
        dt = time.perf_counter() - t0
        rows.append({
            "solver": "vqe",
            "method": f"{vqe['ansatz']} ansatz, {vqe['backend']}",
            "energy_hartree": vqe["estimated_energy_hartree"],
            "error_millihartree": vqe["error_millihartree"],
            "evaluations": vqe["evaluations"],
            "wall_time_s": dt,
        })
    return {"rows": rows, "exact_energy_hartree": e_exact, "vqe": vqe}


def _header(doc) -> dict:
    return {
        "molecule": doc["molecule"],
        "basis": doc["basis"],
        "mapping": doc["mapping"],
        "spin_orbital_order": doc["spin_orbital_order"],
        "n_qubits": doc["n_qubits"],
        "n_electrons": doc["n_electrons"],
        "fixture_provenance": doc["provenance"],
    }


def _fmt(x, spec):
    return "-" if x is None else format(x, spec)


def cmd_chem_h2(args) -> int:
    doc = fx.load("h2")
    try:
        e = fx.entry("h2", args.bond)
    except fx.FixtureError as err:
        print(f"arangxu: {err}", file=sys.stderr)
        return EXIT_INPUT
    if args.shots is not None and args.shots < 1:
        print("arangxu: --shots must be at least 1", file=sys.stderr)
        return EXIT_INPUT
    out = _solve_point(args, doc, e)
    vqe = out["vqe"]
    status = "ok" if vqe is None else vqe["status"]
    if args.json:
        _emit_json({
            "schema": "arangxu.chem-result/1",
            "status": status,
            **_header(doc),
            "bond_length_angstrom": e["bond_length_angstrom"],
            "fci_reference_hartree": e["fci_energy_hartree"],
            "exact_energy_hartree": out["exact_energy_hartree"],
            "results": out["rows"],
            "vqe": vqe,
            "warnings": list(vqe["warnings"]) if vqe else [],
        })
    else:
        print(f"H2 STO-3G, R = {e['bond_length_angstrom']:g} angstrom, "
              f"{doc['n_qubits']} qubits (Jordan-Wigner, interleaved spin orbitals)")
        print(f"{'solver':<14}{'energy (Ha)':>16}{'error (mHa)':>14}{'evals':>8}{'time (s)':>10}  method")
        for r in out["rows"]:
            print(f"{r['solver']:<14}{_fmt(r['energy_hartree'], '.10f'):>16}"
                  f"{_fmt(r['error_millihartree'], '.6f'):>14}{_fmt(r['evaluations'], 'd'):>8}"
                  f"{_fmt(r['wall_time_s'], '.3f'):>10}  {r['method']}")
        if vqe and vqe.get("standard_error_hartree") is not None:
            print(f"standard error of the shot estimate: {vqe['standard_error_hartree'] * 1000:.4f} mHa")
        for w in (vqe["warnings"] if vqe else []):
            print(f"warning: {w}", file=sys.stderr)
    if status != "ok":
        if vqe and vqe.get("message"):
            print(f"arangxu: {vqe['message']}", file=sys.stderr)
        return EXIT_SOLVER
    return EXIT_OK


def cmd_chem_scan(args) -> int:
    doc = fx.load(args.molecule)
    args.shots, args.ansatz, args.layers, args.seed = None, "givens1", 0, 7
    rows, failed = [], False
    for e in doc["entries"]:
        out = _solve_point(args, doc, e)
        vqe = out["vqe"]
        if vqe and vqe["status"] != "ok":
            failed = True
        rows.append({
            "bond_length_angstrom": e["bond_length_angstrom"],
            "hf_energy_hartree": e["hf_energy_hartree"],
            "exact_energy_hartree": out["exact_energy_hartree"],
            "vqe_energy_hartree": vqe["estimated_energy_hartree"] if vqe else None,
            "vqe_error_millihartree": vqe["error_millihartree"] if vqe else None,
            "vqe_evaluations": vqe["evaluations"] if vqe else None,
            "hf_error_millihartree": (e["hf_energy_hartree"] - out["exact_energy_hartree"]) * 1000.0,
        })
    if args.json:
        _emit_json({
            "schema": "arangxu.chem-scan/1",
            "status": "error" if failed else "ok",
            **_header(doc),
            "vqe_ansatz": "givens1" if args.solver != "exact" else None,
            "vqe_backend": "statevector" if args.solver != "exact" else None,
            "rows": rows,
        })
    else:
        print("H2 STO-3G dissociation scan (VQE: givens1 ansatz, exact statevector)")
        print(f"{'R (A)':>7}{'HF (Ha)':>15}{'exact (Ha)':>15}{'VQE (Ha)':>15}"
              f"{'VQE err (mHa)':>15}{'HF err (mHa)':>14}")
        for r in rows:
            print(f"{r['bond_length_angstrom']:>7.3f}{r['hf_energy_hartree']:>15.8f}"
                  f"{r['exact_energy_hartree']:>15.8f}{_fmt(r['vqe_energy_hartree'], '.8f'):>15}"
                  f"{_fmt(r['vqe_error_millihartree'], '.2e'):>15}{r['hf_error_millihartree']:>14.3f}")
    return EXIT_SOLVER if failed else EXIT_OK


def build_parser() -> argparse.ArgumentParser:
    p = _Parser(prog="arangxu", description="ARANGXU by Qimono (TM): lowest-energy "
                "arrangements, classical and quantum solvers side by side.")
    p.add_argument("--version", action="version", version=f"arangxu {__version__}")
    sub = p.add_subparsers(dest="command", required=True, parser_class=_Parser)

    chem = sub.add_parser("chem", help="molecular ground states")
    csub = chem.add_subparsers(dest="chem_command", required=True, parser_class=_Parser)

    h2 = csub.add_parser("h2", help="H2 ground state at one bond length")
    h2.add_argument("--bond", type=float, default=0.735, help="bond length in angstrom (grid value)")
    h2.add_argument("--solver", choices=["exact", "vqe", "all"], default="all")
    h2.add_argument("--ansatz", choices=["givens1", "ry-cx"], default="givens1")
    h2.add_argument("--layers", type=int, default=2, help="layers for ry-cx")
    h2.add_argument("--shots", type=int, default=None, help="finite-shot estimation (default: exact statevector)")
    h2.add_argument("--seed", type=int, default=7)
    h2.add_argument("--json", action="store_true")
    h2.set_defaults(func=cmd_chem_h2)

    scan = csub.add_parser("scan", help="dissociation curve over the fixture grid")
    scan.add_argument("molecule", choices=["h2"])
    scan.add_argument("--solver", choices=["exact", "vqe", "all"], default="all")
    scan.add_argument("--json", action="store_true")
    scan.set_defaults(func=cmd_chem_scan)
    return p


def main(argv=None) -> int:
    args = build_parser().parse_args(argv)
    try:
        return args.func(args)
    except fx.FixtureError as err:
        print(f"arangxu: {err}", file=sys.stderr)
        return EXIT_INPUT
    except (ValueError, RuntimeError) as err:
        print(f"arangxu: solver failure: {err}", file=sys.stderr)
        return EXIT_SOLVER


if __name__ == "__main__":
    raise SystemExit(main())
