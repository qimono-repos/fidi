import math
import unittest

import _path  # noqa: F401
import numpy as np

from arangxu.circuit import Circuit
from arangxu.statevector import sample, simulate


class StatevectorTests(unittest.TestCase):
    def test_ry_pi_flips(self):
        psi = simulate(Circuit(1).add("RY", 0, params=(math.pi,)))
        np.testing.assert_allclose(np.abs(psi), [0, 1], atol=1e-12)

    def test_cx_control_q0_target_q1(self):
        # |01> (index 1, q0 = 1) goes to |11> (index 3)
        psi = simulate(Circuit(2).add("CX", 0, 1), initial="01")
        self.assertAlmostEqual(abs(psi[3]), 1.0)

    def test_twolevel_preserves_norm(self):
        rng = np.random.default_rng(7)
        psi0 = rng.normal(size=16) + 1j * rng.normal(size=16)
        psi0 /= np.linalg.norm(psi0)
        psi = simulate(Circuit(4).add("TWOLEVEL", params=(3, 12, 0.7)), initial=psi0)
        self.assertAlmostEqual(np.linalg.norm(psi), 1.0, places=12)
        np.testing.assert_allclose(np.delete(psi, [3, 12]), np.delete(psi0, [3, 12]))

    def test_h_and_s_give_plus_i(self):
        psi = simulate(Circuit(1).add("H", 0).add("S", 0))
        np.testing.assert_allclose(psi, [1 / math.sqrt(2), 1j / math.sqrt(2)], atol=1e-12)

    def test_diagphase(self):
        cost = np.array([0.0, 1.0])
        psi = simulate(Circuit(1).add("H", 0).add("DIAGPHASE", params=(cost, 0.5)))
        self.assertAlmostEqual(psi[1] / psi[0], np.exp(-0.5j))

    def test_sampling_is_seeded(self):
        psi = simulate(Circuit(2).add("H", 0).add("H", 1))
        a = sample(psi, 100, np.random.default_rng(7))
        b = sample(psi, 100, np.random.default_rng(7))
        np.testing.assert_array_equal(a, b)

    def test_qubit_cap(self):
        with self.assertRaises(ValueError):
            simulate(Circuit(25))


if __name__ == "__main__":
    unittest.main()
