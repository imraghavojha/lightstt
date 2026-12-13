"""Prove the release audit does not silently discard failed or absent jobs."""

import contextlib
import copy
import io
import unittest

import audit


class Checks(unittest.TestCase):
    def setUp(self):
        matrix = audit.expected()
        self.assertEqual(set(matrix), {"candidate.yml", "verify.yml", "lab.yml"})
        for required in [
            "release-series",
            "trace-live",
            "trace-series (diagnostic-series)",
            "trace-series (overhead-series)",
            "session-growth",
            "raw-continuity",
            "editor-clients",
            "editor-parity",
            "recipient-race",
            "player-descriptors",
            "focus-readback (role)",
            "focus-readback (element)",
        ]:
            self.assertIn(required, matrix["lab.yml"])
        self.assertIn("original-speech", matrix["verify.yml"])
        runs = {}
        for file, names in matrix.items():
            jobs = [
                dict(id=i, name=n, failed=[], status="success", labels=[]) for i, n in enumerate(names)
            ]
            jobs.append(dict(name="unscheduled", status="skipped"))
            runs[file] = dict(id=1, attempt=1, outcome="success", jobs=jobs)
        self.data = dict(sha="1" * 40, branch=audit.branch, runs=runs)

    def test_broken(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertTrue(audit.audit(self.data))
            for mutate in [
                lambda j: j.pop(0),
                lambda j: j[0].update(status="failure"),
                lambda j: j[0].update(status="skipped"),
                lambda j: j[0].update(status="cancelled"),
                lambda j: j[0].update(failed=[4]),
            ]:
                data = copy.deepcopy(self.data)
                mutate(data["runs"]["lab.yml"]["jobs"])
                self.assertFalse(audit.audit(data))
            for mutate in [
                lambda d: d["runs"].pop("verify.yml"),
                lambda d: d.update(branch="main"),
                lambda d: d["runs"]["lab.yml"]["jobs"].append(d["runs"]["lab.yml"]["jobs"][0]),
            ]:
                data = copy.deepcopy(self.data)
                mutate(data)
                with self.assertRaises(ValueError):
                    audit.audit(data)


if __name__ == "__main__":
    unittest.main()
