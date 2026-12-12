"""Same app, default and twin vs two parent allocator options. Child policy fixed."""

import os
from collections import defaultdict


def experiment(App, reports, summary, reference, elapsed, charges):
    names = ["control", "compact", "twin", "uncached"]
    # A counterbalanced Latin rectangle across 28 blocks, including reversal.
    order = [0, 1, 3, 2]
    assert "MallocSpaceEfficient" not in os.environ and "MallocLargeCache" not in os.environ
    results = defaultdict(list)
    current = {}
    for index in range(28):
        row = [names[(i + index) % 4] for i in order]
        if index // 4 % 2:
            row.reverse()
        for mode in row:
            os.environ["PARENT_MODE"] = mode
            app = App("candidate")
            timing = app.take()
            total = app.sample()
            states = [k for k, _ in app.trace() if k.startswith(("parent-", "heap-"))]
            kind = mode if mode in ("compact", "uncached") else "stock"
            assert states == ["parent-" + kind, "heap-uncached"], states
            metrics = timing + [r[0] for r in total] + [r[4] for r in total] + [r[6] for r in total]
            results["cold." + mode].append(metrics)
            if index == 0:
                reports("policy." + mode, states)
            reports("delivery." + mode, [index] + metrics)
            if index == 27:
                current[mode] = app
            else:
                app.quit()
    for mode in names:
        reports("cold." + mode, summary(results["cold." + mode]))
    initial = {n: app.sample() for n, app in current.items()}
    plan = ["brief", "short", "medium", "short", "brief", "short", "short"] * 6
    plan[10] = plan[21] = plan[38] = "long"
    for index, clip in enumerate(plan):
        row = [names[(i + index) % 4] for i in order]
        if index // 4 % 2:
            row.reverse()
        for mode in row:
            app = current[mode]
            begin = app.sample()
            timing = app.take(clip)
            end = app.sample()
            m = charges(begin, end)
            metrics = timing + [r[0] for r in m] + [r[1] for r in m] + [r[2] for r in m]
            results["warm." + mode].append(metrics)
            reports("warmdelivery." + mode, [index] + metrics + [m])
    duration = sum(elapsed[k] for k in plan)
    reports("input", duration)
    for mode, app in current.items():
        assert app.counter == 1 + len(plan)
        assert [key for key, t in app.trace()].count("model-load-start") == 1
        reports("warm." + mode, summary(results["warm." + mode]))
        reports("usage." + mode, charges(initial[mode], app.sample(), 60 / duration))
    for app in current.values():
        app.quit()
    return (len(plan) + 28) * len(names)
