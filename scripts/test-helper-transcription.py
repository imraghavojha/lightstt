#!/usr/bin/env python3
"""Check a complete generated sentence through the real local helper."""
import json
import math
import resource
import statistics
import os
import pathlib
import re
import select
import struct
import subprocess
import sys
import tempfile
import time
import wave

helper, wav = sys.argv[1:]
model_path = pathlib.Path.home() / 'Library/Application Support/LightTTS/Models/whisper-tiny.en'
runs = int(os.environ.get("LIGHTSTT_WARM_RUNS", "0"))
if not 0 <= runs <= 500:
    raise SystemExit("Expected 0 to 500 warm runs")
if not model_path.is_file():
    if runs or os.environ.get("LIGHTSTT_REQUIRE_MODEL") == "1":
        raise SystemExit("FAIL: required Whisper Tiny EN model is missing")
    print('SKIP: Whisper Tiny EN model is not downloaded')
    sys.exit(0)
with wave.open(wav, 'rb') as source:
    assert (source.getnchannels(), source.getsampwidth(), source.getframerate()) == (1, 2, 16000)
    data = source.readframes(source.getnframes())
    samples = struct.unpack('<' + 'h' * (len(data) // 2), data)
with tempfile.TemporaryDirectory(prefix='lighttts-transcription-') as temp:
    root = pathlib.Path(temp)
    audio = root / 'audio.pcm'
    audio.write_bytes(struct.pack('<' + 'f' * len(samples), *(s / 32768 for s in samples)))
    read_fd, write_fd = os.pipe()
    env = dict(os.environ, LIGHTTTS_REPLY_FD=str(write_fd))
    started = time.perf_counter_ns()
    process = subprocess.Popen([helper], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, pass_fds=(write_fd,), env=env, text=True)
    try:
        os.close(write_fd)
        def request(command):
            command['id'] = str(time.monotonic_ns())
            process.stdin.write(json.dumps(command) + '\n')
            process.stdin.flush()
            deadline = time.monotonic() + 120
            line = bytearray()
            while not line.endswith(b'\n'):
                remaining = deadline - time.monotonic()
                if remaining <= 0 or not select.select([read_fd], [], [], remaining)[0]:
                    raise RuntimeError('Helper timed out')
                chunk = os.read(read_fd, 4096)
                if not chunk:
                    raise RuntimeError('Helper exited')
                line.extend(chunk)
                if len(line) > 65536:
                    raise RuntimeError('Oversized reply')
            result = json.loads(line)
            assert result['id'] == command['id']
            if result.get('error'): raise RuntimeError(result['error'])
            return result
        request(dict(action='warm', model=dict(id='whisper-tiny.en', name='Whisper Tiny EN', engine='whisper')))
        load_ms = (time.perf_counter_ns() - started) / 1e6
        expected = 'the quick brown fox jumps over the lazy dog'.split()
        elapsed = []
        for trial in range(runs + 1):
            start = time.perf_counter_ns()
            result = request(dict(action='transcribe', audio=str(audio)))
            elapsed.append((time.perf_counter_ns() - start) / 1e6)
            if re.findall(r'\w+', result.get('text', '').lower()) != expected:
                raise RuntimeError(f'Unexpected transcript on trial {trial + 1}')
        process.stdin.close()
        if process.wait(timeout=10):
            raise RuntimeError('Helper exited with an error')
        print('Whisper Tiny EN: complete sentence passed')
        if runs:
            warm = sorted(elapsed[1:])
            print(json.dumps(dict(metric='helper_round_trip_ms', load_ms=load_ms,
                                  first_ms=elapsed[0], warm_count=runs, warm_ms=elapsed[1:],
                                  warm_p50=statistics.median(warm),
                                  warm_p95=warm[math.ceil(0.95 * runs) - 1],
                                  peak_rss_bytes=resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
                                  * (1 if sys.platform == 'darwin' else 1024))))
    finally:
        os.close(read_fd)
        if process.poll() is None:
            process.kill()
            process.wait()
