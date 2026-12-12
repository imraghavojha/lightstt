"""Fault tests against a completed, public-numbers-only fixture. No network."""

from pathlib import Path
import copy
import json
import sys
import unittest

import report


class Verification(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = report.parse(Path(job).read_text())
        versions, _, _ = report.validate(cls.data)
        cls.base = versions[0]

    def test_detect_bad_evidence(self):
        def edit(action):
            d = copy.deepcopy(self.data)
            action(d)
            with self.assertRaises((ValueError, KeyError)):
                report.validate(d)

        candidate = "candidate."
        edit(lambda d: d["verified_per_version"].update(mismatches=1))
        edit(lambda d: d["verified_per_version"].update(archive_errors=1))
        edit(lambda d: d["verified_per_version"].update(orphans=1))
        edit(lambda d: d.update(endpoint="posted"))
        edit(lambda d: d.pop(self.base + ".cold.1"))
        edit(lambda d: d.pop(candidate + "idle"))
        edit(lambda d: d["receiver.totals"].__setitem__(0, 149))
        edit(lambda d: d[candidate + "idle"].pop(1))
        edit(lambda d: d[candidate + "idle"][2].__setitem__(4, 999999))
        edit(lambda d: d[candidate + "active_per_minute"][1].__setitem__(0, 0))
        edit(lambda d: d[candidate + "cold.19"].__setitem__(4, 999999))
        edit(lambda d: d[candidate + "cold_ms"][4].__setitem__(1, 0))
        edit(lambda d: d.update({"idle.seconds": 599}))
        edit(lambda d: d[candidate + "footprint_and_rss_after_each_take"].pop())
        edit(lambda d: d[candidate + "cold.0"].__setitem__(2, float("nan")))
        edit(lambda d: d[candidate + "per_minute_long"].pop())
        edit(lambda d: d[candidate + "warm_all_ms"][4].__setitem__(0, 999999))

    def test_duplicate_measurement(self):
        with self.assertRaises(ValueError):
            report.parse(json.dumps([["candidate.cold.1", 1]] * 2))

    def test_quantiles_and_zero(self):
        self.assertEqual(report.q(list(range(1, 101)), 95), 95)
        self.assertEqual(report.q([1, 4, 8, 9], 50), 6)
        self.assertEqual(report.delta(0, 4), "—")
        self.assertEqual(report.delta(120, 60), "-50.0%")


if __name__ == "__main__":
    job = sys.argv.pop(1)
    unittest.main()
