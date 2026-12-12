"""Disposable changes to test scheduler policy outside the model, including cold processes."""

import sys
from pathlib import Path

root = Path(sys.argv[1]) / "Sources"


def edit(file, old, new):
    path = root / file
    source = path.read_text()
    assert source.count(old) == 1
    path.write_text(source.replace(old, new))


edit(
    "LightTTSEngine/Helper.swift",
    'trace("helper-inference-start")',
    r"""let activity = ProcessInfo.processInfo.environment["SCHEDULER_TRIAL"] ?? ""
                    let wake = ["engine","both"].contains(activity)
                        ? ProcessInfo.processInfo.beginActivity(options:.userInitiatedAllowingIdleSystemSleep, reason:"Transcribe requested recording") : nil
                    defer { if let wake {ProcessInfo.processInfo.endActivity(wake)} }
                    trace("priority-\(Task.currentPriority.rawValue)-\(qos_class_self().rawValue)")
                    trace("helper-inference-start")""",
)
edit(
    "LightTTSEngine/Helper.swift",
    "response.text = try await engine.transcribe(samples: samples)",
    r"""if activity == "task" {
                        response.text = try await Task(priority: .userInitiated) {
                            trace("worker-\(Task.currentPriority.rawValue)-\(qos_class_self().rawValue)")
                            return try await engine.transcribe(samples:samples)
                        }.value
                    } else {
                        response.text = try await engine.transcribe(samples:samples)
                    }""",
)
edit(
    "LightTTS/AppController.swift",
    "processing = Task { [finishedCapture] in",
    r"""processing = Task { [finishedCapture] in
            let activity = ProcessInfo.processInfo.environment["SCHEDULER_TRIAL"] ?? ""
            let wake = ["app","both"].contains(activity)
                ? ProcessInfo.processInfo.beginActivity(options:.userInitiatedAllowingIdleSystemSleep, reason:"Deliver requested recording") : nil
            defer {if let wake {ProcessInfo.processInfo.endActivity(wake)}}""",
)
