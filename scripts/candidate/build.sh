#!/bin/bash
# Create two review packages. No keychain, developer account, notarization,
# installation, model access, microphone use or publication.
set -euo pipefail
cd "$(dirname "$0")/../.."
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]]
git diff --quiet HEAD --
[[ -z $(git ls-files --others --exclude-standard -- Sources Package.swift scripts/build-app.sh scripts/trace docs/DIAGNOSTICS.md) ]]
sha="$(git rev-parse HEAD)"
export LIGHTTTS_TEST_ADHOC=1 LIGHTTTS_BUILD_CONFIGURATION=release
output=${1:-"$PWD/build/review"}
mkdir -p "$output"
output=$(cd "$output" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
for variant in Standard Diagnostics; do
    directory="$output/$variant"
    mkdir "$directory"
    export LIGHTTTS_VARIANT=$variant
    export LIGHTTTS_APP_OUTPUT="$scratch/$variant/LightTTS.app"
    if [[ $variant == Standard ]]; then
        scripts/build-app.sh
    else
        # SwiftPM can relink between builds. Use one set of optimized machine
        # code, change the launch policy in the plist and re-seal the wrapper.
        mkdir -p "$scratch/Diagnostics"
        ditto "$scratch/Standard/LightTTS.app" "$LIGHTTTS_APP_OUTPUT"
        /usr/libexec/PlistBuddy -c 'Add :LightTTSDiagnostics bool true' "$LIGHTTTS_APP_OUTPUT/Contents/Info.plist"
        codesign --force --sign - "$LIGHTTTS_APP_OUTPUT"
        codesign --verify --deep --strict "$LIGHTTTS_APP_OUTPUT"
    fi
    node scripts/trace/cli.js --build "$directory/LightTTS Analyzer.html"
    zip="LightTTS-$variant-arm64-${sha:0:12}.zip"
    ditto -c -k --keepParent --sequesterRsrc "$LIGHTTTS_APP_OUTPUT" "$directory/$zip"
    cp docs/DIAGNOSTICS.md "$directory/START-HERE.txt"
    mkdir "$scratch/extracted-$variant"
    ditto -x -k "$directory/$zip" "$scratch/extracted-$variant"
    app="$scratch/extracted-$variant/LightTTS.app"
    bundle="$app/Contents"
    codesign --verify --deep --strict "$app"
    codesign -dvv "$app" 2>&1 | grep -Fx 'Signature=adhoc'
    [[ $(/usr/libexec/PlistBuddy -c 'Print :LightTTSRevision' "$bundle/Info.plist") == "${sha:0:12}" ]]
    [[ $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$bundle/Info.plist") == com.lighttts.app ]]
    if [[ $variant == Diagnostics ]]; then
        [[ $(/usr/libexec/PlistBuddy -c 'Print :LightTTSDiagnostics' "$bundle/Info.plist") == true ]]
    else
        ! /usr/libexec/PlistBuddy -c 'Print :LightTTSDiagnostics' "$bundle/Info.plist" &>/dev/null || exit 1
    fi
    if [[ $variant == Diagnostics ]]; then
        standard="$scratch/extracted-Standard/LightTTS.app/Contents"
        cmp "$standard/Helpers/LightTTSEngine" "$bundle/Helpers/LightTTSEngine"
        diff -qr "$standard/Frameworks" "$bundle/Frameworks"
        diff -qr "$standard/Resources" "$bundle/Resources"
        cmp "$output/Standard/LightTTS Analyzer.html" "$directory/LightTTS Analyzer.html"
    fi
    for file in MacOS/LightTTS Helpers/LightTTSEngine; do
        [[ -x $bundle/$file && $(lipo -archs "$bundle/$file") == arm64 ]]
        # Stripping symbols does not remove active environment keys.
        if LC_ALL=C grep -aEq 'LAB_(HISTORY|FAULT|STALL)|LIGHTTTS_CONTROL_PCM|SUSTAINED_PCM|SOAK_SOURCE' "$bundle/$file"; then
            echo "Unexpected hosted test controls in $file" >&2
            exit 1
        fi
        copy="$scratch/$variant-${file##*/}"
        cp "$bundle/$file" "$copy"
        codesign --remove-signature "$copy"
        if [[ $variant == Diagnostics ]]; then cmp "$scratch/Standard-${file##*/}" "$copy"; fi
    done
    printf '%s\n' "LightTTS $variant" "$sha" "Apple Silicon macOS 14.2+. Ad hoc signed, not notarized." > "$directory/BUILD.txt"
    (cd "$directory" && shasum -a 256 "$zip" "LightTTS Analyzer.html" START-HERE.txt BUILD.txt | tee SHA256SUMS && shasum -a 256 -c SHA256SUMS)
done
echo "PASS byte-identical unsigned executables, verified packaged signatures and distinct trace defaults at $sha"
