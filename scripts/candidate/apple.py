"""One list of hosted Mac checks for selection, execution and evidence."""

import argparse
from dataclasses import dataclass
import json
import os
from pathlib import Path
import platform
import subprocess
import sys


@dataclass(frozen=True)
class Check:
    minutes: int
    command: str
    after: str = ""
    os: str = "macos-26"
    models: str = ""


V3 = "python3 scripts/lab/model.py"
BOTH = "scripts/ci-model.sh && " + V3
SPEECH = "scripts/virtual/fixture.sh speech\n"
SUSTAINED = "export LAB_SUSTAINED=yes\n" + SPEECH
EDITOR = "scripts/editors/run.sh textedit"
FOCUS = "scripts/hosted/focus-changes.sh"
DELIVER = "scripts/hosted/delivery.sh"
LIVE = "scripts/lab/live-cost.sh"
SETTINGS = "scripts/settings/run.sh"

# Only these checked-in commands run. Selection never becomes shell code.
groups = {
    "benchmarks": {
        "release-series": Check(115, "scripts/lab/releases.sh default-series", models=V3),
        "trace-series (diagnostic-series)": Check(
            140, "scripts/lab/releases.sh diagnostic-series", models=V3
        ),
        "trace-series (overhead-series)": Check(
            140, "scripts/lab/releases.sh overhead-series", models=V3
        ),
        "releases": Check(90, "scripts/lab/releases.sh compare", models=V3),
        "release-pair": Check(45, "scripts/measure/run.sh"),
        "idle-control": Check(
            16,
            """
clang -fobjc-arc -O2 -framework AppKit scripts/measure/floor.m -o "$RUNNER_TEMP/floor"
"$RUNNER_TEMP/floor" & plain=$!
"$RUNNER_TEMP/floor" status & status=$!
wait "$plain"
wait "$status"
""",
        ),
    },
    "endurance": {
        "session-growth": Check(
            255, SPEECH + "SOAK_HEAP=1 LIGHTTTS_SOAK=extended scripts/virtual/speech.sh", models=V3
        ),
        "repeated-capture": Check(50, "HAL_EXTENDED=1 scripts/lab/hal-growth.sh"),
    },
    "models": {
        "model-rotations": Check(35, "LAB_ROTATIONS=1 scripts/hosted/exercise.sh", models=BOTH),
        "model-install": Check(
            35, 'swift build\npython3 scripts/hosted/install.py "$(swift build --show-bin-path)"'
        ),
        "asset-probe": Check(6, "scripts/lab/asset-cost.sh"),
        "original-speech": Check(20, "scripts/compare-default-voice.sh"),
        "fixture-control": Check(10, "scripts/measure/threads.sh --fixtures"),
        "scratch-control": Check(12, "scripts/measure/threads.sh --state"),
    },
    "capture": {
        "live-audio": Check(18, "scripts/hosted/routes.sh"),
        "capture-stress": Check(18, "scripts/hosted/capture-stress.sh"),
        "audio-drain": Check(6, "scripts/lab/drain.sh"),
        "block-equivalence": Check(8, "scripts/lab/blocks.sh --synthetic"),
        "block-capture": Check(20, "scripts/lab/blocks.sh"),
        "live-cost": Check(25, LIVE),
        "settings-picker": Check(15, "scripts/picker/run.sh"),
        "picker-signals": Check(
            16, "scripts/virtual/fixture.sh\nPICKER_SIGNALS=1 scripts/picker/run.sh"
        ),
        "virtual-fixture": Check(12, "scripts/virtual/fixture.sh\nscripts/virtual/run.sh"),
        "virtual-levels": Check(
            16, "scripts/virtual/fixture.sh levels\nLEVELS=1 scripts/virtual/run.sh"
        ),
        "virtual-profile": Check(
            16, "scripts/virtual/fixture.sh profile\nPROFILE=1 scripts/virtual/run.sh"
        ),
        "virtual-rate": Check(
            15, "scripts/virtual/fixture.sh rate\nPROFILE=1 RATE=1 scripts/virtual/run.sh"
        ),
        "direct-fallback": Check(22, "scripts/virtual/fixture.sh\nDUAL=1 scripts/virtual/run.sh"),
        "raw-continuity": Check(
            25, "export RAW_AUDIT=1\nscripts/virtual/fixture.sh\nDUAL=1 scripts/virtual/run.sh"
        ),
        "sustained-input": Check(25, SUSTAINED + LIVE),
        "source-audit": Check(35, SUSTAINED + "SOURCE_AUDIT=1 " + LIVE),
        "virtual-speech": Check(30, SPEECH + "scripts/virtual/speech.sh", models=V3),
        "trace-live": Check(
            30,
            SPEECH
            + """
folder="$HOME/Library/Application Support/LightTTS-Local-Traces"
test ! -e "$folder"
LIGHTTTS_VARIANT=Diagnostics scripts/virtual/speech.sh
node scripts/trace/witness.js "$folder" 1 10 --virtual
""",
            models=V3,
        ),
    },
    "playback": {
        "silent-players": Check(8, "scripts/players/run.sh"),
        "local-events": Check(8, "scripts/players/run.sh --local"),
        "player-descriptors": Check(
            8, "scripts/players/run.sh --port\nscripts/players/preflight.sh --mutate"
        ),
        "independent": Check(
            6, "scripts/players/independent.sh --mutate\nscripts/players/independent.sh --sanitize"
        ),
    },
    "insertion": {
        "delivery": Check(9, DELIVER),
        "missing-range": Check(9, "LAB_NO_RANGE=1 " + DELIVER),
        "return-trials": Check(10, "SEND_TRIALS=1 " + DELIVER),
        "receipt-clock": Check(
            9,
            """
swiftc -O -parse-as-library Sources/LightTTSRuntime/Insertion/PasteObservation.swift scripts/lab/ReadCost.swift -o "$RUNNER_TEMP/clock"
"$RUNNER_TEMP/clock"
""",
        ),
        "focus-changes": Check(10, FOCUS),
        "recipient-race": Check(12, "TARGET_RACE=1 " + FOCUS),
        "editor-clients": Check(12, EDITOR, after="scripts/editors/run.sh web"),
        "editor-parity": Check(12, "EDITOR_TEST=parity scripts/editors/run.sh web"),
        "editor-launch": Check(14, "EDITOR_TRACE=1 EDITOR_REPEATS=22 " + EDITOR),
        "clipboard-race": Check(6, "scripts/hosted/clipboard-race.sh"),
        "clipboard-compatibility": Check(8, "scripts/hosted/clipboard-race.sh", os="macos-15"),
        "rollback": Check(6, "scripts/clipboard/rollback.sh"),
        "board-heap": Check(9, "scripts/clipboard/cost.sh --repeat"),
        "board-stages": Check(9, "scripts/clipboard/cost.sh --stages"),
    },
    "history": {
        "history-roundtrip": Check(7, "scripts/hosted/roundtrip.sh"),
        "archive": Check(12, "scripts/compare-archive.sh --cost"),
        "library-index": Check(10, "scripts/compare-index.sh --cost"),
        "storage": Check(10, "scripts/storage/run.sh --cost"),
        "storage-release": Check(20, "scripts/storage/paired.sh"),
        "quit-alert": Check(12, "scripts/hosted/quit-alert.sh"),
        "quit-safety": Check(12, "Tests/LightTTSTests/run-checks.sh\nswift test --filter History"),
    },
    "windows": {
        "fullscreen": Check(18, "scripts/hosted/spaces.sh"),
        "backing": Check(18, "scripts/lab/backing.sh"),
    },
}
for os_version in ("macos-15", "macos-26"):
    for area, name, minutes, command in (
        ("capture", "listener-probe", 6, "scripts/listener/run.sh"),
        ("insertion", "recipient-safety", 12, "TARGET_SAFETY=1 TARGET_RACE=1 " + FOCUS),
        ("windows", "settings-lifetime", 14, SETTINGS),
        ("windows", "settings-reentry", 14, "REENTER=1 SETTINGS_MODE=passive " + SETTINGS),
        ("windows", "popup-click", 6, "scripts/hosted/popup-click.sh"),
    ):
        groups[area][f"{name} ({os_version})"] = Check(minutes, command, os=os_version)
