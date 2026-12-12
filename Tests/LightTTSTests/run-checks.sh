#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
swift build --target LightTTS
BIN="$(swift build --show-bin-path)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/resource_bundle_accessor.swift" <<'SWIFT'
import Foundation
extension Bundle {
    static let module = Bundle(url: Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("LightTTS_LightTTS.bundle"))!
}
SWIFT
sed '/^@main struct LightTTSApp/,$d' Sources/LightTTS/LightTTSApp.swift > "$TMP/AppDelegate.swift"
objects=()
for target in LightTTSCore LightTTSRuntime; do
    if [[ -f "$BIN/$target.o" ]]; then
        objects+=("$BIN/$target.o")
    else
        objects+=("$BIN/$target.build/"*.swift.o)
    fi
done
swiftc -parse-as-library -I "$BIN" -I "$BIN/Modules" "${objects[@]}" $(find Sources/LightTTS -name '*.swift' ! -name LightTTSApp.swift) "$TMP/AppDelegate.swift" "$TMP/resource_bundle_accessor.swift" Tests/LightTTSTests/HelperFailureChecks.swift -o "$TMP/checks"
cp -R "$BIN/LightTTS_LightTTSCore.bundle" "$BIN/LightTTS_LightTTS.bundle" "$TMP/"
TMPDIR="$TMP/" "$TMP/checks" --ui-fixture
