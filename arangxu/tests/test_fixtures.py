import math
import unittest

import _path  # noqa: F401

from arangxu.chem import fixtures as fx
from arangxu.exact import ground_state
from arangxu.statevector import initial_state


class FixtureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = fx.load("h2")

    def test_grid(self):
        rs = fx.bond_lengths("h2")
        self.assertIn(0.735, rs)
        self.assertAlmostEqual(min(rs), 0.30)
        self.assertAlmostEqual(max(rs), 2.50)
        self.assertEqual(len(rs), 46)

    def test_every_entry_matches_pyscf(self):
        sector = fx.sector(self.doc)
        hf = initial_state(4, self.doc["hf_bitstring"])
        for e in self.doc["entries"]:
            with self.subTest(R=e["bond_length_angstrom"]):
                for t in e["terms"]:
                    self.assertTrue(math.isfinite(t["coefficient"]))
                h = fx.hamiltonian(e, 4)
                self.assertAlmostEqual(ground_state(h, sector)[0], e["fci_energy_hartree"], delta=1e-8)
                self.assertAlmostEqual(h.expectation(hf), e["hf_energy_hartree"], delta=1e-8)

    def test_no_interpolation(self):
        with self.assertRaises(fx.FixtureError):
            fx.entry("h2", 0.7351)


if __name__ == "__main__":
    unittest.main()
