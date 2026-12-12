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
