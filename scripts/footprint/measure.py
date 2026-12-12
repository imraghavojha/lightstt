"""Measure unchanged catalog engines in their own process. No test labels from private input."""

import json, os, re, select, subprocess, sys, time
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) == 2:
    worker = Path(sys.argv[1]) / "Sources/LightTTSEngine/Helper.swift"
    source = worker.read_text()
    anchor = 'case "warm":'
    assert source.count(anchor) == 1
    source = source.replace(
        anchor,
        """case "regions":
                    footprint(Int32(command.id)!)
                case "warm":""",
    )
    worker.write_text(source + '\n@_silgen_name("footprint") func footprint(_ stage:Int32)\n')
    sys.exit(0)

from resources import sample, report, rounded, delta, summary

v3 = dict(id="parakeet-v3", name="Parakeet TDT 0.6B v3", engine="parakeet", version="v3")
tiny = dict(id="whisper-tiny.en", name="Whisper Tiny EN", engine="whisper")
report(
    "vm.fields",
    [
        "step",
        "page size",
        "visited",
        "RSS",
        "footprint",
        "peak",
        "internal",
        "external",
        "compressed",
        "reusable",
        "malloc used",
        "malloc assigned",
        "page ins",
        "task resident",
    ],
)
report(
    "vm.classes",
    [
        "weights",
        "models",
        "machine learning cache",
        "application cache",
        "system files",
        "other files",
        "unnamed",
        "files under 1 MiB",
        "anonymous",
    ],
)
report(
    "vm.class_fields",
    [
        "mappings",
        "objects",
        "bytes",
        "pages resident",
        "pages dirty",
        "largest resident",
        "sum of max per object",
    ],
)
references = {}


def run(n, model):
    prefix = model["engine"] + "." + str(n)
    read, write = os.pipe()
    log = Path("private" + str(n))
    with os.fdopen(read, "rb") as response, log.open("xb") as trace:
        helper = subprocess.Popen(
            [sys.argv[1]],
            stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL,
            stderr=trace,
            env=dict(os.environ, LIGHTTTS_REPLY_FD=str(write)),
            pass_fds=(write,),
        )
        os.close(write)

        def ask(number, action, **params):
            helper.stdin.write(
                json.dumps(dict(id=str(number), action=action, **params)).encode() + b"\n"
            )
            helper.stdin.flush()
            assert select.select([response], [], [], 120)[0], "operation deadline"
            line = response.readline()
            assert line, ("no response", action, number)
            data = json.loads(line)
            assert data["id"] == str(number) and not data.get("error"), "engine rejected request"
            return data.get("text") or ""

        def readback(stage):
            before = log.stat().st_size
            ask(stage, "regions")
            (fields,) = re.findall(rb"REGION (\[[0-9,\[\]]+\])", log.read_bytes()[before:])
            row = json.loads(fields)
            assert len(row) == 23 and row[0] == stage and row[1] in [4096, 16384] and row[3] > 0
            report(prefix + ".vm", row)
            report(prefix + ".external", [stage] + rounded(sample(helper.pid)))

        try:
            time.sleep(0.75)
            readback(0)
            ask(0, "warm", model=model)
            readback(1)
            schedule = [
                "short",
                "brief",
                "medium",
                "short",
                "brief",
                "short",
                "long",
                "short",
                "medium",
                "brief",
            ] * 12
            costs = []
            mismatch = 0
            for index, clip in enumerate(schedule, 1):
                before = sample(helper.pid)
                start = time.monotonic()
                result = ask(index, "transcribe", audio=str(Path(clip + ".pcm").resolve())).encode()
                elapsed = (time.monotonic() - start) * 1000
                costs.append([elapsed] + delta(before, sample(helper.pid)))
                assert result
                if result != references.setdefault((model["engine"], clip), result):
                    mismatch += 1
                if index in (1, 2, 3, 7, 10, 20, 40, 60, 80, 100, 120):
                    readback(1 + index)
            report(prefix + ".resource", summary(costs))
            report(prefix + ".errors", [len(schedule), mismatch])
            time.sleep(12)
            readback(122)
            helper.stdin.close()
            assert helper.wait(timeout=8) == 0
            return mismatch
        finally:
            if helper.poll() is None:
                helper.kill()
                helper.wait(timeout=7)


problems = [run(index, model) for index, model in enumerate([v3, tiny, tiny, v3])]
assert problems == [0] * 4, "output drift"
