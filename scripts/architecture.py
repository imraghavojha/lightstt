#!/usr/bin/env python3
"""Fail at the boundary where a new dependency or duplicate owner is introduced."""
from pathlib import Path
import re

sources = Path('Sources')
app = sources/'LightTTS'
runtime = sources/'LightTTSRuntime'
for path in runtime.rglob('*.swift'):
    imports = set(re.findall(r'\bimport\s+(\w+)', path.read_text()))
    allowed = {'Foundation'}
    if path == runtime/'Insertion/TranscriptPasteboardItem.swift':
        allowed.add('AppKit')
    if imports - allowed:
        raise SystemExit(f'{path}: platform imports belong in the native bridge')

def forbid(path, patterns):
    for pattern in patterns:
        if re.search(pattern, path.read_text()):
            raise SystemExit(f'{path}: unexpected ownership of {pattern}')

forbid(app/'AppController.swift', [
    'SMAppService', 'AVAudioEngine\\(', 'NSPanel\\(', 'RecordingPanel\\(', 'NSPasteboard',
    r'ModelStore\.(download|delete|import)', r'URLSession\.', r'CloudKeychain\.save',
    'HistoryPersistence\\(', 'nonisolated\\(unsafe\\)', 'pushOwnsRecording', 'mouseOwnsRecording',
    r'\b(AVAudioPlayer|HistoryArchive|RecordingWAV)\b', r'\b(archive|historyPlayer|segmentStop)\b',
    r'\b(history|entries)\s*(?:\.\s*(insert|remove|append)|=(?!=))', r'\bmodelSession\.historyRequest',
    r'\bengine\.transcribe\(', r'\bAudioProcessing\.apply\(', r'\binsertionService\.deliver\(',
    r'\b(panelDeadline|RecordingSession\(|Timer\(|Task\.sleep\()',
    r'\binput\.stop\(', r'\b(CapturePackets|AudioOutputUnit\w*|HALInput|MicrophoneStream)\b',
    r'\b(stoppedTake|abortInference|withExtendedLifetime)\b',
    r'\bsession\.(transcribe|claimDelivery|modelStage)\(', r'\bprocessing\s*[:=]',
    r'\bgeneration\s*\+=', r'\bstate\s*=\s*"',
])
forbid(app/'Recording/StoppedTake.swift', [
    r'\b(HistoryArchive|HistoryPersistence|NSPasteboard|NSPanel|HelperEngine|AppController)\b',
    r'\b(session|modelSession)\.',
])
forbid(app/'Recording/TakeProcessor.swift', [
    r'\b(HistoryArchive|HistoryPersistence|NSPasteboard|NSPanel|HelperEngine|AppController)\b',
    r'\b(UserDefaults|NotificationCenter|Timer|ProcessInfo|AudioCapture|CapturedAudio)\b',
])
# The public PCM16k.samples compatibility view can copy the whole take.
# Live consumers share a bounded read-only borrow through withSamples.
for path in ('Recording/TakeProcessor.swift', 'Recording/StoppedTake.swift', 'AudioCapture.swift', 'AppController.swift',
             'Platform/macOS/Transcription/HelperEngineClient.swift', 'HelperEngine.swift',
             'History/HistoryLibrary.swift'):
    forbid(app/path, [r'\.samples\b'])
for path in (app/'Views').rglob('*.swift'):
    forbid(path, [r'SMAppService', r'InputDevice\.(available|systemDefault)', r'AudioUnit(Set|Get)Property',
                  r'\bHelperEngine\(', r'\bHistoryPersistence\('])
# There must be exactly one clipboard writer. A second direct write can
# overwrite or be overwritten by a pending restoration.
for path in app.rglob('*.swift'):
    if path != app/'Platform/macOS/Insertion/ClipboardSession.swift':
        forbid(path, [r'\.(?:writeObjects|clearContents)\s*\('])
forbid(runtime/'Support/Diagnostics.swift', [
    r'\brecord\([^)]*\b(String|Data|Error|URL|Any)\b', 'UserDefaults', 'ProcessInfo',
    r'\b(print|NSLog|fputs)\(',
])
print('PASS native boundaries, single lifecycle owner and diagnostic input types')
