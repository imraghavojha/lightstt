"""Validate a complete virtual microphone job. Print only aggregate numbers."""

import argparse
from collections import defaultdict
from pathlib import Path
from statistics import median

from report import COLUMNS, measurements, numbers, q, require


def audit(rows, count):
    require(count in (10, 720, 1500), "unknown plan")
    require(rows and rows[0][0] == "units" and rows[0][1]["columns"] == COLUMNS, "missing units")
    expected = [count, count * 4 // 5, count // 5, 1, 0]
    require(tuple(rows[-1]) == ("mic.totals", expected), "incomplete or failed job")
    groups = defaultdict(dict)
    events = []
    for label, record in rows[1:-1]:
        require(
            label
            in ("mic.bytes", "mic.cancel", "mic.take", "mic.driver", "mic.lifetime", "mic.interval"),
            "unexpected measurement or observed failure",
        )
        require(type(record) == list and record and type(record[0]) == int, "invalid event")
        i = record[0]
        require(0 < i <= count and i not in groups[label], "duplicate or unknown take")
        groups[label][i] = record
        if label in ("mic.cancel", "mic.take"):
            events.append(i)
    require(events == list(range(1, count + 1)), "missing or reordered outcomes")
    blocks = list(range(10, count + 1, 10))
    intervals = groups["mic.interval"]
    require(list(intervals) == blocks, "missing interval")
    lifetime = groups["mic.lifetime"]
    if lifetime or count == 1500:
        require(list(lifetime) == blocks, "missing lifetime counters")
    for _, app, helper in lifetime.values():
        for sample in [app, helper]:
            numbers(sample, 5)
            require(min(sample[:2]) > 0, "missing threads or descriptors")
    accepted = []
    lengths = set()
    for i in events:
        entry = groups["mic.cancel"].get(i)
        if i % 10 in (3, 6):
            require(
                entry == [i, len(accepted)]
                and i not in groups["mic.take"]
                and i not in groups["mic.bytes"],
                "cancellation mismatch",
            )
            continue
        require(entry is None, "missing delivery")
        accepted.append(i)
        _, frames, leading, trailing, exact = numbers(groups["mic.bytes"].get(i), 5)
        require(exact == 1 and leading + trailing < frames, "changed speech")
        lengths.add(frames - leading - trailing)
        take = groups["mic.take"][i]
        require(len(take) == 7, "missing take metrics")
        numbers(take[1:5], 4)
        for metrics in take[5:]:
            numbers(metrics, 9)
    require(len(lengths) == 1 and 16000 < min(lengths) < 80000, "unexpected speech length")
    require(set(blocks) <= groups["mic.driver"].keys() <= set(accepted), "missing driver evidence")
    for i, frames, flags, driver in groups["mic.driver"].values():
        require(
            frames == groups["mic.bytes"][i][1]
            and driver[0] == i
            and driver[1] > 0
            and driver[2] >= frames,
            "inconsistent driver count",
        )
        require(len(flags) == 2 and set(flags) <= {0, 1} and len(driver) == 5, "invalid clocks")
    previous = 0
    timings = []
    for block, (i, entries, size, elapsed, app, helper, observations) in enumerate(
        intervals.values(), 1
    ):
        require(entries == min(500, 8 * block) and size > 0, "history count or size")
        require(elapsed > previous and len(observations) == 8, "inconsistent interval")
        previous = elapsed
        for sample in (app, helper):
            numbers(sample, 9)
            require(sample[5] >= sample[4] > 0 and sample[6] > 0 and sample[0] > 0, "invalid usage")
        for n, observed in enumerate(observations):
            take = groups["mic.take"][accepted[8 * (block - 1) + n]]
            numbers(observed, 6)
            require(
                observed[:4] == take[1:5] and abs(observed[2] - observed[3] - observed[4]) < 0.001,
                "unmatched delivery or inference time",
            )
            timings.append(observed)
    return groups, timings


def trends(samples):
    # Compare non-overlapping windows entirely after the last Library slot filled.
    # Report the measured slope even when it does not trigger an alert.
    return median(
        (right - left) / (j - i)
        for i, left in enumerate(samples)
        for j, right in enumerate(samples)
        if i < j
    )


def increasing(values, threshold):
    if len(values) < 80:
        return False
    windows = [median(values[n : n + 10]) for n in range(len(values) - 80, len(values), 10)]
    return all(b - a >= threshold for a, b in zip(windows, windows[1:]))


def render(groups, timings):
    intervals = list(groups["mic.interval"].values())
    count = intervals[-1][0]
    print("# Virtual microphone endurance")
    print(
        f"\n{count} interactions over {intervals[-1][3] / 60000:.2f} app minutes. "
        f"{len(timings)} exact deliveries, {count - len(timings)} cancelled and one model worker. "
        "The independent reference pass runs after app quit."
    )
    driver = list(groups["mic.driver"].values())
    extra = [c[2] - f for _, f, _, c in driver if c[2] > f]
    print(
        f"\n{len(driver)} driver snapshots. {sum(any(r[2]) for r in driver)} app clock alerts, "
        f"{sum(r[3][3] for r in driver)} driver gaps. In {len(extra)} snapshots the driver "
        f"reported more frames than the app sealed (maximum {max(extra, default=0)}). "
        "Endpoint totals can differ during shutdown. All archived takes must still contain the entire "
        "known utterance with only zero padding."
    )
    print("\n| Stage in ms | First take | Warm p50 | Warm p95 |\n| --- | ---: | ---: | ---: |")
    for col, label in enumerate(
        [
            "Start to capture",
            "Shortcut to display",
            "Stop to display",
            "Inference",
            "Outside inference",
            "Capture stop",
        ]
    ):
        warm = [t[col] for t in timings[1:]]
        print(f"| {label} | {timings[0][col]:.3f} | {q(warm, 50):.3f} | {q(warm, 95):.3f} |")
    print(
        "\n| Window | History at end | App MiB | Helper MiB | Total MiB | Total RSS MiB |\n| --- | ---: | ---: | ---: | ---: | ---: |"
    )
    for n in range(0, len(intervals), 10):
        rows = intervals[n : n + 10]
        values = [median(r[4][4] for r in rows), median(r[5][4] for r in rows)]
        values.extend(median(r[4][idx] + r[5][idx] for r in rows) for idx in (4, 6))
        print(
            f"| {rows[0][0] - 9}–{rows[-1][0]} | {rows[-1][1]} | "
            + " | ".join(f"{v:.4f}" for v in values)
            + " |"
        )
    full = [r for r in intervals if r[1] == 500]
    if len(full) < 2:
        return []
    print(
        "\nThe table gives medians at ten-interaction checkpoints. The following trends use "
        f"{len(full)} checkpoints with a full history. Slopes are medians of pairwise changes per 100 interactions. "
        "A stable working set over one run cannot exclude smaller or slower leaks."
    )
    print(
        "\n| Counter | First | Last | Minimum | Maximum | Slope per 100 |\n| --- | ---: | ---: | ---: | ---: | ---: |"
    )
    flagged = []

    def row(label, values, threshold=None):
        print(
            f"| {label} | {values[0]:.4f} | {values[-1]:.4f} | {min(values):.4f} | {max(values):.4f} | {trends(values) * 10:.4f} |"
        )
        if threshold and increasing(values, threshold):
            flagged.append(label)

    for name, index in [("App", 4), ("Helper", 5)]:
        row(name + " footprint MiB", [r[index][4] for r in full], 0.01562)
        row(name + " RSS MiB", [r[index][6] for r in full], 0.01562)
        if groups["mic.lifetime"]:
            for j, label in enumerate(["open descriptors", "threads"]):
                row(name + " " + label, [groups["mic.lifetime"][r[0]][index - 3][j] for r in full], 1)
    row("Total footprint MiB", [r[4][4] + r[5][4] for r in full], 0.01562)
    row("Total RSS MiB", [r[4][6] + r[5][6] for r in full], 0.01562)
    if len(full) >= 80:
        print(
            "\nGrowth alert if all eight final 100-interaction window medians increase successively by "
            "at least one 16 KiB page or one handle. "
            + ("Triggered for " + ", ".join(flagged) + "." if flagged else "No alerts.")
        )
    return flagged


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--count", type=int, choices=(10, 720, 1500), required=True)
    args = parser.parse_args()
    if render(*audit(measurements(args.log.read_text()), args.count)):
        raise SystemExit("sustained growth detected")
