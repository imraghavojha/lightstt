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
    private var packets = 0
    private var blocks = 0
    private var nonzero = 0
    private var ioCPU = UInt64(0)
    private var audioCPU = UInt64(0)
    private func tick()->UInt64 { clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) }""",
    )
    edit(
        "AudioCapture.swift",
        "        if monitor?.valid(source) == false {",
        """        let begin = tick()
        defer { ioCPU += tick() - begin }
        if monitor?.valid(source) == false {""",
    )
    edit(
        "AudioCapture.swift",
        "        let level = drainBuffers()",
        """        let now = tick()
        let level = drainBuffers()
        audioCPU += tick() - now
        if let level { packets += 1; if level > 0 { nonzero += 1 } }""",
    )
    edit(
        "AudioCapture.swift",
        "        source.drain { buffer in",
        "        source.drain { buffer in\n            blocks += 1",
    )
    edit(
        "AudioCapture.swift",
        "        InputCost.event(5, samples.count);",
        """        print("LAB packets", [packets,blocks,nonzero,Int(ioCPU),Int(audioCPU)])
        InputCost.event(5, samples.count);""",
    )
    sys.exit()

from resources import sample, rounded, delta, report

assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
fixture = Path(os.environ["RUNNER_TEMP"]) / "utterance/signal.pcm"
assert 50 * 64000 < fixture.stat().st_size <= 56 * 64000
errors = []
for i, name in enumerate(
    ["speech", "silence", "silence", "speech", "silence", "speech", "speech", "silence"]
):
    env = dict(os.environ, PIN_INPUT="yes", VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled")
    if name == "speech":
        env["SUSTAINED_PCM"] = str(fixture)
    p = subprocess.Popen(
        [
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
        ],
        env=env,
        bufsize=0,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )
    try:
        marks, usage = {}, {}
        info = {"roles": [], "sustained": [], "packets": []}
        with selectors.DefaultSelector() as selector:
            selector.register(p.stdout, selectors.EVENT_READ)
            for stage in range(1, 8):
                deadline = time.monotonic() + (70 if stage == 4 else 20)
                while True:
                    assert selector.select(max(0, deadline - time.monotonic()))
                    line = p.stdout.readline()
                    assert line, (stage, p.poll())
                    if re.fullmatch(rb"LAB (roles|sustained|packets) \[[-0-9, ]+\]\n", line):
                        _, key, raw = line.split(b" ", 2)
                        info[key.decode()].append(json.loads(raw))
                    if re.fullmatch(rb"LAB live [1-7] [0-9]+\n", line):
                        break
                actual, frames = map(int, line.split()[2:])
                assert actual == stage
                marks[stage], usage[stage] = time.monotonic(), sample(p.pid)
                if stage == 3:
                    assert (
                        subprocess.run(["pgrep", "-P", str(p.pid)], capture_output=True).returncode == 1
                    )
                    time.sleep(max(0, marks[stage] + 60 - time.monotonic()))
                    p.stdin.write(b"T")
                if stage == 5:
                    received = frames
        assert p.wait(timeout=12) == 0
        duration = marks[4] - marks[3]
        assert 59.95 <= duration <= 61 and abs(received / 16000 - (marks[4] - marks[2])) < 0.35
        roles = info["roles"]
        assert [r[0] for r in roles] == [1, 2] and len(info["packets"]) == 1
        packets, blocks, nonzero, io, audio = info["packets"][0]
        assert packets > 550 and blocks >= packets and io >= audio > 0
        scale = 60 / duration
        total = delta(usage[3], usage[4], scale)
        main, render = [(b - a) * 0.001 * scale for a, b in zip(roles[0][1:3], roles[1][1:3])]
        residual = total[0] - main - render
        report(
            "profile." + name,
            dict(
                run=i,
                seconds=duration,
                frames=received,
                info=info,
                total=total,
                cpu=rounded([main, render, residual, io / 1e6, audio / 1e6]),
            ),
        )
        if name == "speech":
            assert nonzero > 300 and len(info["sustained"]) == 1
            proof = info["sustained"][0]
            assert proof[0] == received and proof[1] * 4 == fixture.stat().st_size and proof[4] == 1
        else:
            assert nonzero == 0 and not info["sustained"]
    except (AssertionError, BrokenPipeError, subprocess.TimeoutExpired):
        report("profile.failure", [i, len(marks), p.poll()])
        errors.append(i)
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()
assert not errors, errors
