"""Add identical file-EOF and PCM integrity probes in disposable build trees."""
from pathlib import Path
import sys

app = Path(sys.argv[1]) / 'Sources/LightTTS'
capture = app / 'AudioCapture.swift'
code = capture.read_text()
anchor = 'Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)'
assert code.count(anchor) == 1
capture.write_text(code.replace(anchor, '''if file.framePosition == file.length {
                        LaunchTrace.mark("fixture-eof")
                    }
                    ''' + anchor))
# Check the samples the helper actually received, including the legacy path.
worker = app.parent/'LightTTSEngine/Helper.swift'
if not worker.exists():
    worker = worker.parent/'main.swift'
code = worker.read_text()
anchor = 'trace("helper-pcm-read-end")'
assert code.count(anchor) == 1
worker.write_text(code.replace(anchor, anchor + '''
                    if let path = ProcessInfo.processInfo.environment["LIGHTTTS_CONTROL_PCM"] {
                        let expected = try Data(contentsOf: URL(fileURLWithPath: path))
                        let same = samples.withUnsafeBytes { received in
                            expected.withUnsafeBytes { (control: UnsafeRawBufferPointer) in
                                received.count == control.count && received.count > 0
                                && memcmp(received.baseAddress!, control.baseAddress!, control.count) == 0
                            }
                        }
                        trace(same ? "pcm-verified" : "pcm-mismatch")
                    }'''))

# Distributed notifications can vanish during rapid process replacement.
# Measure the app from the same toggle handler using a process-scoped input.
controller = app / 'AppController.swift'
code = controller.read_text()
# Preserve the distinction between clipboard fallback and completion
# through the insertion service. Main used a single ambiguous label.
assert code.count('"clipboard-verified"') + code.count('"text-inserted"') == 1
label = '"clipboard-verified"' if '"delivery-finished"' in code else '"legacy-finished"'
code = code.replace('"text-inserted"', label)
anchor = '        if isTestAudio { DistributedNotificationCenter.default().addObserver'
assert code.count(anchor) == 1
controller.write_text(code.replace(anchor, '''        if isTestAudio {
            FileHandle.standardInput.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                guard !data.isEmpty else { handle.readabilityHandler = nil; return }
                precondition(data == Data([84]))
                DispatchQueue.main.async {
                    LaunchTrace.mark("fixture-command")
                    self?.testAudioToggle(Notification(name: Notification.Name("fixture")))
                }
            }
        }
''' + anchor))

# Both measured versions report actual worker selection for every call.
engine = app.parent / 'LightTTSInference/Engines.swift'
code = engine.read_text()
anchor = '        params.abort_callback_user_data = Unmanaged.passUnretained(flag).toOpaque()'
assert code.count(anchor) == 1
engine.write_text(code.replace(anchor, anchor + r'''
        fputs("LightTTS trace: whisper-workers-\(params.n_threads) mach=\(mach_absolute_time())\n", stderr)'''))
