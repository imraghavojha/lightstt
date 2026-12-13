"""Workload and provenance shared by the attended and unattended release checks."""

import hashlib
import json
import os
from pathlib import Path
import re

CLIPS = ("brief", "short", "medium", "long")
BASE = "6090f82c45e584e778ac696627fb43e2e1238eeb"
VERIFICATION = "886c66ec04aaa6634c20a275f1dae2ed187683f4"
PREVIOUS = "b2012aa8b7b4486831ee4e6dcfe49cc6db526b74"


COMPLETIONS = {"legacy-finished", "clipboard-verified", "delivery-finished"}


def delivery_stage(name, visible):
    # A stage only distinguishes code paths. Even a matching stage must
    # have an independent exact clipboard or rendered-text observation.
    if name in ("main", "verification"):
        return "legacy-finished"
    return "delivery-finished" if visible else "clipboard-verified"


def require_completion(tags, name, visible):
    assert [tag for tag in tags if tag in COMPLETIONS] == [delivery_stage(name, visible)], (
        "missing, duplicate or wrong delivery path"
    )


def schedule(visible):
    plan = ["brief", "short", "short", "medium", "brief", "short", "short"] * 5
    if visible:
        plan += [
            "short",
            "brief",
            "medium",
            "short",
            "short",
            "brief",
            "short",
            "short",
            "brief",
            "long",
            "medium",
            "short",
        ]
    for index in (31, 20, 6):
        plan.insert(index, "long")
    return plan


def manifest(names):
    # Hash only generated, public fixtures in the isolated CI scratch directory.
    assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
    digest = hashlib.sha256()
    for key in (*CLIPS, "silence"):
        data = Path(key + ".pcm").read_bytes()
        digest.update(len(data).to_bytes(8, "big"))
        digest.update(data)
    manifest = Path(__file__).with_name("parakeet-v3.sha256")
    return dict(
        version=6,
        variants={name: Path(name + ".variant").read_text().strip() for name in names},
        helper_policy={name: Path(name + ".policy").read_text().strip() for name in names},
        close=os.environ["LAB_CLOSE"] == "true",
        order=names,
        sources=json.loads(Path("source-revisions.json").read_text()),
        session=[int(os.environ["GITHUB_RUN_ID"]), int(os.environ["GITHUB_RUN_ATTEMPT"])],
        input=digest.hexdigest(),
        model=hashlib.sha256(manifest.read_bytes()).hexdigest(),
        series=int(os.getenv("LAB_SERIES", "1")),
        index=int(os.getenv("LAB_INDEX", "0")),
    )


def validate_manifest(record, names):
    def require(ok):
        if not ok:
            raise ValueError("missing or inconsistent release provenance")

    def digest(value, size):
        require(isinstance(value, str) and re.fullmatch(r"[a-f0-9]{%d}" % size, value))

    require(type(record["version"]) is int and record["version"] in (3, 4, 5, 6))
    if record["version"] == 6:
        require(set(record["variants"]) == set(names))
        for name, variant in record["variants"].items():
            require(variant == "Standard" or (name == "candidate" and variant == "Diagnostics"))
    else:
        require("variants" not in record)
    require(
        record.get("helper_policy")
        == {name: ("uncached" if name in {"candidate", "twin"} else "inherited") for name in names}
    )
    require(type(record["close"]) is bool)
    require(record["order"] in [names, names[::-1]])
    require(set(record["sources"]) == set(names))
    for name, rev in record["sources"].items():
        digest(rev, 40)
        pinned = {
            "main": BASE,
            "previous": PREVIOUS,
            "verification": VERIFICATION,
            "twin": record["sources"]["candidate"],
        }
        require(rev == pinned.get(name, rev))
    require(len(record["session"]) == 2 and all(type(x) is int and x > 0 for x in record["session"]))
    digest(record["input"], 64)
    digest(record["model"], 64)
    require(
        record["model"]
        == hashlib.sha256(Path(__file__).with_name("parakeet-v3.sha256").read_bytes()).hexdigest()
    )
    require(type(record["series"]) is int and record["series"] in (1, 2))
    require(type(record["index"]) is int and 0 <= record["index"] < record["series"])


def compare_manifests(records):
    if len(records) == 1 and records[0] is None:
        return
    if not all(records):
        raise ValueError("cannot pool records without exact input and source identity")
    seen = set()
    jobs = {}
    for row in records:
        if row.get("variants") != records[0].get("variants"):
            raise ValueError("mismatched release variants")
        if any(
            row[key] != records[0][key]
            for key in ("version", "sources", "input", "model", "close", "helper_policy")
        ):
            raise ValueError("mismatched sources, audio or model")
        session = tuple(row["session"])
        trial = session + (row["index"],)
        if trial in seen:
            raise ValueError("duplicate trial")
        seen.add(trial)
        jobs.setdefault(session, []).append(row)
    for job in jobs.values():
        if any(len(job) != row["series"] for row in job):
            raise ValueError("missing pass")
        if len(job) == 2 and job[0]["order"] != job[1]["order"][::-1]:
            raise ValueError("launch order was not reversed")
