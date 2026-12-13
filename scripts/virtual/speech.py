"""Hosted-only production process exercising a generated input stream, never an output device."""

from pathlib import Path
import array, ctypes, json, os, re, select, subprocess, time

from resources import probe, delta, report, rounded, sample, timebase
from receiver import Receiver

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
assert not any(key.startswith("LIGHTTTS_TEST_") for key in os.environ)
launch = Path("ready")
app = Path("LightTTS.app/Contents")
trace = Path("local.log")
history = Path("history/history.json")
control = Path("signal.pcm").read_bytes()
assert len(control) % 4 == 0
children = set()
blocks = {"yes": 72, "extended": 150, None: 1}[os.getenv("LIGHTTTS_SOAK")]
limit = 500
progress = 0
heap_audit = os.getenv("SOAK_HEAP") == "1"
packet_audit = os.getenv("SOAK_SOURCE") == "1"
unmatched = []
verified_packets = 0
paired = os.getenv("PACKET_PAIR") == "1"
between = [[], []]
assert not paired or packet_audit


def verify_packets(offset, index, frames, noisy, entry):
    global verified_packets
    with trace.open("rb") as stream:
        stream.seek(offset)
        lines = re.findall(rb"^PACKET (\[[-0-9, ]+\])$", stream.read(), re.M)
    assert len(lines) == 1, "missing or duplicate callback report"
    row = json.loads(lines[0])
    assert len(row) == 23 and all(type(n) is int for n in row)
    if noisy or row[6] or row[10] != 1 or index % 10 == 0:
        # Separate from release counters. Only synthetic streams are in scope.
        print("PACKET receipt", json.dumps([index, row]), flush=True)
    requested = int(not paired or (index - 1) % 4 in (0, 3))
    assert row[0] == requested, "unexpected backend"
    assert row[9] in range(4)
    assert entry.get("inputGapMinimumMS") == [None, 10, 100, 1000][row[9]], "lost gap warning"
    assert row[18] >= row[17] >= 0 and row[19] > 0
    between[requested].append(row)
    assert row[1] > 0 and row[2] == frames and row[3] > 0 and row[10] == 1, (
        "raw-to-sealed wave mismatch",
        index,
    )
    verified_packets += row[1]


def lifetime(pid):
    counts = (ctypes.c_uint64 * 5)()
    assert probe.lifetime(pid, counts) == 0 and min(counts[:2]) > 0
    return list(counts)


def stages(offset):
    with trace.open("rb") as file:
        file.seek(offset)
        return {
            k.decode(): int(t)
            for k, t in re.findall(rb"LightTTS trace: ([a-z-]+) mach=(\d+)", file.read())
        }


def wait(predicate, stage, timeout=22):
    end = time.monotonic() + timeout
    while not predicate():
        assert client.poll() is None and time.monotonic() < end, ("timeout/exit", stage)
        time.sleep(0.015)


def entries():
    return json.loads(history.read_bytes()) if history.exists() else []


def timed(a, b):
    return round((b - a) * timebase / 1e6, 3)


def owned():
    q = subprocess.run(["pgrep", "-P", str(client.pid)], capture_output=True)
    assert q.returncode in (0, 1)
    return {int(x) for x in q.stdout.splitlines()}


def driver():
    result = subprocess.run(["./driver-report"], capture_output=True, timeout=10)
    assert result.returncode == 0
    row = json.loads(result.stdout)
    assert len(row) == 5 and all(type(n) is int for n in row) and min(row[:3]) > 0
    return row


def discrepancy(samples, expected, lead):
    # Localize one missing, substituted, inserted or zero-filled region.
    # The only input to this function is a known synthetic HAL stream.
    n = len(expected)
    offset = max(lead, 0)
    start = next(
        (i for i, x in enumerate(expected) if offset + i >= len(samples) or samples[offset + i] != x), n
    )
    last = next((i for i in reversed(range(n)) if expected[i] != 0), 0)
    end = next((i for i in reversed(range(len(samples))) if samples[i] != 0), 0)
    shift = end - last - offset
    suffix = 0
    while suffix < last and suffix < end and expected[last - suffix] == samples[end - suffix]:
        suffix += 1
    zero = 0
    while offset + start + zero < len(samples) and samples[offset + start + zero] == 0:
        zero += 1
    return [start, last - suffix, shift, zero]


