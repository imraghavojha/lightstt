# Appended to the release process driver in the temporary tree.
from receiver import Receiver


def use_windows(app, baseline):
    t0 = time.monotonic()
    for seconds in (0.01, 0.03, 0.06, 0.12, 0.25, 0.45, 0.62, 0.75, 0.81, 0.90, 1.1, 1.4, 2, 3):
        time.sleep(max(0, t0 + seconds - time.monotonic()))
        app.costs.append(
            [
                int((time.monotonic() - t0) * 1000),
                *[delta(row, now)[:3] for row, now in zip(baseline, app.sample())],
            ]
        )


def split(app, key, n):
    start = app.log.stat().st_size
    before = [sample(app.process.pid), [0] * 9] if app.helper is None else app.sample()
    timing = app.take(key, start_idle=True)
    app.external.join()
    after = app.sample()
    assert len(app.costs) == 14
    with app.log.open("rb") as source:
        source.seek(start)
        log = source.read()
    events = [
        (k.decode(), int(tick), int(u) + int(s))
        for k, tick, u, s in re.findall(rb"CPU ([a-z0-9-]+) (\d+) (\d+) (\d+)", log)
    ]
    cpu = dict((k, (t, c)) for k, t, c in events)
    assert all(
        k in cpu
        for k in (
            "save-begin",
            "save-end",
            "restore-begin",
            "restore-end",
            "fixture-post",
            "text-inserted",
        )
    ), list(cpu)
    visible = app.display_tick
    stamped = [
        [
            k,
            round((tick - visible) * timebase / 1e6, 3),
            round((value - cpu["fixture-post"][1]) / 1000, 4),
        ]
        for k, tick, value in events
        if tick >= cpu["fixture-post"][0]
    ]
    subset = ["save-begin", "save-end", "restore-begin", "restore-end"]
    ranges = [round((cpu[y][1] - cpu[x][1]) / 1000, 4) for x, y in zip(subset[::2], subset[1::2])]
    charge = usage(before, after)
    extra = usage(app.visible_start[1], after)
    report(app.name + ".cleanup." + key, [n, timing, stamped, ranges, charge, extra, app.costs])
    assert app.process.poll() is None and app.history_matches(key)
    assert children(app.process.pid) == [app.helper]


receiver = Receiver()
reference = independent("main")
assert reference == independent("candidate")
apps = {}
try:
    for name in names:
        apps[name] = App(name)
        split(apps[name], "short", 0)
    plan = ["short", "brief", "short", "medium", "brief", "short", "long", "short", "brief", "short"] * 2
    for i, key in enumerate(plan, 1):
        for name in rotate(i):
            split(apps[name], key, i)
    assert receiver.count == 42
    receiver.close()
    report("cleanup.total", [receiver.count, 0])
finally:
    for app in apps.values():
        app.quit()
    if receiver.process.poll() is None:
        receiver.process.kill()
