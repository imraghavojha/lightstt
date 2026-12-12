"""Hosted-only production process exercising a generated input stream, never an output device."""

from pathlib import Path
import array, json, os, re, select, subprocess, time

from resources import delta, report as telemetry, rounded, sample, timebase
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
case = os.environ.get("MIC_CASE", "live")
assert re.fullmatch(r"(live|(main|trial)[0-9]+)", case)


def report(label, row):
    telemetry(case + "." + label if case != "live" else label, row)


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


def exercise(receiver):
    saved = []
    expected = 0
    for round, kind in enumerate(
        ["toggle", "hold", "cancel", "hold", "toggle", "cancel", "toggle", "hold", "toggle", "hold"], 1
    ):
        assert receiver.expect("ready", b"P") == round
        before = sample(client.pid)
        initial = owned()
        baseline = {pid: sample(pid) for pid in initial}
        offset = trace.stat().st_size
        t0 = receiver.expect("event", b"H" if kind == "hold" else b"T")
        wait(lambda: "capture-started" in stages(offset), "capture")
        time.sleep(0.63 if kind == "cancel" else len(control) / 64000 + 0.92)
        (worker,) = owned()
        children.add(worker)
        t1 = receiver.expect("event", {"hold": b"U", "toggle": b"T", "cancel": b"X"}[kind])
        if kind == "cancel":
            time.sleep(1.4)
            assert receiver.expect("restored", b"D") == round
            assert len(entries()) == expected and not Path(f"receipt-{round}.bin").exists()
            checks = stages(offset)
            assert "helper-inference-start" not in checks and "paste-start" not in checks
            report("mic.cancel", [round, expected])
            continue
        seen = receiver.expect("visible")
        assert receiver.expect("restored", b"C") == round
        expected += 1
        wait(lambda: len(entries()) >= expected, "archive")
        items = entries()
        assert len(items) == expected == len({item["id"] for item in items})
        entry = items[0]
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
        assert (
            matches
            and trailing >= 0
            and not any(samples[:lead])
            and not any(samples[lead + len(expected_samples) :])
        ), "input data changed"
        audio = Path(f"accepted-{round}.pcm")
        audio.write_bytes(pcm)
        saved.append((text, audio.resolve()))
        stamps = stages(offset)
        start = stamps["helper-inference-start"]
        end = stamps["helper-inference-end"]
        stop = stamps["stop-enter"]
        begin = stamps["capture-started"]
        assert t0 < begin < t1 <= stop < start < end < seen
        timeline = [
            "recording-start-request",
            "panel-ordered-front",
            "capture-started",
            "stop-enter",
            "capture-stop-end",
            "processing-task-start",
            "inference-start",
            "helper-inference-start",
            "helper-inference-end",
            "inference-finished",
            "paste-start",
            "paste-end",
        ]
        report(
            "mic.timeline",
            [
                round,
                [timed(stop, stamps[k]) if k in stamps else None for k in timeline]
                + [timed(stop, seen)],
            ],
        )
        if worker in baseline:
            report("mic.engine", [round, delta(baseline[worker], sample(worker))])
        assert len(children) == 1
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
    assert len(entries()) == expected == 8
    assert receiver.expect("quit", b"Q") == 10
    assert receiver.process.wait(timeout=10) == 0
    assert client.wait(timeout=15) == 0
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
    launched = time.monotonic()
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
        report(
            "mic.launch", [round((time.monotonic() - launched) * 1000, 3), rounded(sample(client.pid))]
        )
        assert not entries()
        receiver = Receiver()
        accepted = exercise(receiver)
    except Exception:
        # Only known trace vocabulary and event counts. Never forward OS or application output.
        trace_events = stages(0)
        if "stop-enter" in trace_events:
            keys = [
                "capture-stop-end",
                "processing-task-start",
                "model-load-start",
                "model-load-finished",
                "inference-start",
                "helper-inference-start",
                "helper-inference-end",
                "inference-finished",
                "paste-start",
                "paste-end",
            ]
            report(
                "mic.failure",
                [
                    timed(trace_events["stop-enter"], trace_events[k]) if k in trace_events else None
                    for k in keys
                ],
            )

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
report("mic.totals", [10, len(accepted), 2, len(children), 0])
