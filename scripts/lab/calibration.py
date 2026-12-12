"""Positive controls for the process counters, run before starting either app."""

import ctypes
import math
import statistics

# Integer nanoseconds. Never subtract these costs from app measurements.
TARGETS = (0, 10_000, 100_000, 1_000_000) * 16 + (100_000_000,)


def measure(probe):
    sample = probe.counter_control
    sample.argtypes = [ctypes.c_uint64, ctypes.POINTER(ctypes.c_uint64)]
    sample.restype = ctypes.c_int
    rows = []
    for ns in TARGETS:
        result = (ctypes.c_uint64 * 6)()
        if sample(ns, result) != 0:
            raise RuntimeError("unavailable rusage control")
        rows.append([ns, *result])
    return rows


def check(rows, unit):
    if type(unit) not in (int, float) or not math.isfinite(unit) or unit <= 0:
        raise ValueError("invalid CPU counter unit")
    if type(rows) is not list or len(rows) != len(TARGETS):
        raise ValueError("missing counter controls")
    for expected, row in zip(TARGETS, rows):
        if (
            type(row) is not list
            or len(row) != 7
            or any(type(n) is not int or n < 0 or n > 2**63 - 1 for n in row)
            or row[0] != expected
            or row[1] < expected
            or (expected == 0 and row[1] != 0)
        ):
            raise ValueError("invalid counter control")
    _, elapsed, ticks, *_ = rows[-1]
    if abs(ticks * unit / elapsed - 1) > 0.08:
        raise ValueError("CPU counter failed positive control")
    # A burst at each scale must be distinguishable on this runner.
    medians = [statistics.median(x[2] for x in rows if x[0] == n) for n in TARGETS[:4]]
    if not all(a < b for a, b in zip(medians, medians[1:])):
        raise ValueError("CPU controls unresolved at 10 microseconds")


def describe(rows, unit):
    check(rows, unit)
    base = [x[2] * unit / 1000 for x in rows if x[0] == 0]
    signal = [x[2] * unit / 1000 for x in rows if x[0] == 10_000]
    _, elapsed, ticks, nj, billed, instructions, cycles = rows[-1]
    return (
        f"Observer self-read bracket min / median / max {min(base):.3f} / "
        f"{statistics.median(base):.3f} / {max(base):.3f} µs over {len(base)} samples. "
        f"Median at 10 µs requested work {statistics.median(signal):.3f} µs. "
        f"Process clock {elapsed / 1e6:.3f} ms vs task counter {ticks * unit / 1e6:.3f} ms. "
        f"During that control the OS returned {nj} nJ, {billed} billed units, "
        f"{instructions} instructions and {cycles} cycles. "
        "A zero energy counter under load gives no evidence of energy savings."
    )


if __name__ == "__main__":
    from resources import probe, cpu_unit, report

    controls = measure(probe)
    print(describe(controls, cpu_unit))
    report("calibration", controls)
