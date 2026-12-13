#!/bin/bash
# Standalone SwiftPM package. Linux has no Apple frameworks or binary inference
# dependency. The macOS job still runs the full package, including the native
# pasteboard item tests. Keep the list of platform-only files explicit.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/Sources" "$tmp/Tests"
cp -R Sources/LightTTSRuntime "$tmp/Sources/"
cp -R Tests/RuntimeTests "$tmp/Tests/"
cat > "$tmp/Package.swift" <<'SWIFT'
// swift-tools-version: 5.9
import PackageDescription
#if canImport(AppKit)
let unavailable: [String] = []
#else
let unavailable = ["Insertion/TranscriptPasteboardItem.swift"]
#endif
let package = Package(name: "LightTTSRuntimeChecks", platforms: [.macOS("14.2")], targets: [
    .target(name: "LightTTSRuntime", exclude: unavailable),
    .testTarget(name: "RuntimeTests", dependencies: ["LightTTSRuntime"])
])
SWIFT
echo 'Standalone runtime suite. AppKit pasteboard tests run separately on macOS.'
swift test --package-path "$tmp" --cache-path "$tmp/cache" \
    --config-path "$tmp/config" --security-path "$tmp/security" -j 4 "$@"