def exercise(receiver):
    global progress
    saved = []
    expected = 0
    observed = []
    listed = []
    timings = []
    started = time.monotonic()
    for round, kind in enumerate(
        ["toggle", "hold", "cancel", "hold", "toggle", "cancel", "toggle", "hold", "toggle", "hold"]
        * blocks,
        1,
    ):
        progress = trace.stat().st_size
        assert receiver.expect("ready", b"P") == round
        before = sample(client.pid)
        offset = progress
        t0 = receiver.expect("event", b"H" if kind == "hold" else b"T")
        wait(lambda: "capture-started" in stages(offset), "capture")
        time.sleep(0.63 if kind == "cancel" else len(control) / 64000 + 0.92)
        (worker,) = owned()
        children.add(worker)
        assert len(children) == 1, "worker replaced or duplicated"
        t1 = receiver.expect("event", {"hold": b"U", "toggle": b"T", "cancel": b"X"}[kind])
        if kind == "cancel":
            time.sleep(1.4)
            assert receiver.expect("restored", b"D") == round
            assert entries() == listed and not Path(f"receipt-{round}.bin").exists()
            checks = stages(offset)
            assert "helper-inference-start" not in checks and "paste-start" not in checks
            report("mic.cancel", [round, expected])
            continue
        seen = receiver.expect("visible")
        assert receiver.expect("restored", b"C") == round
        expected += 1

        def updated():
            items = entries()
            return bool(items) and (not listed or items[0]["id"] != listed[0]["id"])

        wait(updated, "archive")
        items = entries()
        assert len(items) == min(expected, limit) == len({item["id"] for item in items})
        entry = items[0]
        assert items[1:] == listed[: limit - 1], "other history rows changed"
        assert entry["id"] not in observed, "reused history identifier"
        observed.append(entry["id"])
        listed = items
        text = Path(f"receipt-{round}.bin").read_bytes()
        assert text and text == entry["text"].encode() and entry["waveform"], "history mismatch"
        assert entry["inputName"] == "Fixture speech"
        pcm = (history.parent / "Recordings" / entry["audioFile"]).read_bytes()[44:]
        assert len(pcm) % 4 == 0 and len(pcm) >= len(control)
        expected_samples = array.array("f", control)
        samples = array.array("f", pcm)

        # Match all generated samples, with an arbitrary number of digital
        # zeroes at the two edges due to independent start/stop timestamps.
        def first(values):
            return next(i for i, x in enumerate(values) if x != 0)

        lead = first(samples) - first(expected_samples)
        matches = lead >= 0 and samples[lead : lead + len(expected_samples)] == expected_samples
        trailing = len(samples) - lead - len(expected_samples)
        report("mic.bytes", [round, len(samples), lead, trailing, int(matches)])
        stamps = stages(offset)
        clock = [int(k in stamps) for k in ("capture-clock-gap", "capture-clock-reset")]
        if not matches or any(clock) or round % 10 == 0:
            report("mic.driver", [round, len(samples), clock, driver()])
        if not matches:
            report("mic.offsets", discrepancy(samples, expected_samples, lead))
        if packet_audit:
            verify_packets(offset, round, len(samples), not matches or any(clock), entry)
        complete = (
            matches
            and trailing >= 0
            and not any(samples[:lead])
            and not any(samples[lead + len(expected_samples) :])
        )
        if not complete:
            assert packet_audit or heap_audit, "input data changed"
            # The audit job records all corrupt takes and still fails. Check
            # later deliveries and compare against the independent decoder too.
            unmatched.append(round)
        audio = Path(f"accepted-{round}.pcm")
        audio.write_bytes(pcm)
        saved.append((text, audio.resolve()))
        start = stamps["helper-inference-start"]
        end = stamps["helper-inference-end"]
        stop = stamps["stop-enter"]
        begin = stamps["capture-started"]
        assert t0 < begin < t1 <= stop < start < end < seen
        timing = [
            timed(t0, begin),
            timed(t1, seen),
            timed(stop, seen),
            timed(start, end),
            timed(stop, seen) - timed(start, end),
            timed(stamps["capture-stop-start"], stamps["capture-stop-end"]),
        ]
        assert min(timing) >= 0
        timings.append(timing)
        report(
            "mic.take",
            [
                round,
                timed(t0, begin),
                timed(t1, seen),
                timed(stop, seen),
                timed(start, end),
                delta(before, sample(client.pid)),
                rounded(sample(worker)),
            ],
        )
        if round % 10 == 0:
            # Measure simultaneous process counters, including all archives
            # and clipboard restoration. Do not charge the comparison worker.
            assert owned() == {worker}
            assert entries() == listed
            report("mic.lifetime", [round, lifetime(client.pid), lifetime(worker)])
            index = len(history.read_bytes())
            recordings = {x.name for x in (history.parent / "Recordings").glob("*.wav")}
            assert recordings == {x["audioFile"] for x in listed}, "unpaired archived audio"
            report(
                "mic.interval",
                [
                    round,
                    len(listed),
                    index,
                    int((time.monotonic() - started) * 1000),
                    rounded(sample(client.pid)),
                    rounded(sample(worker)),
                    timings,
                ],
            )
            if heap_audit and (round % 100 == 0 or round == 10):
                from page_objects import scan

                scan(client.pid, [1, round])
            timings = []
    assert expected == len(observed) == 8 * blocks
    assert len(entries()) == min(expected, limit)
    assert receiver.expect("quit", b"Q") == 10 * blocks
    assert receiver.process.wait(timeout=10) == 0
    assert client.wait(timeout=15) == 0
    assert entries() == listed
    for pid in children:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            continue
        raise AssertionError("orphan")
    return saved


