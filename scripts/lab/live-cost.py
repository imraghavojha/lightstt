"""Run the same AppController path against only silent hosted VM inputs."""

import json
import os
from pathlib import Path
import re
import selectors
import subprocess
import sys
import time
import tempfile

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) == 2:
    from live_instrument import install

    install(Path(sys.argv[1]))
    sys.exit()

from resources import sample, delta, rounded, report


def prop(name):
    return subprocess.run(["sysctl", "-n", name], capture_output=True).stdout.strip()


assert prop("hw.model").startswith(b"VirtualMac") or prop("kern.hv_vmm_present") == b"1"
env = dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled")
sustained = os.getenv("LAB_SUSTAINED") == "yes"
if sustained:
    fixture = Path(os.environ["RUNNER_TEMP"]) / "utterance/signal.pcm"
    assert 50 * 64000 < fixture.stat().st_size <= 56 * 64000
    env["SUSTAINED_PCM"] = str(fixture)
failures = []
audit = os.getenv("SOURCE_AUDIT") == "1"
plan = ["candidate"] * 12 if audit else ["main", "candidate", "candidate", "main"] * 2
for i, name in enumerate(plan):
    source = []
    if audit and i % 4 in (1, 2):
        env["TEST_UNIT"] = "1"
    else:
        env.pop("TEST_UNIT", None)
    env["PIN_INPUT"] = "yes" if sustained or i < 4 else "no"
    proof = []
    errors = tempfile.TemporaryFile()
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
            "-recordingWindow",
            "Mini",
        ],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=errors,
        bufsize=0,
        env=env,
    )
    try:
        marks, counters = {}, {}
        with selectors.DefaultSelector() as selector:
            selector.register(p.stdout, selectors.EVENT_READ)
            for n in range(1, 8):
                deadline = time.monotonic() + (70 if n == 4 else 20)
                while True:
                    assert selector.select(max(0, deadline - time.monotonic())), ("timeout", name, n)
                    line = p.stdout.readline()
                    assert line, ("early exit", name, n, p.poll())
                    if re.fullmatch(rb"LAB sustained \[[-0-9, ]+\]\n", line):
                        proof.append(json.loads(line.split(b" ", 2)[2]))
                    if re.fullmatch(rb"LAB source \[[-0-9, ]+\]\n", line):
                        source.append(json.loads(line.split(b" ", 2)[2]))
                    if re.fullmatch(rb"LAB live [1-7] [0-9]+\n", line):
                        break
                stage, frames = map(int, line.split()[2:4])
                assert stage == n, ("unexpected state", name, n, stage)
                marks[n], counters[n] = time.monotonic(), sample(p.pid)
                if n in (1, 3, 4):
                    assert (
                        subprocess.run(["pgrep", "-P", str(p.pid)], capture_output=True).returncode == 1
                    )
                if n == 2:
                    aggregate = frames
                    assert not aggregate or (i >= 4 and name == "main")
                if n == 3:
                    time.sleep(max(0, marks[n] + 60 - time.monotonic()))
                    p.stdin.write(bytes([84]))
                if n == 5:
                    received = frames
        assert p.wait(timeout=8) == 0
        if audit:
            driver = json.loads(subprocess.check_output(["./counters"], timeout=10))
            assert len(driver) == 5 and all(type(x) == int for x in driver)
            report("source.read", [i, source, driver, proof])
            assert len(source) == 1 and len(source[0]) == 17
            exact = source[0]
            assert exact[0] == int("TEST_UNIT" not in env) and exact[2] == received
            assert exact[10] == 1, "raw packets did not equal captured PCM"
        elapsed = marks[4] - marks[3]
        report("live.interval", [i, round(elapsed, 4), received])
        assert 59.95 <= elapsed <= 61, (elapsed, received)
        assert abs(received / 16000 - elapsed) < 0.35, ("missing frames", name, received)
        report(
            "live." + name,
            dict(
                run=i,
                pin=sustained or i < 4,
                aggregate=aggregate,
                frames=received,
                seconds=round(elapsed, 3),
                initial=rounded(counters[1]),
                opening=delta(counters[1], counters[3]),
                opening_ms=round(1000 * (marks[3] - marks[1]), 3),
                active=delta(counters[3], counters[4], 60 / elapsed),
                stopping=delta(counters[4], counters[6]),
                stopped=delta(counters[6], counters[7]),
                whole=delta(counters[1], counters[7]),
            ),
        )
        if sustained:
            report("sustained." + name, [i, proof])
            assert len(proof) == 1 and len(proof[0]) == 5
            assert proof[0][0] == received and proof[0][1] * 4 == fixture.stat().st_size
            assert proof[0][4] == 1, "captured PCM differed"
    except (AssertionError, BrokenPipeError, subprocess.TimeoutExpired):
        if not sustained:
            raise
        errors.seek(0)
        # Only line numbers of assertions in this measurement source can
        # leave the process. Native stack text can contain other content.
        lines = re.findall(rb"InputCost\.swift:([0-9]{1,4})", errors.read(64000))
        report(
            "sustained.fault",
            [
                i,
                len(marks),
                p.poll(),
                received if 5 in marks else -1,
                proof,
                [int(x) for x in lines[:2]],
            ],
        )
        if 4 in marks:
            elapsed = marks[4] - marks[3]
            report(
                "sustained.beforeFault",
                [i, round(1000 * elapsed), delta(counters[3], counters[4], 60 / elapsed)],
            )
        failures.append(i)
    finally:
        errors.close()
        if p.poll() is None:
            p.kill()
            p.wait()

assert not failures, failures
