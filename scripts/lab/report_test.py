"""Fault tests against a completed, public-numbers-only fixture. No network."""

from pathlib import Path
import copy
import hashlib
from measurements import BASE, compare_manifests, validate_manifest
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

        version = self.data.get("manifest", {}).get("version")
        if version == 6:
            edit(lambda d: d["manifest"].pop("variants"))
            edit(lambda d: d["manifest"]["variants"].update(candidate="none"))
            edit(lambda d: d["manifest"]["variants"].update({self.base: "Diagnostics"}))
            edit(lambda d: d["manifest"].update(version=5))
        if version in (5, 6):
            edit(lambda d: d.pop("calibration"))
            edit(lambda d: d["calibration"][-1].__setitem__(2, 0))
            edit(lambda d: d["manifest"].update(version=4))
        candidate = "candidate."
        edit(lambda d: d["verified_per_version"].update(mismatches=1))
        edit(lambda d: d["verified_per_version"].update(archive_errors=1))
        edit(lambda d: d["verified_per_version"].update(orphans=1))
        edit(lambda d: d.update(endpoint="posted"))
        edit(lambda d: d["times_ms"].__setitem__(6, "post_confirmation"))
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

        edit(lambda d: d.pop(candidate + "post"))
        edit(lambda d: d.update({candidate + "post_seconds": 599.25}))
        edit(lambda d: d.pop(candidate + "quiescent.300"))
        edit(lambda d: d["idle.floor"].__setitem__(0, -1))
        edit(lambda d: d[candidate + "cold_app"].pop())
        edit(lambda d: d[candidate + "load_increment"].__setitem__(0, 1e6))
        edit(lambda d: d[candidate + "warm_short_ms"][4].__setitem__(0, 1e6))
        edit(lambda d: d[candidate + "after_idle_ms"].__setitem__(7, 1e6))
        edit(lambda d: d["audio_seconds"].update(short=20))
        edit(lambda d: d["receiver.totals"].pop())
        edit(lambda d: d["resources"][0].pop())

    def test_provenance(self):
        manifest = Path(__file__).with_name("parakeet-v3.sha256")
        first = dict(
            version=3,
            helper_policy=dict(main="inherited", candidate="uncached"),
            close=True,
            order=["main", "candidate"],
            sources=dict(main=BASE, candidate="c" * 40),
            session=[1234, 1],
            input="1" * 64,
            model=hashlib.sha256(manifest.read_bytes()).hexdigest(),
            index=0,
            series=2,
        )
        second = dict(first, order=first["order"][::-1], index=1)
        for record in [first, second]:
            validate_manifest(record, first["order"])
            validate_manifest(dict(record, version=4), first["order"])
            validate_manifest(dict(record, version=5), first["order"])
        compare_manifests([first, second])
        a = dict(first, version=6, variants=dict(main="Standard", candidate="Standard"))
        b = dict(second, version=6, variants=dict(main="Standard", candidate="Diagnostics"))
        for record in [a, b]:
            validate_manifest(record, first["order"])
        with self.assertRaises(ValueError):
            compare_manifests([a, b])
        with self.assertRaises(ValueError):
            validate_manifest(dict(first, sources=dict(first["sources"], main="d" * 40)), first["order"])
        with self.assertRaises(ValueError):
            validate_manifest(
                dict(first, helper_policy=dict(main="uncached", candidate="uncached")), first["order"]
            )
        for records in [
            [first, dict(second, version=4)],
            [first, dict(second, helper_policy=dict(main="inherited", candidate="inherited"))],
            [first],
            [first, first],
            [first, None],
            [first, dict(second, order=first["order"])],
            [first, dict(second, input="2" * 64)],
            [first, dict(second, close=False)],
            [first, dict(second, model="3" * 64)],
            [first, dict(second, sources=dict(first["sources"], candidate="d" * 40))],
        ]:
            with self.assertRaises(ValueError):
                compare_manifests(records)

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
