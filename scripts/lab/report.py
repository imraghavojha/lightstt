#!/usr/bin/env python3
"""Convert a complete external receiver job to comparable, aggregate-only tables.

Pass the output of gh run view --job JOB --log or a list of [LAB key, value]
pairs. Multiple files must have identical workload and baseline. Pool matched
timing observations, but display resource counters for each runner separately.
"""

import argparse
import json
import math
import random
import re
import statistics
from pathlib import Path

import calibration
from measurements import CLIPS, compare_manifests, schedule, validate_manifest

VERSIONS = {"main", "candidate", "previous", "verification", "twin"}
ROLES = ("App", "Helper", "Total")
COLUMNS = ["cpu_ms", "irq", "pkg", "energy_mJ", "footprint", "peak", "rss", "read", "written"]
METRICS = [
    "CPU ms",
    "Interrupt wakes",
    "Package wakes",
    "Energy mJ",
    "Physical footprint MiB",
    "Lifetime peak MiB",
    "RSS MiB",
    "Disk read MiB",
    "Disk written MiB",
]
COLD = [
    "Helper inference",
    "Other transcription service",
    "Remaining app and observer",
    "Outside inference",
    "Stop to visible text",
    "External stop request to receipt",
    "Start to initial panel visibility check",
    "Reply to key post",
    "Key post to display",
    "Launch to ready",
    "Launch through first delivery",
]


def require(condition, note):
    if not condition:
        raise ValueError(note)


def numbers(row, n):
    require(
        type(row) is list
        and len(row) == n
        and all(type(x) in (int, float) and math.isfinite(x) and x >= 0 for x in row),
        "invalid metric",
    )
    return row


def measurements(data):
    if data.lstrip().startswith("["):
        rows = json.loads(data)
    else:
        rows = []
        for line in data.splitlines():
            line = re.sub(r"\x1b\[[0-9;]*m", "", line)
            match = re.search(r"(?:^|\s)LAB ([.a-z_0-9]+) (.*)$", line)
            if match:
                rows.append((match.group(1), json.loads(match.group(2))))
    return rows


def parse(data):
    rows = measurements(data)
    result = {}
    for k, v in rows:
        if k.endswith(".pacing_ms") or k == "verified_rounds":
            continue
        require(k not in result, "duplicate data, pass each job separately")
        result[k] = v
    return result


def extract(data):
    # Split only at a new calibrated counter record. A missing second pass
    # or an appended duplicate fails joint provenance validation below.
    rows = []
    for k, v in measurements(data):
        if k == "units" and rows:
            yield parse(json.dumps(rows))
            rows = []
        rows.append([k, v])
    require(bool(rows), "empty measurement file")
    yield parse(json.dumps(rows))


def q(values, p):
    return statistics.median(values) if p == 50 else sorted(values)[math.ceil(len(values) * p / 100) - 1]


def check_timing(row):
    require(
        abs(row[4] - row[0] - row[3]) < 0.001 and abs(row[3] - row[1] - row[2]) < 0.001,
        "invalid stop decomposition",
    )
    require(
        row[7] + row[8] <= row[2] + 0.001 and row[5] + 1 >= row[4],
        "impossible time between delivery stages",
    )


def check_summary(rows, summary):
    require(rows and len(summary) == len(rows[0]), "missing timing stage")
    for col, reference in zip(zip(*rows), summary):
        require(
            all(abs(q(col, p) - value) < 0.001 for p, value in zip((50, 95), numbers(reference, 2))),
            "timings differ from native summary",
        )


def check_totals(rows, n, width=9):
    require(len(rows) == n, "missing app or helper")
    for row in rows:
        numbers(row, width)
    require(all(abs(sum(c[:-1]) - c[-1]) < 0.001 for c in zip(*rows)), "incorrect total")


