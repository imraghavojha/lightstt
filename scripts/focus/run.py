import os, subprocess
from receiver import Receiver
from resources import sample, rounded, delta, timebase, report

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
sink = Receiver()
sources = {}
try:
    for item in ["paired", "combined", "guard", "control"]:
        source = object.__new__(Receiver)
        source.process = subprocess.Popen(
            ["./" + item, str(sink.pid)],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            bufsize=0,
        )
        source.pid = source.expect("online")
        assert source.pid == source.process.pid
        sources[item] = source
    labels = list(sources)
    for i in range(72):
        text = (
            ["Short phrase.", "A test\n👋 é.\n" * 3, "last character " + ("x" * 580) + "🧑‍💻"][i % 3]
            + str(i)
        ).encode()
        order = labels[(i // 3) % 4 :] + labels[: (i // 3) % 4]
        if (i // 12) % 2:
            order = order[::-1]
        for label in order:
            source = sources[label]
            sink.prepare(text)
            sink.arm()
            before = sample(source.pid)
            source.process.stdin.write(b"P")
            visible = sink.expect("visible")
            assert sink.expect("restored", b"C") == sink.count
            a, b, c, d = [source.expect(k) for k in ("start", "focus", "post", "observed")]
            after = sample(source.pid)
            assert a <= b <= c <= d and visible > b
            report(
                "paste." + label,
                [
                    i,
                    rounded(
                        [x * timebase / 1e6 for x in [b - a, c - b, visible - b, visible - a, d - c]]
                    ),
                    delta(before, after),
                ],
            )
    for source in sources.values():
        source.close()
    sink.close()
    report("paste.total", [sink.count, 0])
finally:
    for p in list(sources.values()) + [sink]:
        if p.process.poll() is None:
            p.process.kill()
            p.process.wait()
