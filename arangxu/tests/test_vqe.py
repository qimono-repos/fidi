import unittest

import _path  # noqa: F401

from arangxu.ansatz import givens1, ry_cx
from arangxu.chem import fixtures as fx
from arangxu.vqe import qwc_groups, run_vqe


class VQETests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = fx.load("h2")
        cls.sector = fx.sector(cls.doc)

    def test_givens1_reaches_exact_everywhere(self):
        ansatz = givens1(self.doc["hf_bitstring"], self.doc["doubly_excited_bitstring"])
        for e in self.doc["entries"]:
            with self.subTest(R=e["bond_length_angstrom"]):
                r = run_vqe(fx.hamiltonian(e, 4), ansatz, sector=self.sector)
                self.assertEqual(r["status"], "ok")
                self.assertLess(abs(r["estimated_energy_hartree"] - r["exact_energy_hartree"]), 1e-6)
                self.assertGreaterEqual(r["estimated_energy_hartree"], r["exact_energy_hartree"] - 1e-9)

    def test_shots_within_standard_error(self):
        e = fx.entry("h2", 0.735)
        r = run_vqe(fx.hamiltonian(e, 4), givens1(), sector=self.sector, shots=20000, seed=7)
        se = r["standard_error_hartree"]
        self.assertEqual(r["backend"], "statevector-shots")
        self.assertGreater(se, 0)
        self.assertLess(abs(r["estimated_energy_hartree"] - r["exact_energy_hartree"]), 5 * se)

    def test_shots_are_reproducible(self):
        h = fx.hamiltonian(fx.entry("h2", 0.735), 4)
        a = run_vqe(h, givens1(), sector=self.sector, shots=2000, seed=11)
        b = run_vqe(h, givens1(), sector=self.sector, shots=2000, seed=11)
        self.assertEqual(a["estimated_energy_hartree"], b["estimated_energy_hartree"])

    def test_ry_cx_runs_with_penalty_warning(self):
        h = fx.hamiltonian(fx.entry("h2", 0.735), 4)
        r = run_vqe(h, ry_cx(4, 2), n_electrons=2, sector=self.sector)
        self.assertIn(r["status"], ("ok", "error"))
        self.assertIsNotNone(r["penalty_hartree"])
        self.assertTrue(any("particle number" in w for w in r["warnings"]))

    def test_qwc_groups_cover_all_terms_and_commute(self):
        h = fx.hamiltonian(fx.entry("h2", 0.735), 4)
        groups = qwc_groups(h)
        flat = sorted(lab for g in groups for lab, _ in g)
        self.assertEqual(flat, sorted(lab for lab, _ in h.terms if lab != "IIII"))
        for g in groups:
            for i, (a, _) in enumerate(g):
                for b, _ in g[i + 1:]:
                    self.assertTrue(all(x == "I" or y == "I" or x == y for x, y in zip(a, b)))


if __name__ == "__main__":
    unittest.main()