def validate(data):
    require(
        data.get("endpoint") == "Command-V into separate AppKit receiver", "external endpoint absent"
    )
    require(
        data.get("verified_per_version")
        == dict(cold=24, warm=50, distributed=1, mismatches=0, archive_errors=0, orphans=0),
        "incomplete run or integrity failure",
    )
    require(data["units"]["columns"] == COLUMNS and data["units"]["cpu_ns"] > 0, "counter schema")
    require(
        data["times_ms"]
        == [
            "helper",
            "service_overhead",
            "app_and_observer",
            "outside_inference",
            "stop_to_visible",
            "pipe_to_visible",
            "start_to_initial_panel"
            if data.get("manifest", {}).get("version") in (4, 5, 6)
            else "start_to_popup",
            "reply_to_post",
            "post_to_display",
            "ready_cold",
            "launch_to_visible_cold",
        ],
        "timing schema",
    )
    require(
        abs(data["idle.seconds"] - 600) < 0.5 and abs(data["unloaded.seconds"] - 60) < 0.5,
        "wrong observation time",
    )
    names = [name for name in VERSIONS if name + ".idle" in data]
    require(
        len(names) == 2 and "candidate" in names and data["receiver.totals"][0] == 150,
        "pair or receipt count",
    )
    names = sorted(names, key=lambda n: n == "candidate")
    if "manifest" in data:
        validate_manifest(data["manifest"], names)
        if data["manifest"]["version"] in (5, 6):
            calibration.check(data["calibration"], data["units"]["cpu_ns"])
        else:
            require("calibration" not in data, "unexpected counter controls")
        require(data.get("helper_policy") == data["manifest"]["helper_policy"], "helper policy mismatch")
    require(data["resources"] == [COLUMNS, "app", "helper", "sum"], "resource schema")
    require(set(data["audio_seconds"]) == set(CLIPS), "input inventory")
    seconds = numbers([data["audio_seconds"][k] for k in CLIPS], len(CLIPS))
    require(0 < seconds[0] < seconds[1] < seconds[2] < 15 < seconds[3], "wrong clip lengths")
    for k in ("idle.floor", "unloaded.floor"):
        numbers(data[k], 9)
    require(len(data["receiver.totals"]) == 2, "missing observer")
    numbers(data["receiver.totals"][1], 9)
    paths = {}
    for name in names:
        item = paths[name] = {k.split(".", 1)[1]: v for k, v in data.items() if k.startswith(name + ".")}
        for stage, n in [("idle", 3), ("active_per_minute", 3), ("unloaded", 2), ("post", 3)]:
            check_totals(item[stage], n)
        require(abs(item["post_seconds"] - 600) < 0.5, "last delivery interval")
        for cutoff in [1, 3, 10, 30, 60, 120, 300]:
            check_totals(item["quiescent." + str(cutoff)], 3)
        for role in ["app", "helper", "total"]:
            costs = item["cold_" + role]
            require(len(costs) == len(COLUMNS), "missing cold process cost")
            for pair_values in costs:
                median, tail = numbers(pair_values, 2)
                require(median <= tail, "inconsistent cold cost")
        numbers(item["concurrent_peaks"], 2)
        require(len(item["footprint_and_rss_after_each_take"]) == 50, "incomplete memory series")
        for sample in item["footprint_and_rss_after_each_take"]:
            numbers(sample, 4)
        check_timing(numbers(item["after_idle_ms"], 9))
        for clip in CLIPS:
            check_totals(item["per_minute_" + clip], 3, 4)
        for phase in ("empty", "loaded", "after_silence", *("after_" + k for k in CLIPS)):
            numbers(item["helper_" + phase], 9)
        increment = numbers(item["load_increment"], 2)
        for i, total in zip((4, 6), increment):
            require(
                abs(item["helper_loaded"][i] - item["helper_empty"][i] - total) < 0.001,
                "incorrect model increment",
            )
        for kind, n, width in [("cold", 24, 11), ("visible", 50, 9)]:
            table = {}
            for k, v in item.items():
                if not k.startswith(kind + "."):
                    continue
                parts = k.split(".")
                key = parts[-2] if kind == "visible" else "short"
                idx = int(parts[-1])
                require(key in CLIPS and idx not in table, "duplicate trial or clip")
                table[idx] = (key, numbers(v, width))
                check_timing(v)
            require(set(table) == set(range(n)), "missing trial")
            item[kind] = [table[i] for i in range(n)]
            summary = item["cold_ms" if kind == "cold" else "warm_all_ms"]
            check_summary([row for _, row in item[kind]], summary)
        require([clip for clip, _ in item["visible"]] == schedule(True), "different input order")
        for key in CLIPS:
            check_summary(
                [row for clip, row in item["visible"] if clip == key], item["warm_" + key + "_ms"]
            )
        seconds = sum(data["audio_seconds"][k] for k, _ in item["visible"])
        require(abs(seconds - item["active_seconds_of_input"]) < 0.001, "unmatched duration")
    a, b = map(paths.get, names)
    require([r[0] for r in a["visible"]] == [r[0] for r in b["visible"]], "asymmetric workload")
    return names, a, b