def compare(pairs):
    read, write = os.pipe()
    with os.fdopen(read, "rb") as stream:
        worker = subprocess.Popen(
            [str(app / "Helpers/LightTTSEngine")],
            stdin=subprocess.PIPE,
            pass_fds=(write,),
            env=dict(os.environ, LIGHTTTS_REPLY_FD=str(write)),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        os.close(write)
        try:

            def ask(number, action, **fields):
                worker.stdin.write(
                    json.dumps(dict(action=action, id=str(number), **fields)).encode() + b"\n"
                )
                worker.stdin.flush()
                assert select.select([stream], [], [], 80)[0], "reference timeout"
                reply = json.loads(stream.readline())
                assert reply["id"] == str(number) and not reply.get("error")
                return reply.get("text")

            ask(
                0,
                "warm",
                model=dict(id="parakeet-v3", name="Parakeet V3", engine="parakeet", version="v3"),
            )
            for n, (text, audio) in enumerate(pairs, 1):
                independent = ask(n, "transcribe", audio=str(audio))
                assert independent.strip().encode() == text, "delivery changed content"
            worker.stdin.close()
            assert worker.wait(timeout=15) == 0
        finally:
            if worker.poll() is None:
                worker.kill()
                worker.wait()


with trace.open("xb") as private:
    client = subprocess.Popen(
        [
            str(app / "MacOS/LightTTS"),
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
        ],
        env=dict(os.environ, LIGHTTTS_TRACE="1", LIGHTTTS_LAUNCH_MARKER=str(launch.resolve())),
        stdout=subprocess.DEVNULL,
        stderr=private,
    )
    os.environ["SPEECH_APP"] = str(client.pid)
    receiver = None
    try:
        wait(launch.exists, "launch")
        assert not entries()
        receiver = Receiver()
        accepted = exercise(receiver)
    except Exception:
        # Only known trace vocabulary and event counts. Never forward OS or application output.
        trace_events = stages(progress)
        report(
            "mic.stages",
            [
                int(key in trace_events)
                for key in (
                    "catalog-ready",
                    "hotkey-installed",
                    "recording-start-request",
                    "capture-started",
                    "stop-enter",
                    "helper-inference-end",
                    "paste-start",
                    "paste-end",
                    "clipboard-verified",
                    "delivery-finished",
                )
            ],
        )
        report("mic.recovery", [len(entries()), int(client.poll() is None)])
        raise
    finally:
        for child in [client, receiver.process if receiver else None]:
            if child and child.poll() is None:
                child.kill()
                child.wait(timeout=10)
compare(accepted)
if packet_audit:
    print("PACKET summary", [len(accepted), verified_packets, len(unmatched)], flush=True)
    assert verified_packets > len(accepted)
    for mode, rows in enumerate(between):
        if paired:
            assert len(rows) == 4 * blocks
        elif mode == 0:
            assert not rows
            continue
        n = len(rows)
        totals = [
            n,
            sum(r[1] for r in rows),
            sum(r[6] > 0 for r in rows),
            sum(r[9] > 0 for r in rows),
            sum(r[12] != 0 for r in rows),
        ]
        worst = [
            [sorted(r[i] for r in rows)[min(n - 1, int(n * p))] for p in (0.5, 0.95, 0.99, 1)]
            for i in (18, 19)
        ]
        print("PACKET timings", [mode, totals, worst], flush=True)
if heap_audit:
    print("CENSUS verified", [len(accepted), len(unmatched), len(children)], flush=True)
assert not unmatched, ("input data changed", unmatched)
report("mic.totals", [10 * blocks, len(accepted), 2 * blocks, len(children), 0])
