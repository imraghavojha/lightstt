#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
scripts/ci-model.sh
curl --retry 3 -fsSL https://github.com/ggml-org/whisper.cpp/releases/download/v1.7.5/whisper-v1.7.5-xcframework.zip -o "$tmp/w.zip"
echo "c7faeb328620d6012e130f3d705c51a6ea6c995605f2df50f6e1ad68c59c6c4a  $tmp/w.zip" | shasum -a 256 --check
unzip -q "$tmp/w.zip" -d "$tmp"
framework="$tmp/build-apple/whisper.xcframework/macos-arm64_x86_64"
clang -O2 -I "$framework/whisper.framework/Headers" -F "$framework" -framework whisper -Wl,-rpath,"$framework" scripts/measure/threads.c -o "$tmp/threads"
if [[ ${1:-} == --fixtures ]]; then
    python3 scripts/measure/fixtures.py "$tmp"
    exit
fi
say -v Samantha -r 155 -o "$tmp/in.aiff" 'The quick brown fox jumps over the lazy dog.'
afconvert "$tmp/in.aiff" "$tmp/in.wav" -f WAVE -d LEI16@16000 -c 1
python3 - "$tmp" <<'PY'
import pathlib,struct,sys,wave
p=pathlib.Path(sys.argv[1])
with wave.open(str(p/"in.wav")) as f:
    n=f.getnframes()
    v=struct.unpack("<%dh"%n,f.readframes(n))
    (p/"in.pcm").write_bytes(struct.pack("<%df"%n,*(s/32768 for s in v)))
PY
sysctl hw.physicalcpu hw.logicalcpu
"$tmp/threads" "$HOME/Library/Application Support/LightTTS/Models/whisper-tiny.en" "$tmp/in.pcm" 2>"$tmp/engine.log"