def delta(x, y):
    return "—" if not x else f"{(y / x - 1) * 100:+.1f}%"


def pair(x, y):
    decimals = 5 if min(x, y) < 1 and max(x, y) > 0 else 3
    return f"{x:.{decimals}f} → {y:.{decimals}f} ({delta(x, y)})"


def bootstrap(x, y, p):
    # Resample matched trials, never individual endpoints independently.
    # Describes sensitivity to trial mix, not differences between machines.
    rng = random.Random(314159)
    pairs = list(zip(x, y))
    trials = []
    for _ in range(2000):
        a, b = zip(*rng.choices(pairs, k=len(pairs)))
        if (start := q(a, p)) > 0:
            trials.append((q(b, p) / start - 1) * 100)
    return f"{q(trials, 2.5):+.1f}% to {q(trials, 97.5):+.1f}%" if trials else "—"


def table(*fields):
    print("| " + " | ".join(map(str, fields)) + " |")


def heading(*fields):
    table(*fields)
    table("---", *(["---:"] * (len(fields) - 1)))


def timings(pairs):
    for key, label in [("cold", "Cold process"), ("visible", "Warm process")]:
        print(f"\n## {label} timings in milliseconds\n")
        heading("Stage", "p50", "p95", "p95 paired resampling range")
        left, right = ([r for _, a, b in pairs for clip, r in (a, b)[side][key]] for side in (0, 1))
        for i, (x, y) in enumerate(zip(zip(*left), zip(*right))):
            band = bootstrap(x, y, 95) if i in (0, 3, 4, 5, 9) else "—"
            stage = COLD[i]
            if i == 6 and pairs[0][0]["times_ms"][6] == "start_to_popup":
                stage = "Start to last panel order (may include confirmation)"
            table(stage, pair(q(x, 50), q(y, 50)), pair(q(x, 95), q(y, 95)), band)
        if key == "visible":
            print()
            heading(
                "Clip seconds",
                "Count",
                "Inference p50",
                "Inference p95",
                "Outside p50",
                "Outside p95",
                "Visible p50",
                "Visible p95",
            )
            for clip in CLIPS:
                x, y = (
                    [r for _, a, b in pairs for c, r in (a, b)[side][key] if c == clip]
                    for side in (0, 1)
                )
                table(
                    f"{pairs[0][0]['audio_seconds'][clip]:.3f}",
                    len(x),
                    *(
                        pair(q([r[i] for r in x], p), q([r[i] for r in y], p))
                        for i in (0, 3, 4)
                        for p in (50, 95)
                    ),
                )


