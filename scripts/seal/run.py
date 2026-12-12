import os, subprocess, select, re, time
from resources import sample, delta, report

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"


def expect(p, n):
    while True:
        assert select.select([p.stdout], [], [], 10)[0], ("timeout", n)
        line = p.stdout.readline()
        assert line, ("exit", p.poll(), n)
        if re.fullmatch(rb"POINT \d+( \d+)+\n", line):
            stage, *row = map(int, line.split()[1:])
            assert stage == n
            return row


def ms(t):
    return round(t / 1e6, 3)


faults = 0
for run, name in enumerate(["main", "control", "trial", "trial", "control", "main"]):
    p = subprocess.Popen(
        [
            "./" + name,
            "--ui-fixture",
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
        ],
        env=dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled"),
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    )
    try:
        assert expect(p, 0) == [1]
        for i in range(18):
            device = (5 + i * 5) % 6
            duration = 4.1 if device == 5 else 1.3
            time.sleep(0.32)
            a = sample(p.pid)
            p.stdin.write((str(device) + "\n").encode())
            (start,) = expect(p, 1)
            opened, exact = expect(p, 2)
            b = sample(p.pid)
            time.sleep(duration)
            c = sample(p.pid)
            p.stdin.write(b"S\n")
            stop, end, frames, nonzero, levels, first, clock, *signature = expect(p, 3)
            d = sample(p.pid)
            signal = int(signature[-1] if signature else nonzero > 7000)
            report(
                "stop." + name,
                [
                    run,
                    i,
                    device,
                    exact,
                    signal,
                    frames,
                    nonzero,
                    levels,
                    ms(opened - start),
                    ms(first - start) if first else None,
                    ms(stop - opened),
                    ms(end - stop),
                    delta(a, b),
                    delta(b, c, 60 / duration),
                    delta(c, d),
                    clock,
                    signature,
                ],
            )
            if name != "main":
                faults += int(
                    not (exact and signal and abs(frames / 16000 - duration) < 0.21 and levels)
                )
        p.stdin.close()
        assert p.wait(timeout=8) == 0
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()
report("stop.complete", [108, faults])
assert faults == 0
