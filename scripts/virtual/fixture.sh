#!/bin/bash
# Only an ephemeral macOS Actions image. No signing/trust defaults, permissions,
# system route or privacy grants are set. Never run on a workstation.
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted ]]
[[ "$(uname -m)" == arm64 && "$(sysctl -n hw.model)" == VirtualMac* ]]
target=/Library/Audio/Plug-Ins/HAL/LightTTSFixture.driver
[[ ! -e $target ]]
tmp=$(mktemp -d)
driver="$tmp/LightTTSFixture.driver"
binary="$driver/Contents/MacOS/LightTTSFixture"
mkdir -p "$driver/Contents/MacOS"
pin=633e0f70203edd87d320fc5a3cae901e1363aac5
src="$tmp/aspl"
git init -q "$src"
git -C "$src" fetch -q --depth=1 https://github.com/gavv/libASPL.git "$pin"
git -C "$src" checkout --quiet --detach FETCH_HEAD
test "$(git -C "$src" rev-parse HEAD)" = "$pin"
if [[ ${1:-} == speech ]]; then
    python3 scripts/virtual/sentence.py "$tmp"
fi
levels=0
if [[ ${1:-} == levels ]]; then levels=1; fi
profile=0
rate=0
if [[ ${1:-} == rate ]]; then profile=1; rate=1; fi
if [[ ${1:-} == profile ]]; then profile=1; fi
# Build the pinned library and this test source directly. No upstream install scripts.
clang++ -fblocks -DLIGHTTTS_RAW="${RAW_AUDIT:-0}" -DLIGHTTTS_RATE="$rate" -DLIGHTTTS_LEVELS="$levels" -DLIGHTTTS_PROFILE="$profile" -Wno-reorder-init-list -std=c++17 -O1 -bundle -framework CoreAudio -framework CoreFoundation \
    -I"$tmp" -I"$src/include" "$src"/src/*.cpp Tests/VirtualInput/Signal.cpp -o "$binary"
swiftc Tests/VirtualInput/Check.swift -o "$tmp/check"
python3 - "$driver/Contents/Info.plist" <<'PY'
import sys,plistlib
uid="FDDB43FB-1C05-4DE4-9AAF-26987A1DD728"
spec=dict(CFBundleName="LightTTSFixture",CFBundleExecutable="LightTTSFixture",
          CFBundleIdentifier="org.lighttts.ci.signal",CFBundlePackageType="BNDL",
          CFBundleVersion="1.0",CFBundleShortVersionString="1.0",
          CFPlugInFactories={uid:"CreateSignal"},
          CFPlugInTypes={"443ABAB8-E7B3-491A-B985-BEB9187030DB":[uid]},
          AudioServerPlugIn_MachServices=[],sandboxSafe=True)
with open(sys.argv[1],"wb") as f:plistlib.dump(spec,f)
PY
codesign --force -s - "$driver"
codesign --verify --strict "$driver"
# The standard HAL directory belongs to the disposable image. Add only a
# new test bundle, never replace any driver or run the build as root.
[[ ! -e $target ]]
sudo -n /bin/cp -R "$driver" "$target"
# Core Audio enumerates HAL bundles at startup. Reload only the service
# in this fresh VM, before any client or test is running.
sudo -n /bin/launchctl kickstart -k system/com.apple.audio.coreaudiod
for n in {1..25}; do
    if "$tmp/check" "${1:-}"; then exit 0; fi
    sleep 1
done
echo "Fixture was not registered" >&2
exit 3
