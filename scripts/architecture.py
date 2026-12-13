#!/usr/bin/env python3
"""Fail at the boundary where a new dependency or duplicate owner is introduced."""

from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

sources = Path("Sources")
app = sources / "LightTTS"
runtime = sources / "LightTTSRuntime"
for path in runtime.rglob("*.swift"):
    imports = set(re.findall(r"\bimport\s+(\w+)", path.read_text()))
    allowed = {"Foundation"}
    if path == runtime / "Insertion/TranscriptPasteboardItem.swift":
        allowed.add("AppKit")
    if imports - allowed:
        raise SystemExit(f"{path}: platform imports belong in the native bridge")


def forbid(path, patterns):
    for pattern in patterns:
        if re.search(pattern, path.read_text()):
            raise SystemExit(f"{path}: unexpected ownership of {pattern}")


forbid(
    app / "AppController.swift",
    [
        r"\b(?:Thread|Task)\.sleep\s*\(",
        r"\b(?:DispatchSemaphore|waitUntilExit|Process)\s*\(",
        r"\bDispatchQueue\.[\w.]+\.sync\b",
        "SMAppService",
        "AVAudioEngine\\(",
        "NSPanel\\(",
        "RecordingPanel\\(",
        "NSPasteboard",
        r"ModelStore\.(download|delete|import)",
        r"URLSession\.",
        r"CloudKeychain\.save",
        "HistoryPersistence\\(",
        "nonisolated\\(unsafe\\)",
        "pushOwnsRecording",
        "mouseOwnsRecording",
        r"\b(AVAudioPlayer|HistoryArchive|RecordingWAV)\b",
        r"\b(archive|historyPlayer|segmentStop)\b",
        r"\b(history|entries)\s*(?:\.\s*(insert|remove|append)|=(?!=))",
        r"\bmodelSession\.historyRequest",
        r"\bengine\.transcribe\(",
        r"\bAudioProcessing\.apply\(",
        r"\binsertionService\.deliver\(",
        r"\b(panelDeadline|RecordingSession\(|Timer\(|Task\.sleep\()",
        r"\binput\.(start|stop|seal|finish|cancel)\(",
        r"\baudioDucking\.(begin|end)\(",
        r"\bsession\.drain\(",
        r"\bInputSession\.Event\b",
        r"\b(CapturePackets|AudioOutputUnit\w*|HALInput|MicrophoneStream)\b",
        r"\b(stoppedTake|abortInference|withExtendedLifetime)\b",
        r"\bsession\.(transcribe|claimDelivery|modelStage)\(",
        r"\bprocessing\s*[:=]",
        r"\bgeneration\s*\+=",
        r'\bstate\s*=\s*"',
    ],
)
forbid(
    app / "Recording/LiveCapture.swift",
    [
        r"\b(AppController|HistoryArchive|HistoryPersistence|NSPasteboard|NSPanel|HelperEngine)\b",
        r"\b(Timer|Task|UserDefaults|ProcessInfo|NotificationCenter|AppKit|AudioSettings|AVFoundation)\b",
        r"\b(?:var|let)\s+(stage|phase|generation)\b",
        r"\b(lifecycle|session)\.(?:transcribe|claimDelivery|delivered)\(",
    ],
)
forbid(
    app / "Recording/StoppedTake.swift",
    [
        r"\b(HistoryArchive|HistoryPersistence|NSPasteboard|NSPanel|HelperEngine|AppController)\b",
        r"\b(session|modelSession)\.",
    ],
)
forbid(
    app / "Recording/TakeProcessor.swift",
    [
        r"\b(HistoryArchive|HistoryPersistence|NSPasteboard|NSPanel|HelperEngine|AppController)\b",
        r"\b(UserDefaults|NotificationCenter|Timer|ProcessInfo|AudioCapture|CapturedAudio)\b",
    ],
)
# The public PCM16k.samples compatibility view can copy the whole take.
# Live consumers share a bounded read-only borrow through withSamples.
for path in (
    "Recording/TakeProcessor.swift",
    "Recording/StoppedTake.swift",
    "AudioCapture.swift",
    "AppController.swift",
    "Platform/macOS/Transcription/HelperEngineClient.swift",
    "HelperEngine.swift",
    "History/HistoryLibrary.swift",
):
    forbid(app / path, [r"\.samples\b"])
for path in (app / "Views").rglob("*.swift"):
    forbid(
        path,
        [
            r"SMAppService",
            r"InputDevice\.(available|systemDefault)",
            r"AudioUnit(Set|Get)Property",
            r"\bHelperEngine\(",
            r"\bHistoryPersistence\(",
        ],
    )
