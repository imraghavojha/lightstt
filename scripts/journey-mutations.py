"""Compile real, isolated defects and require a specific failing journey."""
from pathlib import Path
import subprocess
import sys

root = Path(sys.argv[1])
files = [Path(name) for name in sys.argv[2:]]
changes = [
    ('LiveCapture.swift', 'if recording(id) { observe(.ready) }',
     'observe(.ready)', 'event for a replaced recording'),
    ('RecordingLifecycle.swift', 'return generation == id && stage == expected && revision == stamp',
     'return true', 'late authorization'),
    ('StoppedTake.swift', 'guard !retired, !saved else', 'guard !retired else',
     'lost or duplicate history'),
    ('TakeProcessor.swift', 'let saved = take.retire(recover: recover)',
     'let saved = take.retire(recover: false)', 'unexpected processing failure'),
    ('CaptureService.swift', 'self.draining = nil\n            finished.completion(',
     'finished.completion(', 'second or late drain'),
    ('TranscriptionService.swift', 'deferredSelection = Selection(configuration: configuration)',
     'deferredSelection = nil', 'deferred model was lost'),
    ('CaptureContracts.swift', 'timingGap = driver.timingGap', 'timingGap = .none',
     'lost capture timing evidence'),
    ('MediaPauseSession.swift', 'if reply && observe("playing", for: player)', 'if reply',
     'resume unobserved'),
]
if not __debug__:
    sys.exit("Journey tests require Python assertions")
for name, old, new, reason in changes:
    source, = [path for path in files if path.name == name]
    assert old != new and source.read_text().count(old) == 1, (name, reason)

for name, old, new, reason in changes:
    source, = [path for path in files if path.name == name]
    directory = root / name.replace('.swift', '')
    directory.mkdir()
    modified = directory / name
    code = source.read_text()
    assert code.count(old) == 1
    modified.write_text(code.replace(old, new))
    test = directory / 'test'
    subprocess.run(['swiftc', '-whole-module-optimization', '-Onone', '-parse-as-library',
                    *[modified if path == source else path for path in files], '-o', test],
                   timeout=120, check=True)
    result = subprocess.run([test, '--count', '500'], timeout=30, capture_output=True)
    if result.returncode != 1 or reason.encode() not in result.stderr:
        sys.exit(f'Unexpected mutation outcome for {name} {result.returncode} '
                 + result.stderr[:400].decode(errors='replace'))
    print('Rejected mutation in', name, result.stderr.decode().strip(), flush=True)
