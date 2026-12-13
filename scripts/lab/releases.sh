#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
base=6090f82c45e584e778ac696627fb43e2e1238eeb
verification=886c66ec04aaa6634c20a275f1dae2ed187683f4
previous=b2012aa8b7b4486831ee4e6dcfe49cc6db526b74
export LAB_CLOSE=true LAB_DIAGNOSTICS=0
journal="$HOME/Library/Application Support/LightTTS-Local-Traces"
[[ ! -e "$journal" && ! -L "$journal" ]]
case "$1" in
    confirmation) names=(main candidate); revisions=("$base" HEAD); export LAB_VISIBLE=1 LAB_CLOSE=false ;;
    default-series) names=(main candidate); revisions=("$base" HEAD); export LAB_VISIBLE=1 LAB_SERIES=2 LAB_CLOSE=false ;;
    diagnostic-series) names=(main candidate); revisions=("$base" HEAD); export LAB_VISIBLE=1 LAB_SERIES=2 LAB_CLOSE=false LAB_DIAGNOSTICS=1 ;;
    overhead-series) names=(twin candidate); revisions=(HEAD HEAD); export LAB_VISIBLE=1 LAB_SERIES=2 LAB_CLOSE=false LAB_DIAGNOSTICS=1 ;;
    trace-witness) names=(twin candidate); revisions=(HEAD HEAD); export LAB_VISIBLE=1 LAB_CLOSE=false LAB_DIAGNOSTICS=1 LAB_WITNESS=1 ;;
    series) names=(main candidate); revisions=("$base" HEAD); export LAB_VISIBLE=1 LAB_SERIES=2 ;;
    flip) names=(candidate main); revisions=(HEAD "$base"); export LAB_VISIBLE=1 ;;
    watchdog) names=(candidate); revisions=(HEAD); export LAB_ORIGINAL_PACING=1 ;;
    verification) names=(verification candidate); revisions=("$verification" HEAD); export LAB_VISIBLE=1 ;;
    equal) names=(twin candidate); revisions=(HEAD HEAD); export LAB_VISIBLE=1 ;;
    visible) names=(main candidate); revisions=("$base" HEAD); export LAB_VISIBLE=1 ;;
    compare) names=(candidate previous); revisions=(HEAD "$previous"); export LAB_VISIBLE=1 ;;
    legacy) names=(main verification previous); revisions=("$base" "$verification" "$previous") ;;
    pair) names=(main candidate); revisions=("$base" HEAD) ;;
    reverse) names=(candidate main); revisions=(HEAD "$base") ;;
    previous) names=(previous candidate); revisions=("$previous" HEAD) ;;
    *) exit 2 ;;
esac
if [[ ${LAB_VISIBLE:-} == 1 ]]; then
    scripts/lab/receiver.sh "$tmp"
fi
src="$tmp/source"
git worktree add --detach "$src" "$base"
clang -O2 -fobjc-arc -dynamiclib -framework AppKit -framework QuartzCore \
    scripts/lab/resources.m scripts/lab/display.m -o "$tmp/resources.dylib"
