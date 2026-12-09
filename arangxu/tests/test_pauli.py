import itertools
import unittest

import _path  # noqa: F401
import numpy as np

from arangxu.pauli import PauliSum
from arangxu.statevector import initial_state


class PauliTests(unittest.TestCase):
    def test_apply_matches_dense_matrix(self):
        rng = np.random.default_rng(7)
        labels = ["".join(p) for p in itertools.product("IXYZ", repeat=3)]
        for _ in range(20):
            chosen = rng.choice(labels, size=6, replace=False)
            h = PauliSum([(lab, rng.normal()) for lab in chosen])
            psi = rng.normal(size=8) + 1j * rng.normal(size=8)
            psi /= np.linalg.norm(psi)
            np.testing.assert_allclose(h.apply(psi), h.to_matrix() @ psi, atol=1e-12)

    def test_y_phases(self):
        y = PauliSum([("Y", 1.0)])
        np.testing.assert_allclose(y.apply(initial_state(1, "0")), [0, 1j], atol=1e-15)
        np.testing.assert_allclose(y.apply(initial_state(1, "1")), [-1j, 0], atol=1e-15)

    def test_merge_and_drop(self):
        h = PauliSum([("XZ", 0.5), ("XZ", -0.5), ("ZZ", 1.0)])
        self.assertEqual(h.terms, [("ZZ", 1.0)])
        self.assertTrue(h.is_diagonal())

    def test_diagonal_matches_matrix(self):
        h = PauliSum([("IZ", 0.3), ("ZZ", -1.1), ("II", 2.0)])
        np.testing.assert_allclose(h.diagonal(), np.diag(h.to_matrix()).real, atol=1e-14)

    def test_rejects_bad_labels(self):
        with self.assertRaises(ValueError):
            PauliSum([("XA", 1.0)])
        with self.assertRaises(ValueError):
            PauliSum([("X", 1.0), ("XX", 1.0)])
        with self.assertRaises(ValueError):
            PauliSum([("X", 1j)])


if __name__ == "__main__":
    unittest.main()
