"""Pair target-verified text insertion with independent CPU readings for the two publisher processes."""

import subprocess

from receiver import Receiver
from resources import report, summary, sample, delta, timebase


def start(arm, target):
    peer = object.__new__(Receiver)
    peer.process = subprocess.Popen(
        ["./" + arm, str(target)],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    )
    peer.pid = peer.expect("online")
    assert peer.pid == peer.process.pid
    return peer


receiver = Receiver()
arms = ["control", "trial"]
scores = {arm: [] for arm in arms}
text = [
    "A short sentence.",
    "Input café 🎙️ 🇮🇳 👋 終わり",
    "a line\nnext line\nend",
    "Many words. " * 10 + "done",
]
apps = {}
observations = 0
try:
    for arm in arms:
        apps[arm] = start(arm, receiver.pid)
    for n in range(52):
        for arm in arms[:: 1 if (n % 8) in [0, 2, 5, 7] else -1]:
            app = apps[arm]
            receiver.prepare(text[n % len(text)].encode())
            receiver.arm()
            initial = sample(app.pid)
            app.process.stdin.write(b"P")
            visible = receiver.expect("visible")
            at_display = sample(app.pid)
            began, ready, post, confirm, seen = [
                app.expect(s) for s in ["began", "prepared", "published", "confirmed", "observed"]
            ]
            last = sample(app.pid)
            assert receiver.expect("restored", b"C") == receiver.count
            assert began <= ready <= post < confirm and visible > ready
            observations += seen
            costs = delta(initial, last)
            after = delta(at_display, last)
            timing = [
                round((b - a) * timebase / 1e6, 4)
                for a, b in [
                    (began, ready),
                    (ready, post),
                    (ready, visible),
                    (began, visible),
                    (post, confirm),
                ]
            ]
            row = timing + costs[:3] + costs[4:7] + after[:3] + [seen]
            report("insert." + arm, [n] + row)
            if n >= 4:
                scores[arm].append(row)
    for arm in arms:
        report("insert.summary." + arm, summary(scores[arm]))
        apps[arm].close()
    receiver.close()
    assert observations == 104
    assert receiver.count == 104 and all(
        len(v) == 48 and all(row[-1] == 1 for row in v) for v in scores.values()
    )
    report("insert.total", [receiver.count, 0])
finally:
    for peer in [receiver, *apps.values()]:
        if peer.process.poll() is None:
            peer.process.kill()
            peer.process.wait()
