"""Fail closed on missing checks or a different revision, even on a green run."""

import contextlib
import copy
import io
import unittest

import apple
import audit


class Checks(unittest.TestCase):
    def test_selection(self):
        for name in [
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
            "original-speech",
        ]:
            self.assertIn(name, apple.select("full"))
        for text in ["", "capture,source-audit", "models,bogus", "full,delivery", "$(whoami)"]:
            with self.assertRaises(ValueError):
                apple.select(text)

    def test_evidence(self):
        sha = "a" * 40
        branch = "isolated"
        jobs = []
        for n in sorted(audit.EXPECTED):
            host = "macos-26" if n in ["core / native", "packaging"] else "ubuntu-24.04"
            jobs.append(
                dict(
                    id=len(jobs) + 1,
                    name=n,
                    failed=[],
                    status="success",
                    labels=[apple.checks[n].os if n in apple.checks else host],
                )
            )
        record = dict(sha=sha, branch=branch, id=1, attempt=1, outcome="success", jobs=jobs)
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertTrue(audit.audit(record, sha, branch))
            for mutate in [
                lambda j: j.pop(0),
                lambda j: j[0].update(status="failure"),
                lambda j: j[0].update(status="skipped"),
                lambda j: j[0].update(status="cancelled"),
                lambda j: j[0].update(failed=[4]),
                lambda j: j[0].update(labels=["self-hosted"]),
            ]:
                damaged = copy.deepcopy(record)
                mutate(damaged["jobs"])
                self.assertFalse(audit.audit(damaged, sha, branch))
            for mutate in [
                lambda d: d.update(sha="f" * 40),
                lambda d: d.update(branch="other"),
                lambda d: d["jobs"].append(jobs[0]),
            ]:
                damaged = copy.deepcopy(record)
                mutate(damaged)
                with self.assertRaises(ValueError):
                    audit.audit(damaged, sha, branch)


if __name__ == "__main__":
    unittest.main()