def usage(data, a, b):
    print(
        f"\n{a['active_seconds_of_input']:.3f} seconds of warm input per version. "
        f"Shared idle {data['idle.seconds']:.3f} s. Sleeping control CPU {data['idle.floor'][0]:.5f} ms. "
        f"CPU counter unit {data['units']['cpu_ns']:.3f} ns.\n"
    )
    if "calibration" in data:
        print(calibration.describe(data["calibration"], data["units"]["cpu_ns"]), "\n")
    heading("Window and metric", *ROLES)
    for key, label in [
        ("post", "600 s after visible delivery"),
        ("idle", "600 s shared idle"),
        ("unloaded", "60 s unloaded"),
        ("active_per_minute", "Per input minute"),
    ]:
        if key not in a:
            continue
        for i, measure in enumerate(METRICS):
            if i == 5:
                continue
            rows = [pair(x[i], y[i]) for x, y in zip(a[key], b[key])]
            if i == 3 and all(row[i] == 0 for d in (a, b) for row in d[key]):
                rows = ["Unavailable"] * len(rows)
            if len(rows) == 2:
                rows.insert(1, "Exited")
            table(label + " · " + measure, *rows)
    print()
    heading("Warm peaks in MiB", "App high water", "Helper high water", "Sampled simultaneous total")
    table(
        "Physical footprint",
        *(pair(a["active_per_minute"][i][5], b["active_per_minute"][i][5]) for i in (0, 1)),
        pair(a["concurrent_peaks"][0], b["concurrent_peaks"][0]),
    )
    table("RSS", "—", "—", pair(a["concurrent_peaks"][1], b["concurrent_peaks"][1]))
    print()
    heading("Isolated helper in MiB", "Physical footprint", "RSS")
    for key, label in [
        ("empty", "Empty"),
        ("loaded", "Model loaded"),
        ("after_silence", "After all inputs"),
    ]:
        table(label, *(pair(a["helper_" + key][i], b["helper_" + key][i]) for i in (4, 6)))
    for key, label in [
        ("loaded", "Model load increment"),
        ("after_silence", "Model and inference increment"),
    ]:
        table(
            label,
            *(pair(*(d["helper_" + key][i] - d["helper_empty"][i] for d in (a, b))) for i in (4, 6)),
        )
    print()
    heading("After idle, one trial", "Helper ms", "Outside ms", "Visible ms")
    table("Short clip", *(pair(a["after_idle_ms"][i], b["after_idle_ms"][i]) for i in (0, 3, 4)))
    print()
    heading(
        "Per minute of each input",
        "App CPU ms",
        "Helper CPU ms",
        "Total CPU ms",
        "Total interrupt wakes",
        "Total package wakes",
    )
    for clip in CLIPS:
        key = "per_minute_" + clip
        table(
            clip,
            *(pair(a[key][r][i], b[key][r][i]) for r, i in [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2)]),
        )
    print()
    heading(
        "Matched warm take medians in MiB", "App physical", "Helper physical", "App RSS", "Helper RSS"
    )
    for start in (0, 10, 20, 30, 40):
        table(
            f"{start + 1}–{start + 10}",
            *(
                pair(
                    *(
                        statistics.median(
                            r[i] for r in d["footprint_and_rss_after_each_take"][start : start + 10]
                        )
                        for d in (a, b)
                    )
                )
                for i in range(4)
            ),
        )


