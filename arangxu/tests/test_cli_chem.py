import json
import os
import pathlib
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


def run(*args):
    env = dict(os.environ, PYTHONPATH=str(ROOT / "src"))
    return subprocess.run([sys.executable, "-m", "arangxu", *args], capture_output=True,
                          text=True, env=env, cwd=ROOT)


class CLITests(unittest.TestCase):
    def test_h2_json(self):
        p = run("chem", "h2", "--bond", "0.735", "--solver", "all", "--json")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertNotIn("NaN", p.stdout)
        doc = json.loads(p.stdout)
        for key in ("schema", "status", "molecule", "bond_length_angstrom", "exact_energy_hartree",
                    "fci_reference_hartree", "results", "vqe", "warnings", "fixture_provenance"):
            self.assertIn(key, doc)
        self.assertEqual([r["solver"] for r in doc["results"]], ["hartree-fock", "exact", "vqe"])
        for key in ("estimated_energy_hartree", "exact_energy_hartree", "error_millihartree",
                    "parameters", "evaluations", "trace", "status", "ansatz", "backend",
                    "shots", "seed", "warnings"):
            self.assertIn(key, doc["vqe"])

    def test_off_grid_bond_is_invalid_input(self):
        p = run("chem", "h2", "--bond", "0.7351")
        self.assertEqual(p.returncode, 3)
        self.assertIn("0.735", p.stderr)

    def test_unknown_flag_is_usage_error(self):
        self.assertEqual(run("chem", "h2", "--nope").returncode, 2)

    def test_scan_json(self):
        p = run("chem", "scan", "h2", "--json")
        self.assertEqual(p.returncode, 0, p.stderr)
        doc = json.loads(p.stdout)
        self.assertEqual(len(doc["rows"]), 46)

    def test_version(self):
        p = run("--version")
        self.assertEqual(p.returncode, 0)
        self.assertIn("arangxu", p.stdout)


if __name__ == "__main__":
    unittest.main()