# There must be exactly one clipboard writer. A second direct write can
# overwrite or be overwritten by a pending restoration.
for path in app.rglob("*.swift"):
    if path != app / "Platform/macOS/Insertion/ClipboardSession.swift":
        forbid(path, [r"\.(?:writeObjects|clearContents)\s*\("])
    # Block identity must survive both calls to Core Audio. Keep registration
    # and removal in the small native owner, including level observation.
    forbid(path, [r"\bAudioObject(?:Add|Remove)PropertyListener(?:Block)?\s*\("])
    # Device selection is per capture. Never reroute other applications.
    if path != app / "Platform/macOS/Audio/SystemVolume.swift":
        forbid(path, [r"\bAudioObjectSetPropertyData\s*\("])
    if path != app / "Platform/macOS/Capture/HALInput.swift":
        forbid(path, [r"\bkAudioOutputUnitProperty_CurrentDevice\b"])
    # Background work should be driven by a notification or a bounded
    # one-shot deadline. Adding periodic wakeups needs a design review.
    forbid(path, [r"\brepeats\s*:\s*true\b", r"\bTimer\s*\.\s*publish\b"])
forbid(
    runtime / "Support/Diagnostics.swift",
    [
        r"\brecord\([^)]*\b(String|Data|Error|URL|Any)\b",
        "UserDefaults",
        "ProcessInfo",
        r"\b(print|NSLog|fputs)\(",
    ],
)
# Persisted observations have a closed vocabulary and numeric fields only.
# A field addition requires reviewing both ends of the local protocol.
journal = app / "Platform/macOS/Diagnostics"
record = journal / "TraceRecord.swift"
forbid(
    record,
    [
        r"\b(?:let|var)\s+\w+\s*:\s*(?:\[)?(?:String|Any|Data|URL|Error|UUID|Date|NS\w+)\b",
        r"\b(?:CodingKeys|userInfo|localizedDescription)\b",
        r"\.encode\(\s*(?!event\.rawValue\)|step\.rawValue\)|self\))",
    ],
)
storage = record.read_text().split("struct TraceBuild:", 1)[1]
fields = re.findall(r"^ +(?:let|var)\s+(\w+):\s*([^\s]+)\s*$", storage, re.M)
allowed = {
    "UInt8", "UInt32", "UInt32?", "UInt64", "Int", "Int64", "[UInt16]",
    "Counters?", "TraceName", "[TraceUsage]", "TraceBuild", "TraceReading?",
}
if len(fields) != 29 or any(kind not in allowed for _, kind in fields):
    sys.exit(f"{record}: review the closed record schema and analyzer before adding fields")
for path in journal.glob("*.swift"):
    forbid(path, [r"\b(?:URLSession|NSPasteboard|NSLog|print|fputs|FileHandle\.standard\w+)\b"])
forbid(
    runtime / "Support/TraceEvent.swift",
    [r"\bcase\s+\w+\([^)]*\b(String|Any|Data|URL|Error|UUID)\b", r"\b(?:print|NSLog|fputs)\("],
)
print("PASS native boundaries, single lifecycle owner, diagnostic input types and persisted fields")


def verify_rules():
    # Change a copy of the actual files, then require failure at the expected
    # owner. In particular a missing module or broken script is never a kill.
    faults = [
        (runtime / "Recording/RecordingLifecycle.swift", "import AppKit"),
        (app / "AppController.swift", "Thread.sleep(forTimeInterval: 0.5)"),
        (app / "AppController.swift", "insertionService.deliver()"),
        (app / "AppController.swift", "audioDucking.begin()"),
        (app / "AppController.swift", "input.finish()"),
        (app / "Recording/LiveCapture.swift", "private var generation = 0"),
        (app / "Recording/LiveCapture.swift", "lifecycle.claimDelivery()"),
        (app / "AudioCapture.swift", "AudioObjectSetPropertyData()"),
        (app / "AudioCapture.swift", "AudioObjectAddPropertyListenerBlock()"),
        (app / "AudioCapture.swift", "Timer.publish(every: 1, on: .main, in: .common)"),
        (app / "FocusTarget.swift", "NSPasteboard.general.clearContents()"),
        (runtime / "Support/Diagnostics.swift", "func record(_ text: String) {}"),
        (runtime / "Support/TraceEvent.swift", "case unexpected(String)"),
        (record, "    let windowCaption: String"),
        (record, "    let mixed: [CustomField]"),
        (record, 'try value.encode("canary")'),
        (journal / "TraceArchive.swift", "URLSession.shared"),
    ]
    with tempfile.TemporaryDirectory() as tmp:
        shutil.copytree(sources, Path(tmp) / sources)
        for source, addition in faults:
            changed = Path(tmp) / source
            changed.write_text(source.read_text() + "\n" + addition)
            result = subprocess.run(
                [sys.executable, Path(__file__).resolve()],
                cwd=tmp,
                capture_output=True,
                text=True,
                timeout=15,
            )
            if result.returncode != 1 or not result.stderr.startswith(f"{source}: "):
                sys.exit(f"FAIL architecture rule did not reject {addition} in {source}")
            changed.write_bytes(source.read_bytes())
    print(f"PASS caught {len(faults)} injected architecture violations")


if sys.argv[1:] == ["--mutate"]:
    verify_rules()