def targets(a, b):
    # Per-run thresholds. Never use a quiet interval from another runner.
    mb = 1_000_000 / 2**20
    for label, stage, role, col, factor in [
        ("Post-delivery CPU ms", "post", 2, 0, 0.1),
        ("Active CPU ms/min", "active_per_minute", 2, 0, 1 / 3),
        ("Resident MiB", "idle", 2, 6, 1 / 9),
        ("Physical footprint MiB", "idle", 2, 4, 0.5),
    ]:
        x = a[stage][role][col]
        y = b[stage][role][col]
        yield label, x, y, x * factor, b[stage][1][col], x > 0 and y <= x * factor
    for label, stage, role, col, ceiling in [
        ("Application footprint MiB", "idle", 0, 4, 10 * mb),
        ("Unloaded footprint MiB", "unloaded", 1, 4, 20 * mb),
        ("Application RSS MiB", "idle", 0, 6, 10 * mb),
        ("Unloaded RSS MiB", "unloaded", 1, 6, 20 * mb),
    ]:
        x = a[stage][role][col]
        y = b[stage][role][col]
        yield label, x, y, ceiling, None, y < ceiling
    for label, key in [("Cold", "cold_ms"), ("Warm", "warm_all_ms")]:
        for col, p in enumerate((50, 95)):
            x, y = a[key][4][col], b[key][4][col]
            yield f"{label} visible p{p} ms", x, y, x / 2, b[key][0][col], x > 0 and y <= x / 2


def scorecard(a, b):
    print()
    heading(
        "Resource and latency goals",
        "Baseline → candidate",
        "Target",
        "Candidate helper alone",
        "Outcome",
    )
    missed = 0
    for label, x, y, limit, helper, ok in targets(a, b):
        table(
            label,
            pair(x, y),
            f"{limit:.5f}",
            "—" if helper is None else f"{helper:.5f}",
            "Met" if ok else "Missed",
        )
        missed += int(not ok)
    print(
        "\nMB thresholds use decimal bytes. Helper timing here is inference alone. "
        "Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. "
        "These numerical tests do not certify hardware behavior or long-term memory stability."
    )
    return missed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="+", type=Path)
    parser.add_argument(
        "--require-manifest",
        action="store_true",
        help="reject logs predating exact source and fixture binding",
    )
    parser.add_argument(
        "--require-targets",
        action="store_true",
        help="return failure on any missed numerical goal against main",
    )
    args = parser.parse_args()
    names = None
    pairs = []
    for data in (d for filename in args.files for d in extract(filename.read_text())):
        versions, a, b = validate(data)
        require(
            not names or (names == versions and pairs[0][0]["audio_seconds"] == data["audio_seconds"]),
            "different comparison",
        )
        names = versions
        pairs.append((data, a, b))
    compare_manifests([row[0].get("manifest") for row in pairs])
    if args.require_targets or args.require_manifest:
        require(all("manifest" in r[0] for r in pairs), "missing release provenance")
    if args.require_targets:
        require(names[0] == "main", "targets require a pinned main baseline")
    variants = pairs[0][0].get("manifest", {}).get("variants", {})
    title = " → ".join(f"{n} {variants[n]}" if variants else n for n in names)
    print(f"# {title}\n")
    count = "One paired run" if len(pairs) == 1 else f"{len(pairs)} paired runs"
    print(
        f"{count} with 24 cold, 50 warm and one post-idle delivery per version. "
        "Each delivery passed byte, text, archive, clipboard and helper lifetime checks. "
        "A dash means that a ratio or counter is unavailable."
    )
    timings(pairs)
    missed = 0
    for i, run in enumerate(pairs, 1):
        print(f"\n## Measurement {i}")
        if "manifest" in run[0]:
            m = run[0]["manifest"]
            version_order = " then ".join(f"{name} `{m['sources'][name][:12]}`" for name in m["order"])
            print(
                "Mini popup set to close immediately." if m["close"] else "Mini popup with confirmation."
            )
            print(f"\n{version_order}. Synthetic PCM digest `{m['input']}`.")
        if names[0] == "main":
            missed += scorecard(*run[1:])
        usage(*run)
    print(
        "\nActive CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. "
        "The 95% ranges describe sensitivity to resampling matched trials on these hosts. "
        "Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. "
        "The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. "
        "The app and helper totals exclude the test receiver, which stands in for the destination application."
    )

    if args.require_targets and missed:
        raise SystemExit(f"{missed} numerical targets missed across {len(pairs)} measurements")


if __name__ == "__main__":
    main()
