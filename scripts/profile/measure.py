"""Profile app CPU in real silent virtual capture with synthetic display variants."""

import json, os, re, selectors, subprocess, sys, time
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) == 2:
    base = Path(sys.argv[1]) / "Sources/LightTTS"

    def edit(file, old, new):
        path = base / file
        data = path.read_text()
        assert data.count(old) == 1
        path.write_text(data.replace(old, new))

    edit(
        "InputCost.swift",
        "enum InputCost {",
        """@_silgen_name("roles") func roles(_ stage:Int32)
@_silgen_name("markCallback") func markCallback()
enum InputCost {""",
    )
    edit(
        "InputCost.swift",
        "        event(3)",
        """        try! await Task.sleep(nanoseconds:650_000_000)
        roles(1)
        event(3)""",
    )
    edit(
        "InputCost.swift",
        "        event(4)",
        """        roles(2)
        event(4)""",
    )
    edit(
        "Platform/macOS/Capture/HALInput.swift",
        "        var publish = false",
        "        markCallback()\n        var publish = false",
    )
    edit(
        "AudioCapture.swift",
        "    private var broken = false",
        """    private var broken = false
    private let mode = ProcessInfo.processInfo.environment["METER_TEST"]
    private var packets = 0
    private var posted = 0
    private var nonzero = 0""",
    )
    edit(
        "AudioCapture.swift",
        "        } else if let level { onLevel(level) }",
        """        } else if let level {
            packets += 1
            if level != 0 { nonzero += 1 }
            if mode=="batch" && level==0 && packets % 4 != 1 { return }
            posted += 1
            let value=mode=="changing" ? Float(0.47+sin(Double(packets)*0.29)*0.41) : level
            onLevel(value)
        }""",
    )
    edit(
        "AudioCapture.swift",
        "        InputCost.event(5, samples.count);",
        """        print("LAB packets",[packets,posted,nonzero])
        InputCost.event(5, samples.count);""",
    )
    sys.exit(0)

from resources import sample, rounded, delta, report

assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
plan = ["flat", "batch", "changing", "changing", "flat", "batch"]
for i, name in enumerate(plan + plan[::-1]):
    env = dict(os.environ, METER_TEST=name, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled")
    cmd = [
        "./measure",
        "--ui-fixture",
        "-soundEffects",
        "Off",
        "-recordingSound",
        "None",
        "-increaseMicVolume",
        "NO",
        "-recordingWindow",
        "Mini",
    ]
    with subprocess.Popen(
        cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, env=env
    ) as p:
        try:
            marks, counters = {}, {}
            info = []
            packets = []
            with selectors.DefaultSelector() as sel:
                sel.register(p.stdout, selectors.EVENT_READ)
                for stage in range(1, 8):
                    deadline = time.monotonic() + 50
                    while sel.select(max(0, deadline - time.monotonic())):
                        line = p.stdout.readline()
                        assert line, ("premature exit", p.poll(), stage)
                        if re.fullmatch(rb"LAB (roles|packets) \[[0-9, ]+\]\n", line):
                            (info if b"roles" in line else packets).append(
                                json.loads(line.split(b" ", 2)[-1])
                            )
                        if re.fullmatch(rb"LAB live [1-7] [0-9]+\n", line):
                            break
                    else:
                        raise ValueError("incomplete")
                    actual, frames = map(int, line.split()[2:])
                    assert actual == stage
                    marks[stage], counters[stage] = time.monotonic(), sample(p.pid)
                    if stage == 3:
                        assert (
                            subprocess.run(["pgrep", "-P", str(p.pid)], capture_output=True).returncode
                            == 1
                        )
                        time.sleep(max(0, marks[stage] + 30 - time.monotonic()))
                        p.stdin.write(b"T")
                    if stage == 5:
                        received = frames
            assert p.wait(timeout=12) == 0
            duration = marks[4] - marks[3]
            assert 29.99 < duration < 31 and abs(received / 16000 - (marks[4] - marks[2])) < 0.35
            assert [r[0] for r in info] == [1, 2] and len(packets) == 1
            counted, posted, nonzero = packets[0]
            assert (
                counted > 300
                and nonzero == 0
                and (counted == posted if name != "batch" else posted == (counted + 3) // 4)
            )
            total = delta(counters[3], counters[4], 60 / duration)
            split = [(b - a) * 0.001 * 60 / duration for a, b in zip(info[0][1:3], info[1][1:3])]
            report(
                "roles." + name,
                dict(
                    round=i,
                    time=duration,
                    samples=received,
                    packets=packets[0],
                    raw=info,
                    total=total,
                    cpu=rounded(split + [total[0] - sum(split)]),
                ),
            )
        finally:
            if p.poll() is None:
                p.kill()
