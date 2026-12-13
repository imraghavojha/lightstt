#!/usr/bin/env python3
"""Check a complete generated sentence through the real local helper."""
import json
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

helper, wav, *output = sys.argv[1:]
model_path = pathlib.Path.home() / 'Library/Application Support/LightTTS/Models/whisper-tiny.en'
if not model_path.is_file():
    raise SystemExit("Required Whisper Tiny EN model missing")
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
    with os.fdopen(read_fd) as replies, subprocess.Popen([helper], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, pass_fds=(write_fd,), env=env, text=True) as process:
        os.close(write_fd)
        def request(command):
            command['id'] = str(time.monotonic_ns())
            process.stdin.write(json.dumps(command) + '\n')
            process.stdin.flush()
            if not select.select([replies], [], [], 120)[0]:
                raise RuntimeError('Helper timed out')
            line = replies.readline()
            if not line: raise RuntimeError('Helper exited')
            result = json.loads(line)
            assert result['id'] == command['id']
            if result.get('error'): raise RuntimeError(result['error'])
            return result
        request(dict(action='warm', model=dict(id='whisper-tiny.en', name='Whisper Tiny EN', engine='whisper')))
        result = request(dict(action='transcribe', audio=str(audio)))
        if output:
            pathlib.Path(output[0]).write_bytes(result.get('text', '').encode())
        words = re.findall(r'\w+', result.get('text', '').lower())
        expected = 'the quick brown fox jumps over the lazy dog'.split()
        if not any(words[i:i + len(expected)] == expected for i in range(len(words))):
            mismatches = [i for i, word in enumerate(expected) if words[i:i+1] != [word]]
            raise RuntimeError(f"Incomplete sentence. Word count {len(words)}, differing positions {mismatches}")
        print('Whisper Tiny EN: complete sentence passed')
        process.stdin.close()
        process.wait(timeout=10)
