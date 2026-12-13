#!/bin/bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_ENVIRONMENT:-} == github-hosted ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
test -x "$chrome"
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
    $(find Sources/LightTTSRuntime -name '*.swift') \
    -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
cat > "$tmp/editor.html" <<'HTML'
<!doctype html><title>LightTTS local paste check</title>
<div role="textbox" aria-label="Editor" contenteditable="true" id="prompt-textarea" autofocus><p><br></p></div>
<script>
const editor = document.querySelector('div');
editor.focus();
let pastes = 0;
editor.onpaste = () => ++pastes;
editor.oninput = () => {
    document.title = pastes === 1 && editor.innerText.trim() === 'LightTTS paste check' ? 'PASS' : 'FAIL';
};
</script>
HTML
for mode in normal unavailable; do
    echo "Testing Chrome with $mode system-wide focus"
    cp Sources/LightTTS/FocusTarget.swift "$tmp/FocusTarget.swift"
    if [[ $mode == unavailable ]]; then
        # Exercise the macOS 27 failure even on runners with a working global query.
        sed -i '' 's/expected: pid, status: status, systemPID: systemPID/expected: pid, status: .cannotComplete, systemPID: nil/' "$tmp/FocusTarget.swift"
        grep -q 'status: .cannotComplete' "$tmp/FocusTarget.swift"
    fi
    swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
        Sources/LightTTS/Platform/macOS/Insertion/*.swift "$tmp/FocusTarget.swift" \
        Tests/Hosted/ChromePaste.swift -o "$tmp/Publisher"
    "$chrome" --user-data-dir="$tmp/$mode" --disable-background-networking --no-first-run \
        --no-default-browser-check --disable-sync --disable-extensions --disable-component-update \
        --disable-search-engine-choice-screen --force-renderer-accessibility --new-window "file://$tmp/editor.html" &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || true' EXIT
    "$tmp/Publisher" "$pid"
    kill "$pid"
    wait "$pid" || true
    trap - EXIT
done
