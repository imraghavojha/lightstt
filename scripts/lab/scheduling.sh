#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root=$PWD
cat > "$tmp/devices.swift" <<'SWIFT'
import Foundation
import CoreML
if #available(macOS 14, *) {
    for device in MLComputeDevice.allComputeDevices {
        switch device {
        case .cpu: print("Core ML advertises CPU")
        case .gpu: print("Core ML advertises GPU")
        case .neuralEngine: print("Core ML advertises ANE")
        @unknown default: print("Core ML advertises another device type")
        }
    }
}
SWIFT
swift "$tmp/devices.swift"
python3 - <<'PY'
from pathlib import Path
p=Path('Sources/LightTTSEngine/Helper.swift')
s=p.read_text()
a='                    response.text = try await engine.transcribe(samples: samples)'
assert s.count(a)==1
s=s.replace(a,'''                    let mode = command.language ?? "normal"
                    var token: NSObjectProtocol?
                    if mode == "activity" || mode == "latency" {
                        var options: ProcessInfo.ActivityOptions = [.userInitiatedAllowingIdleSystemSleep]
                        if mode == "latency" { options.insert(.latencyCritical) }
                        token = ProcessInfo.processInfo.beginActivity(options: options,reason:"Local transcription")
                    }
                    defer { if let token { ProcessInfo.processInfo.endActivity(token) } }
                    if mode == "high" || mode == "utility" {
                        let priority: TaskPriority = mode == "high" ? .userInitiated : .utility
                        response.text = try await Task.detached(priority:priority) {
                            try await engine.transcribe(samples: samples)
                        }.value
                    } else {
                        response.text = try await engine.transcribe(samples: samples)
                    }''')
p.write_text(s)
PY
swift build -c release --product LightTTSEngine
worker=$(swift build -c release --show-bin-path)/LightTTSEngine
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
python3 -u "$root/scripts/lab/scheduling.py" "$worker" "$root"
