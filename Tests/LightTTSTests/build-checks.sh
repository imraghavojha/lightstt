#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
TMP=$1
check=$2
controller=${3:-Sources/LightTTS/AppController.swift}
swift build --target LightTTS
BIN="$(swift build --show-bin-path)"
cat > "$TMP/resource_bundle_accessor.swift" <<'SWIFT'
import Foundation
extension Bundle {
    static let module = Bundle(url: Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("LightTTS_LightTTS.bundle"))!
}
SWIFT
sed '/^@main struct LightTTSApp/,$d' Sources/LightTTS/LightTTSApp.swift > "$TMP/AppDelegate.swift"
# Compile the same native listener owner as the real package, including
# Clang's module map. Never stub it out in the process and quit fixtures.
hal="$BIN/LightTTSHAL.build"
test -s "$hal/module.modulemap"
objects=("$hal/"*.m.o)
for target in LightTTSCore LightTTSRuntime; do
    if [[ -f "$BIN/$target.o" ]]; then
        objects+=("$BIN/$target.o")
    else
        objects+=("$BIN/$target.build/"*.swift.o)
    fi
done
swiftc -parse-as-library -Xcc "-fmodule-map-file=$hal/module.modulemap" -I "$BIN" -I "$BIN/Modules" "${objects[@]}" $(find Sources/LightTTS -name '*.swift' ! -name LightTTSApp.swift ! -name AppController.swift) "$controller" "$TMP/AppDelegate.swift" "$TMP/resource_bundle_accessor.swift" "$check" -o "$TMP/checks"
cp -R "$BIN/LightTTS_LightTTSCore.bundle" "$BIN/LightTTS_LightTTS.bundle" "$TMP/"