for i in "${!names[@]}"; do
    name=${names[i]}
    revision=${revisions[i]}
    sha=$(git rev-parse "$revision")
    echo "$name $sha"
    echo "$name $sha" >> "$tmp/sources.txt"
    # Reuse the identical dependency build, never the previous revision's app sources.
    mv "$src/Sources" "$tmp/old-$name"
    git archive "$revision" Package.swift Sources scripts/build-app.sh | tar -x -C "$src"
    python3 scripts/lab/check_manifest.py "$revision" "$src"
    if [[ -f "$src/Sources/LightTTSEngine/main.swift" ]]; then
        mv "$src/Sources/LightTTSEngine/main.swift" "$src/Sources/LightTTSEngine/Helper.swift"
    fi
    find "$src/Sources" -type f -exec touch {} +
    policy="$src/Sources/LightTTS/Platform/macOS/Transcription/HelperAllocation.swift"
    if [[ -f "$policy" ]]; then
        swiftc -parse-as-library "$policy" Tests/Worker/Allocation.swift -o "$tmp/policy"
        "$tmp/policy" > "$tmp/$name.policy"
        grep -qx uncached "$tmp/$name.policy"
    else
        echo inherited > "$tmp/$name.policy"
    fi
    python3 scripts/lab/observe.py "$src"
    app="$tmp/$name.app"
    variant=Standard
    if [[ $name == candidate && $LAB_DIAGNOSTICS == 1 ]]; then variant=Diagnostics; fi
    echo "$variant" > "$tmp/$name.variant"
    if [[ $name == candidate && ${names[0]} == twin ]]; then
        # Isolate policy overhead with identical staged code, including the helper.
        ditto "$tmp/twin.app" "$app"
        if [[ $variant == Diagnostics ]]; then
            /usr/libexec/PlistBuddy -c 'Add :LightTTSDiagnostics bool true' "$app/Contents/Info.plist"
        fi
    else
        LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 LIGHTTTS_VARIANT="$variant" "$src/scripts/build-app.sh"
    fi
    if [[ $variant == Diagnostics ]]; then
        [[ $(/usr/libexec/PlistBuddy -c 'Print :LightTTSDiagnostics' "$app/Contents/Info.plist") == true ]]
    else
        ! /usr/libexec/PlistBuddy -c 'Print :LightTTSDiagnostics' "$app/Contents/Info.plist" &>/dev/null || exit 1
    fi
    if /usr/libexec/PlistBuddy -c 'Print :LightTTSRevision' "$app/Contents/Info.plist" &>/dev/null; then
        # The scratch checkout contributes dependencies only, not the packaged revision.
        /usr/libexec/PlistBuddy -c "Set :LightTTSRevision ${sha:0:12}" "$app/Contents/Info.plist"
    fi
    domain="com.lighttts.measure.$name"
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $domain" "$app/Contents/Info.plist"
    codesign --force --deep --sign - "$app"
    codesign --verify --deep --strict "$app"
    if [[ ${LAB_VISIBLE:-} == 1 ]]; then
        defaults write "$domain" autoPaste -bool true
        defaults write "$domain" restoreClipboard -bool true
        defaults write "$domain" sendOnShift -bool false
    else
        defaults write "$domain" autoPaste -bool false
    fi
    defaults write "$domain" closeAfterTranscription -bool "$LAB_CLOSE"
    defaults write "$domain" recordingWindow -string Mini
    defaults write "$domain" soundEffects -string Off
    defaults write "$domain" keepModelLoaded -bool true
    [[ $(defaults read "$domain" keepModelLoaded) == 1 ]]
    [[ $(defaults read "$domain" soundEffects) == Off ]]
    [[ $(defaults read "$domain" recordingWindow) == Mini ]]
    if [[ $LAB_CLOSE == true ]]; then close=1; else close=0; fi
    [[ $(defaults read "$domain" closeAfterTranscription) == "$close" ]]
done
cd "$tmp"
python3 - <<'PY'
from pathlib import Path
import json
rows = [line.split() for line in Path("sources.txt").read_text().splitlines()]
Path("source-revisions.json").write_text(json.dumps(dict(rows)))
PY
python3 "$root/scripts/lab/fixtures.py"
python3 -u "$root/scripts/lab/releases.py" "${names[@]}" | tee "$tmp/aggregate.log"
files=("$tmp/aggregate.log")
if [[ ${LAB_SERIES:-1} == 2 ]]; then
    # Reuse the signed binaries, model, controls and exact input bytes.
    # Each half has its own new receiver, apps, histories and helpers.
    LAB_INDEX=1 python3 -u "$root/scripts/lab/releases.py" candidate "${names[0]}" | tee "$tmp/reverse.log"
    files+=("$tmp/reverse.log")
fi
if [[ $LAB_DIAGNOSTICS == 1 ]]; then
    if [[ $1 == trace-witness ]]; then
        node "$root/scripts/trace/witness.js" "$journal" 1 2
        exit 0
    fi
    node "$root/scripts/trace/witness.js" "$journal" 48 150
else
    [[ ! -e "$journal" && ! -L "$journal" ]]
fi
if [[ ${LAB_VISIBLE:-} == 1 ]]; then
    for file in "${files[@]}"; do
        python3 "$root/scripts/lab/report_test.py" "$file"
    done
    python3 "$root/scripts/lab/report.py" --require-manifest "${files[@]}" >> "$GITHUB_STEP_SUMMARY"
fi
if [[ "$1" == legacy ]]; then
    # Independent original pacing regression, intentionally fails on an aborted recording.
    LAB_ORIGINAL_PACING=1 python3 -u "$root/scripts/lab/releases.py" main
fi
