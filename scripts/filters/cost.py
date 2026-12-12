"""Two processes and one unlinked exchange. Verify bytes outside each timed interval."""

import contextlib, json, os, select, statistics, subprocess, sys, tempfile
from pathlib import Path

if sys.platform == "darwin":
    from resources import sample, report, delta
else:

    def report(name, v):
        print("LAB", name, json.dumps(v))

    def sample(pid):
        t = Path(f"/proc/{pid}/stat").read_text().split()
        memory = {
            x.split(":")[0]: int(x.split()[1]) / 1024
            for x in Path(f"/proc/{pid}/status").read_text().splitlines()
            if x.startswith("Vm")
        }
        return [
            (int(t[13]) + int(t[14])) * 1000 / os.sysconf("SC_CLK_TCK"),
            None,
            None,
            None,
            None,
            memory["VmHWM"],
            memory["VmRSS"],
        ]

    def delta(a, b):
        return [b[0] - a[0], *b[1:]]


def event(process, message=None):
    if message is not None:
        process.stdin.write(f"{message}\n".encode())
    assert select.select([process.stdout], [], [], 45)[0]
    return json.loads(process.stdout.readline())


@contextlib.contextmanager
def launch(mode, seconds, settings, n, path):
    fd = path.fileno()
    process = subprocess.Popen(
        ["./trial", mode, *map(str, (seconds, settings, n, fd))],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        bufsize=0,
        pass_fds=(fd,),
    )
    try:
        assert event(process) == ([0] if mode == "read" else [16000 * seconds + 119])
        yield process
        assert event(process, "proof") == [1]
        assert process.wait(timeout=5) == 0
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()


def run(mode, seconds, settings, count):
    with (
        tempfile.TemporaryFile(dir=".") as pcm,
        launch("read", seconds, settings, count, pcm) as engine,
        launch(mode, seconds, settings, count, pcm) as app,
    ):
        a, b = sample(app.pid), sample(engine.pid)
        transfer, load = [], []
        for i in range(count):
            length, t = event(app, "write")
            assert os.fstat(pcm.fileno()).st_size == length * 4
            received, r = event(engine, length)
            assert received == length and os.fstat(pcm.fileno()).st_size == 0
            transfer.append(t / 1e6)
            load.append(r / 1e6)
            if i == count - 1:
                appEnd, childEnd = sample(app.pid), sample(engine.pid)
            app.stdin.write(b"ack\n")
    report(
        "filter." + mode,
        [
            seconds,
            settings,
            count,
            length,
            statistics.median(transfer),
            statistics.median(load),
            delta(a, appEnd),
            delta(b, childEnd),
        ],
    )


for seconds, n in [(3, 24), (60, 6), (900, 1), (3600, 1)]:
    for settings in range(4):
        for name in ["copy", "stream", "stream", "copy"]:
            run(name, seconds, settings, n)
