"""Check every requested job, including intentionally strict controls.

Offline mode reads the saved run index. Refresh it using GitHub CLI with
--collect COMMIT RUN RUN RUN on a checkout of the measured code.
"""

from collections import Counter
import json
from pathlib import Path
import re
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
workflows = root / ".github/workflows"
plan = Path(__file__).with_name("review.txt")
repo = "imraghavojha/lightstt"
branch = "cloud/lightstt-unified-dec12"


def require(ok, message):
    if not ok:
        raise ValueError(message)


def expected():
    # These three workflows use literal push markers and one-dimensional
    # matrices. Refuse unrecognized gates rather than silently omit checks.
    tags = set(re.findall(r"\[[a-z0-9-]+\]", plan.read_text()))
    selected = set()
    result = {}
    for file in ("candidate.yml", "verify.yml", "lab.yml"):
        code = (workflows / file).read_text().split("\njobs:\n", 1)[1]
        jobs = []
        for block in re.split(r"(?=^  [a-z])", code, flags=re.M):
            if not block:
                continue
            name = block.split(":", 1)[0].strip()
            require(re.fullmatch("[a-z-]+", name), "unexpected job name")
            gate = re.search(r"^    if: (.+)$", block, flags=re.M)
            if gate:
                labels = set(re.findall(r"'(\[[a-z0-9-]+\])'", gate[1]))
                require(labels, "unknown condition for " + name)
                if not tags & labels:
                    continue
                selected.update(tags & labels)
            if "      matrix:" in block:
                spec = re.search(r"^        (runner|os|loss|trial): (.+)$", block, flags=re.M)
                require(spec, "unknown matrix")
                if name == "trace-series":
                    require("[rc-suite]" in tags, "expected both trace comparisons")
                    values = json.loads(re.search(r"""'(\["diagnostic-series".+?\])'""", spec[2])[1])
                else:
                    require(re.fullmatch(r"\[[a-z0-9, -]+\]", spec[2]), "unknown matrix values")
                    values = spec[2][1:-1].split(", ")
                jobs.extend(f"{name} ({v})" for v in values)
            else:
                jobs.append(name)
        require(len(set(jobs)) == len(jobs) and jobs, "missing or duplicate jobs")
        result[file] = sorted(jobs)
    require(selected == tags, "unsupported release marker")
    return result


def request(path):
    reply = subprocess.check_output(["gh", "api", f"repos/{repo}/actions/runs/{path}"], timeout=90)
    return json.loads(reply)


def collect(sha, ids):
    require(re.fullmatch(r"[0-9a-f]{40}", sha), "full commit required")
    require(len(ids) == 3 and all(i.isdigit() for i in ids), "three run numbers required")
    runs = {}
    for rid in ids:
        run = request(rid)
        require(run["head_sha"] == sha and run["head_branch"] == branch, "wrong revision")
        require(run["event"] == "push" and run["repository"]["full_name"] == repo, "wrong run")
        require(run["status"] == "completed", "run in progress")
        file = run["path"].split("/")[-1]
        require(file not in runs, "duplicate workflow")
        jobs = request(f"{rid}/jobs?filter=latest&per_page=100")
        require(len(jobs["jobs"]) == jobs["total_count"], "truncated job list")
        runs[file] = dict(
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
    print(json.dumps(dict(sha=sha, branch=branch, runs=runs), indent=2))


def audit(record):
    require(
        re.fullmatch(r"[0-9a-f]{40}", record["sha"]) and record["branch"] == branch, "wrong revision"
    )
    checks = expected()
    require(checks.keys() == record["runs"].keys(), "workflow missing")
    valid = True
    print(f"# Verification at {record['sha']}\n")
    for file, wanted in checks.items():
        run = record["runs"][file]
        url = f"https://github.com/{repo}/actions/runs/{run['id']}"
        names = [row["name"] for row in run["jobs"]]
        require(len(names) == len(set(names)), "duplicated job")
        active = [row for row in run["jobs"] if row["name"] in wanted or row["status"] != "skipped"]
        totals = Counter(row["status"] for row in active)
        missing = set(wanted) - set(names)
        valid &= not missing and run["outcome"] == "success"
        print(f"## [{file}]({url})\n")
        print(
            f"Attempt {run['attempt']} · {len(wanted)} requested · {len(missing)} absent · "
            + " · ".join(f"{n} {k}" for k, n in sorted(totals.items()))
            + ".\n"
        )
        print("| Check | Hosted label | Result | Failed steps |")
        print("|---|---|---|---|")
        for row in sorted(active, key=lambda r: r["name"]):
            valid &= row["status"] == "success" and not row["failed"]
            print(
                f"| [{row['name']}]({url}/job/{row['id']}) | {', '.join(row['labels'])} | "
                + f"{row['status']} | {', '.join(map(str, row['failed'])) or '—'} |"
            )
        for name in sorted(missing):
            print(f"| {name} | — | MISSING | — |")
        print()
    return valid


if __name__ == "__main__":
    args = sys.argv[1:]
    if args == ["--plan"]:
        for file, names in expected().items():
            print(file, len(names), ", ".join(names))
    elif args and args[0] == "--collect":
        collect(args[1], args[2:])
    elif len(args) == 1:
        if not audit(json.loads(Path(args[0]).read_text())):
            sys.exit("One or more release checks failed, were skipped or are missing.")
    else:
        sys.exit(__doc__)
