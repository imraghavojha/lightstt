"""Verify a full Mac review. Collect once, then replay the public metadata offline."""

import argparse
from collections import Counter
import json
import re
import subprocess

from apple import checks

REPO = "imraghavojha/lightstt"
CORE = ["core / " + name for name in ("native", "portable", "viewer", "memory")]
EXPECTED = {"plan", "packaging", *CORE, *checks}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def collect(sha, branch, rid):
    def request(suffix):
        path = f"repos/{REPO}/actions/runs/{int(rid)}{suffix}"
        return json.loads(subprocess.check_output(["gh", "api", path], timeout=90))

    run = request("")
    require(run["head_sha"] == sha and run["head_branch"] == branch, "wrong revision")
    require(
        run["repository"]["full_name"] == REPO and run["path"] == ".github/workflows/candidate.yml",
        "wrong workflow",
    )
    require(
        run["event"] in {"push", "workflow_dispatch"} and run["status"] == "completed",
        "unfinished or unexpected event",
    )
    jobs = request("/jobs?filter=latest&per_page=100")
    require(len(jobs["jobs"]) == jobs["total_count"], "truncated job list")
    return dict(
        sha=sha,
        branch=branch,
        id=int(rid),
        attempt=run["run_attempt"],
        outcome=run["conclusion"],
        jobs=[
            dict(
                id=j["id"],
                name=j["name"],
                status=j["conclusion"],
                labels=j["labels"],
                start=j["started_at"],
                end=j["completed_at"],
                failed=[s["number"] for s in j["steps"] if s["conclusion"] == "failure"],
            )
            for j in jobs["jobs"]
        ],
    )


def audit(record, sha, branch):
    require(
        re.fullmatch(r"[0-9a-f]{40}", sha) and record["sha"] == sha and record["branch"] == branch,
        "wrong revision",
    )
    rows = record["jobs"]
    names = {row["name"] for row in rows}
    require(len(rows) == len(names) == len({row["id"] for row in rows}), "duplicate job")
    missing = EXPECTED - names
    valid = names == EXPECTED and record["outcome"] == "success"
    totals = Counter(row["status"] for row in rows)
    url = f"https://github.com/{REPO}/actions/runs/{record['id']}"
    print(f"# [Verification at {sha}]({url})\n")
    print(
        f"Attempt {record['attempt']} · {len(EXPECTED)} requested including the plan · {len(missing)} absent · "
        + " · ".join(f"{n} {k}" for k, n in sorted(totals.items()))
        + ".\n"
    )
    print("| Check | Hosted label | Result | Failed steps |\n|---|---|---|---|")
    for row in sorted(rows, key=lambda r: r["name"]):
        name = row["name"]
        expected_os = (
            checks[name].os
            if name in checks
            else ("macos-26" if name in {"packaging", "core / native"} else "ubuntu-24.04")
        )
        valid &= row["status"] == "success" and not row["failed"] and row["labels"] == [expected_os]
        print(
            f"| [{name}]({url}/job/{row['id']}) | {', '.join(row['labels'])} | "
            + f"{row['status']} | {', '.join(map(str, row['failed'])) or '—'} |"
        )
    for name in sorted(missing):
        print(f"| {name} | — | MISSING | — |")
    return valid


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sha")
    parser.add_argument("branch")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--collect", type=int, metavar="RUN")
    source.add_argument("--read", type=argparse.FileType("r"), metavar="JOBS_JSON")
    args = parser.parse_args()
    if args.collect is not None:
        print(json.dumps(collect(args.sha, args.branch, args.collect), indent=2))
    elif not audit(json.load(args.read), args.sha, args.branch):
        parser.exit(1, "Release checks failed, used unexpected runners, were skipped or are missing.\n")