for key in ("role", "element"):
    prefix = "EDITOR_MISS=" + key + " "
    groups["insertion"][f"focus-readback ({key})"] = Check(9, prefix + EDITOR, after=prefix + FOCUS)

checks = {name: job for group in groups.values() for name, job in group.items()}
if len(checks) != sum(map(len, groups.values())):
    raise ValueError("duplicate Mac check")


# Explicit short wiring checks and a longer instrumented run. None can
# substitute for a complete release measurement or the unmodified soak.
optional = {
    "chrome-paste": Check(8, "scripts/hosted/chrome-paste.sh"),
    "trace-witness": Check(20, "scripts/lab/releases.sh trace-witness", models=V3),
    "packet-sample": Check(30, SPEECH + "SOAK_SOURCE=1 scripts/virtual/speech.sh", models=V3),
    "packet-endurance": Check(
        245,
        SPEECH + "SOAK_SOURCE=1 PACKET_PAIR=1 LIGHTTTS_SOAK=extended scripts/virtual/speech.sh",
        models=V3,
    ),
}
available = {**checks, **optional}


def select(selection):
    if selection == "full":
        return list(checks)
    names = []
    for part in selection.split(","):
        item = part.strip()
        if item in groups:
            names.extend(groups[item])
        elif item in available:
            names.append(item)
        else:
            raise ValueError("unknown Mac check or group")
    if len(set(names)) != len(names):
        raise ValueError("duplicate selection")
    return names


def run(name):
    if not (
        __debug__
        and platform.system() == "Darwin"
        and platform.machine() == "arm64"
        and os.getenv("GITHUB_ACTIONS") == "true"
        and os.getenv("RUNNER_ENVIRONMENT") == "github-hosted"
    ):
        sys.exit("Disposable Apple Silicon Actions runners only")
    check = available[name]

    def execute(command):
        subprocess.run(["/bin/bash", "-euo", "pipefail", "-c", command], check=True)

    execute("xcodebuild -version\nswift --version\nsysctl hw.memsize hw.ncpu")
    if check.models:
        execute(check.models)
    try:
        execute(check.command)
    finally:
        # Independent readbacks and model integrity must run on failure too.
        if check.after:
            execute(check.after)
        if check.models:
            execute(check.models)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--run", choices=available)
    action.add_argument("--matrix", nargs="?", const="")
    action.add_argument("--list", action="store_true")
    args = parser.parse_args()
    if args.run:
        run(args.run)
    elif args.list:
        for area, jobs in groups.items():
            print(area, ", ".join(jobs))
        print("Optional checks", ", ".join(optional))
    else:
        suite = args.matrix or Path(__file__).with_name("review.txt").read_text().strip()
        matrix = [dict(name=n, os=available[n].os, minutes=available[n].minutes) for n in select(suite)]
        print(json.dumps(matrix, separators=(",", ":")))
