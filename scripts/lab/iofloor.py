"""Cross-check discontinuities using two independent clients of one silent VM input.
The reference executable runs without the application as well as alongside it.
Neither process changes the device format, buffer length or volume.
"""

import json
import os
from pathlib import Path
import re
import select
import subprocess
import sys
import time

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")

if len(sys.argv) == 2:
    src = Path(sys.argv[1]) / "Sources/LightTTS"

    def patch(file, before, after):
        p = src / file
        text = p.read_text()
        assert text.count(before) == 1
        p.write_text(text.replace(before, after))

    hal = "Platform/macOS/Capture/HALInput.swift"
    patch(
        hal,
        "    func seal() -> Bool {",
        """    func reportClock() {
        guard case .device = source, format.sampleRate==48000,format.channelCount==2 else { exit(44) }
        let data = [render.calls, render.frames, render.invalid] + Array(render.events.prefix(render.used))
        print("LAB hardware",data)
        fflush(stdout)
    }
    func seal() -> Bool {""",
    )
    patch(
        hal,
        "    private var first = true",
        """    var calls = 0
    var frames = 0
    var invalid = 0
    var used = 0
    var events = [Int](repeating: 0, count: 512)
    private var deadline:Double?
    private var lastHost:UInt64 = 0
    private var lastFrames = 0
    private var first = true""",
    )
    patch(
        hal,
        "            let stamp = time.pointee",
        """            let stamp = time.pointee
            self.calls+=1
            self.frames+=Int(frames)
            if !stamp.mFlags.contains([.sampleTimeValid,.hostTimeValid]) || !stamp.mSampleTime.isFinite {
                invalid+=1
            } else if let deadline, abs(stamp.mSampleTime - deadline)>=1 {
                if used+4 <= events.count {
                    events[used] = Int(stamp.mHostTime)
                    events[used+1] = Int(stamp.mSampleTime-deadline)
                    events[used+2] = lastFrames
                    events[used+3] = Int(stamp.mHostTime &- lastHost)
                    used+=4
                } else { invalid+=1 }
            }
            deadline = stamp.mSampleTime+Double(frames)
            lastHost = stamp.mHostTime
            lastFrames = Int(frames)""",
    )
    patch(
        "AudioCapture.swift",
        "        InputCost.event(5, samples.count);",
        """        precondition(!broken && source != nil)
        source?.reportClock()
        InputCost.event(5, samples.count);""",
    )
    sys.exit(0)

from resources import delta, report, sample, timebase

env = dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled", PIN_INPUT="yes")
duration = 40


def read(child, timeout=12):
    assert select.select([child.stdout], [], [], timeout)[0], "no reply"
    data = child.stdout.readline()
    assert data, ("closed", child.poll())
    return data


def observe(family, data):
    count, frames, invalid, events = data
    assert invalid == 0 and frames > duration * 48000 * 0.98 and count > 100
    assert len(events) <= 128
    report(
        "clock." + family,
        [
            count,
            frames,
            len(events),
            sum(z[1] for z in events),
            [round(z[3] * timebase * 48000 / 1e9 - z[2] - z[1], 2) for z in events],
        ],
    )
    return events


def trial(mode, i):
    processes = {}
    try:

        def launch(key, *args):
            child = subprocess.Popen(
                args,
                env=env,
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                bufsize=0,
            )
            processes[key] = child
            return child

        if mode != "app":
            minimal = launch("control", "./floor")
            assert read(minimal) == b"observed\n"
        if mode != "control":
            app = launch(
                "app",
                sys.argv[1],
                "--ui-fixture",
                "-soundEffects",
                "Off",
                "-recordingSound",
                "None",
                "-increaseMicVolume",
                "NO",
                "-recordingWindow",
                "Mini",
            )
            for stage in (1, 2, 3):
                line = read(app, 25)
                while not line.startswith(b"LAB live "):
                    line = read(app, 25)
                assert line == f"LAB live {stage} 0\n".encode(), "app did not verify route"
            assert subprocess.run(["pgrep", "-P", str(app.pid)], capture_output=True).returncode == 1

        def snapshot():
            return {k: sample(v.pid) for k, v in processes.items()}

        before = snapshot()
        start = time.monotonic()
        time.sleep(duration)
        elapsed = time.monotonic() - start
        after = snapshot()
        assert duration - 0.02 <= elapsed <= duration + 0.5
        for key in reversed(processes):
            processes[key].stdin.write(b"T")
        if mode != "app":
            raw = json.loads(read(minimal))
            assert minimal.wait(timeout=5) == 0
            reference = observe("control", raw)
        if mode != "control":
            assert read(app) == b"LAB live 4 0\n"
            line = read(app)
            assert re.fullmatch(rb"LAB hardware \[[0-9, \-]+\]\n", line)
            row = json.loads(line.split(b" ", 2)[2])
            assert (len(row) - 3) % 4 == 0
            points = observe("app", row[:3] + [[row[n : n + 4] for n in range(3, len(row), 4)]])
            frames = read(app)
            assert re.fullmatch(rb"LAB live 5 [0-9]+\n", frames)
            assert abs(row[1] / 3 - int(frames.split()[-1])) <= 1
            for stage in (6, 7):
                assert read(app, 20) == f"LAB live {stage} 0\n".encode()
            assert app.wait(timeout=10) == 0
        if mode == "paired":
            matched = sum(
                any(abs(x[0] - y[0]) * timebase < 100000 and abs(x[1] - y[1]) <= 1 for y in reference)
                for x in points
            )
            report("clock.coincident", [i, len(points), len(reference), matched])
            if points and reference:
                # Host timestamps are never exported. Relative milliseconds only.
                report("clock.distance", [[x[1], y[1], round((x[0]-y[0])*timebase/1e6,3)] for x in points for y in reference])
        for key in processes:
            report(
                mode + "." + key, [i, round(elapsed, 3), delta(before[key], after[key], 60 / elapsed)]
            )
    finally:
        for child in processes.values():
            if child.poll() is None:
                child.kill()
                child.wait(timeout=10)


for i, mode in enumerate(
    ["control", "app", "paired", "paired", "app", "control", "paired", "paired", "control", "app"]
):
    report("control.begin", [i, mode])
    trial(mode, i)
report("clock.complete", [3, 3, 4])
