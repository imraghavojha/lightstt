"""Alter a completed public-numbers-only job. Reject each individual fault."""

from copy import deepcopy
from pathlib import Path
import sys
import unittest

from soak import audit, increasing, measurements


class Verification(unittest.TestCase):
    def setUp(self):
        audit(rows, count)

    def test_faults(self):
        def corrupt(label, change):
            data = deepcopy(rows)
            index = next(i for i, (k, _) in enumerate(data) if k == "mic." + label)
            change(data[index][1])
            with self.assertRaises(ValueError):
                audit(data, count)

        corrupt("bytes", lambda v: v.__setitem__(-1, 0))
        corrupt("bytes", lambda v: v.__setitem__(1, v[1] - 1))
        corrupt("cancel", lambda v: v.__setitem__(1, v[1] + 1))
        corrupt("driver", lambda v: v[3].__setitem__(2, 0))
        corrupt("take", lambda v: v.__setitem__(3, v[3] + 1))
        corrupt("interval", lambda v: v.__setitem__(1, 501))
        corrupt("interval", lambda v: v[5].__setitem__(4, 0))
        corrupt("interval", lambda v: v[-1].pop())
        corrupt("totals", lambda v: v.__setitem__(3, 2))
        with self.assertRaises(ValueError):
            audit(rows[:-1], count)
        with self.assertRaises(ValueError):
            audit(rows[:2] + rows[1:], count)
        with self.assertRaises(ValueError):
            audit([r for r in rows if r[0] != "mic.take"], count)
        if count == 1500:
            with self.assertRaises(ValueError):
                audit([r for r in rows if r[0] != "mic.lifetime"], count)

    def test_growth(self):
        page = 1 / 64
        self.assertTrue(increasing([i // 10 * page for i in range(80)], 0.01562))
        self.assertTrue(increasing([i for i in range(122)], 1))
        self.assertFalse(increasing([1] * 80, 1))
        self.assertFalse(increasing([10] * 70 + [33] * 10, 1))
        self.assertFalse(increasing([10, 11] * 40, 0.01562))


if __name__ == "__main__":
    rows = measurements(Path(sys.argv.pop(1)).read_text())
    count = int(sys.argv.pop(1))
    unittest.main()
