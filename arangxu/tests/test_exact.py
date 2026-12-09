import unittest

import _path  # noqa: F401

from arangxu.exact import ground_state
from arangxu.pauli import PauliSum


def number_operator(n: int) -> PauliSum:
    """N = sum_q (I - Z_q) / 2."""
    terms = []
    for q in range(n):
        lab = ["I"] * n
        lab[n - 1 - q] = "Z"
        terms += [("I" * n, 0.5), ("".join(lab), -0.5)]
    return PauliSum(terms)


class ExactTests(unittest.TestCase):
    def test_sector_restriction(self):
        h = number_operator(4) * -1.0
        self.assertAlmostEqual(ground_state(h)[0], -4.0)
        self.assertAlmostEqual(ground_state(h, {"particles": 2})[0], -2.0)

    def test_alpha_beta_sector(self):
        h = number_operator(4) * -1.0
        e, psi = ground_state(h, {"alpha": 1, "beta": 0, "order": "interleaved"})
        self.assertAlmostEqual(e, -1.0)
        support = [b for b in range(16) if abs(psi[b]) > 1e-12]
        for b in support:  # one even (alpha) qubit, no odd (beta) qubit
            self.assertEqual(bin(b & 0b0101).count("1"), 1)
            self.assertEqual(b & 0b1010, 0)


if __name__ == "__main__":
    unittest.main()
