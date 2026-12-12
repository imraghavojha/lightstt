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
swift build -c release --product LightTTSEngine
worker=$(swift build -c release --show-bin-path)/LightTTSEngine
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
python3 -u "$root/scripts/lab/parallelism.py" "$worker" "$root"
