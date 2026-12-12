# Appended after the definitions from the release test.
def stamps(app, offset):
    with app.log.open("rb") as log:
        log.seek(offset)
        return [
            (key.decode(), (int(user) + int(kernel)) / 1000)
            for key, user, kernel in re.findall(rb"CPU ([a-z0-9-]+) (\d+) (\d+)", log.read())
        ]


def split(app, key, first):
    start = app.log.stat().st_size
    before = sample(app.process.pid)[0]
    timing = app.take(key)
    after = sample(app.process.pid)[0]
    events = stamps(app, start)
    series = {}
    for event, value in events:
        series.setdefault(event, value)
    if first:
        report(app.name + ".order", [k for k, n in events])
        report(app.name + ".launch", stamps(app, 0)[:12])
    boundaries = [
        "recording-start-request",
        "panel-ordered-front",
        "fixture-source-start",
        "fixture-eof",
        "stop-enter",
        "inference-start",
        "inference-finished",
        "fixture-post",
        "text-inserted",
    ]
    points = [before] + [series[k] for k in boundaries] + [after]
    pieces = [round(y - x, 4) for x, y in zip(points, points[1:])]
    report(
        app.name + ".cpu." + key,
        [pieces, round(after - before, 4), timing, rounded(sample(app.process.pid))],
    )
    assert min(pieces) > -0.5


from receiver import Receiver

receiver = Receiver()
reference = independent("main")
assert reference == independent("candidate")
apps = {}
try:
    for name in names:
        app = App(name)
        apps[name] = app
        split(app, "short", True)
    plan = [
        "short",
        "brief",
        "medium",
        "brief",
        "short",
        "short",
        "long",
        "short",
        "brief",
        "medium",
    ] * 3
    for n, key in enumerate(plan):
        for name in names[:: 1 if n % 2 == 0 else -1]:
            split(apps[name], key, False)
    assert receiver.count == 62
    receiver.close()
    report("total", [receiver.count, 0])
finally:
    for app in apps.values():
        app.quit()
    if receiver.process.poll() is None:
        receiver.process.kill()
