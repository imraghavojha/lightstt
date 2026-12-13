"""Read the public CI measurements offline. Never reads an app trace."""

from argparse import ArgumentParser
import collections
import gzip
import hashlib
import json
from pathlib import Path


HERE = Path(__file__).resolve().parent


def checked(value, message):
    if not value:
        raise ValueError(message)


def read():
    index = json.loads((HERE / "index.json").read_text())
    runs, jobs = {}, {}
    data = (HERE / "measurements.jsonl.gz").read_bytes()
    checked(hashlib.sha256(data).hexdigest() == index["sha256"], "measurement digest")
    checked(index["version"] == 1, "unknown schema")
    commits = {row[0] for row in index["commits"]}
    checked(len(commits) == len(index["commits"]), "duplicate commit")
    for sha, parent, group, *_ in index["commits"]:
        checked(parent in commits or parent == index["base"], "unknown parent")
        checked(group in index["topics"], "unknown branch")
    for rid, sha, workflow, outcome, timestamp in index["runs"]:
        checked(rid not in runs and sha in commits, "bad run reference")
        runs[rid] = (sha, workflow, outcome, timestamp)
    for job, rid, name, status, *extra in index["jobs"]:
        checked(job not in jobs and rid in runs, "bad job reference")
        jobs[job] = (rid, name, status, *extra)
    counts = collections.Counter()
    values = {}
    for line in gzip.decompress(data).splitlines():
        job, rows = json.loads(line)
        checked(job in jobs and job not in values and len(rows) == jobs[job][-1], "bad row count")
        for key, value in rows:
            checked(isinstance(key, str) and key, "bad label")
            counts[job] += 1
        values[job] = rows
    checked(all(counts[job] == jobs[job][-1] for job in jobs), "missing values")
    checked(sum(counts.values()) == index["row_count"], "record total")
    return index, runs, jobs, values


def main():
    parser = ArgumentParser(description=__doc__)
    actions = parser.add_mutually_exclusive_group()
    actions.add_argument(
        "--list", metavar="FILTER", help="search branch, commit, job name, number or result"
    )
    actions.add_argument(
        "--rows", type=int, metavar="JOB", help="emit one ordered JSON array for other tools"
    )
    actions.add_argument("--labels", type=int, metavar="JOB", help="list labels and occurrence counts")
    actions.add_argument(
        "--show", nargs=2, metavar=("JOB", "PREFIX"), help="emit matching label/value pairs"
    )
    args = parser.parse_args()
    index, runs, jobs, values = read()
    if args.list is not None:
        topics = {entry[0]: entry[2] for entry in index["commits"]}
        for job, (rid, name, status, platform, *extra) in jobs.items():
            sha = runs[rid][0]
            fields = [str(job), str(rid), topics[sha], sha, name, status, platform, str(extra[-1])]
            if args.list.casefold() in " ".join(fields).casefold():
                print("\t".join(fields))
    elif args.rows is not None or args.labels is not None or args.show is not None:
        job = int(args.show[0]) if args.show else args.rows if args.rows is not None else args.labels
        if job not in values:
            parser.error("unknown job or no retained numerical observations")
        rows = values[job]
        if args.rows is not None:
            print(json.dumps(rows, separators=(",", ":")))
        elif args.labels is not None:
            for key, n in collections.Counter(row[0] for row in rows).items():
                print(f"{key}\t{n}")
        else:
            matches = [row for row in rows if row[0].startswith(args.show[1])]
            if not matches:
                parser.error("no matching labels")
            for key, value in matches:
                print(key, json.dumps(value))
    else:
        print("Verified public measurement digest, record counts and references.")
        print(len(index["commits"]), "commits,", len(runs), "workflow runs,", len(jobs), "jobs")
        print(len(values), "jobs with measurements,", index["row_count"], "rows")
        print(dict(collections.Counter(row[2] for row in jobs.values())))


if __name__ == "__main__":
    main()
