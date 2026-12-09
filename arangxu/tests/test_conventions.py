import unittest

import _path  # noqa: F401
import numpy as np

from arangxu.conventions import bitstring_to_index, index_to_bitstring, label_qubit, qubit_axis
from arangxu.pauli import PauliSum
from arangxu.statevector import initial_state


class ConventionTests(unittest.TestCase):
    def test_bitstrings_are_plain_base_two(self):
        self.assertEqual(bitstring_to_index("0011"), 3)
        self.assertEqual(index_to_bitstring(3, 4), "0011")

    def test_label_position_maps_to_qubit(self):
        self.assertEqual(label_qubit("XYZI", 0), "I")
        self.assertEqual(label_qubit("XYZI", 3), "X")

    def test_z_on_qubit_zero(self):
        iz, zi = PauliSum([("IZ", 1.0)]), PauliSum([("ZI", 1.0)])
        self.assertAlmostEqual(iz.expectation(initial_state(2, "01")), -1.0)
        self.assertAlmostEqual(iz.expectation(initial_state(2, "10")), 1.0)
        self.assertAlmostEqual(zi.expectation(initial_state(2, "01")), 1.0)

    def test_numpy_reshape_axis(self):
        psi = initial_state(3, "001")  # qubit 0 set
        t = psi.reshape([2] * 3)
        self.assertEqual(t[(0, 0, 1)], 1.0)
        self.assertEqual(qubit_axis(0, 3), 2)


if __name__ == "__main__":
    unittest.main()
