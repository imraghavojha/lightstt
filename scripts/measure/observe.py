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
helper = app / 'HelperEngine.swift'
code = helper.read_text()
anchor = 'LaunchTrace.mark("pcm-write-end")'
assert code.count(anchor) == 1
helper.write_text(code.replace(anchor, anchor + '''
        if let path = ProcessInfo.processInfo.environment["LIGHTTTS_CONTROL_PCM"] {
            let expected = try Data(contentsOf: URL(fileURLWithPath: path))
            let received = try Data(contentsOf: audio)
            LaunchTrace.mark(received == expected ? "pcm-verified" : "pcm-mismatch")
        }'''))

# Distributed notifications can vanish during rapid process replacement.
# Measure the app from the same toggle handler using a process-scoped input.
controller = app / 'AppController.swift'
code = controller.read_text()
# Normalize legacy trace spelling for both benchmark readers. Their finish
# timestamp comes from the separate text view, never from this marker.
assert code.count('"clipboard-verified"') + code.count('"text-inserted"') == 1
code = code.replace('"clipboard-verified"', '"text-inserted"')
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
