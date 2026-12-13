"""Paced file source with the real recording archive, unique per-process history and a private test pipe."""
from pathlib import Path
import re
import os
import subprocess
import sys


root = Path(sys.argv[1])
subprocess.run([sys.executable, Path(__file__).parent.parent / 'measure/observe.py', root], check=True)
# Read back the child policy from inside each real helper, including controls.
worker = root / "Sources/LightTTSEngine/Helper.swift"
anchor = 'trace("helper-pcm-read-start")'
code = worker.read_text()
assert code.count(anchor) == 1
worker.write_text(code.replace(anchor, 'trace(ProcessInfo.processInfo.environment["MallocLargeCache"] == "0" ? "heap-uncached" : "heap-inherited")\n                    ' + anchor))
controller = root / 'Sources/LightTTS/AppController.swift'
code = controller.read_text()
if os.getenv("LAB_PARENT") == "1":
    anchor = 'LaunchTrace.mark("catalog-ready")'
    assert code.count(anchor)==1
    code = code.replace(anchor, """let env = ProcessInfo.processInfo.environment
            precondition(env["PROBE_APP_CACHE"] == (env["MallocLargeCache"] ?? "absent"))
            precondition(env["MallocSpaceEfficient"] == nil)
            """ + anchor)
# A confirmation can still be visible at the next Start. The last orderFront
# can be the *next* confirmation. Check the initial request in both cases.
start = 'LaunchTrace.mark("recording-start-request")'
assert code.count(start) == 1
offset = code.index('showPanel()', code.index(start)) + len('showPanel()')
code = code[:offset] + '''
        precondition(recordingPanelVisible)
        LaunchTrace.mark("fixture-start-panel")''' + code[offset:]
code, n = re.subn(r'(?:self\.)?isTestAudio \? nil : rawSamples', 'rawSamples', code)
assert n == 1, 'missing history fixture switch'
controller.write_text(code)
library = controller.parent / 'History/HistoryLibrary.swift'
if not library.exists():
    library = controller
code, n = re.subn(r'FileManager\.default\.temporaryDirectory\.appendingPathComponent\(\s*"LightTTS-Fixture", isDirectory: true\)',
                  'URL(fileURLWithPath: ProcessInfo.processInfo.environment["LAB_HISTORY"]!, isDirectory: true)',
                  library.read_text())
assert n == 1, 'history location'
library.write_text(code)
code = controller.read_text()
old = 'precondition(data == Data([84]))'
assert code.count(old) == 1
code = code.replace(old, '''if data == Data([85]) {
                    DispatchQueue.main.async {
                        self?.unloadEngine()
                        LaunchTrace.mark("fixture-unload")
                    }
                    return
                }
                if data == Data([81]) {
                    // The delegate replies from a MainActor task. Let the dispatch
                    // callback return before AppKit enters its termination loop.
                    RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
                    return
                }
                ''' + old)
if "func unloadEngine(" not in code:
    assert code.count("self?.unloadEngine()")==1
    code=code.replace("self?.unloadEngine()", "self?.modelSession.engine.invalidate(modelID: nil)")
controller.write_text(code)

# App Nap coalesces successive relative sleeps in a background app. Pace the same
# chunks to absolute sample offsets instead. Keep the original paced path accessible
# for a separate regression test of the baseline's 30 s startup watchdog.
capture = root / 'Sources/LightTTS/AudioCapture.swift'
code = capture.read_text()
anchor = 'while let self {'
assert code.count(anchor) == 1
code = code.replace(anchor, '''let began = ProcessInfo.processInfo.systemUptime
                let relative = ProcessInfo.processInfo.environment["LAB_ORIGINAL_PACING"] == "1"
                LaunchTrace.mark("fixture-source-start")
                ''' + anchor)
anchor = 'Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)'
assert code.count(anchor) == 1
code = code.replace(anchor, '''if relative {
                        ''' + anchor + '''
                    } else {
                        let due = began + Double(file.framePosition) / 16000
                        let remaining = due - ProcessInfo.processInfo.systemUptime
                        if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
                    }''')
capture.write_text(code)
code = controller.read_text()
anchor = 'self.fail(message)'
assert code.count(anchor) == 1
controller.write_text(code.replace(anchor, 'LaunchTrace.mark("fixture-watchdog"); ' + anchor))


if os.getenv('LAB_VISIBLE') == '1':
    # Both releases must address this exact hosted, synthetic receiver.
    # An unexpected target or missing preflight is an experiment failure.
    assert os.environ['RUNNER_ENVIRONMENT'] == 'github-hosted'
    focus = root/'Sources/LightTTS/FocusTarget.swift'
    code = focus.read_text()
    candidates = ['keyDown.post(tap: .cgAnnotatedSessionEventTap)', 'keyDown.postToPid(pid)']
    anchor, = [line for line in candidates if line in code]
    assert code.count(anchor) == 1
    focus.write_text(code.replace(anchor, '''precondition(
            AXIsProcessTrusted() && CGPreflightPostEventAccess()
            && String(self.pid) == ProcessInfo.processInfo.environment["LAB_RECEIVER_PID"]
            && NSRunningApplication(processIdentifier:self.pid)?.bundleIdentifier == "test.lighttts.receipts"
            && NSWorkspace.shared.frontmostApplication?.processIdentifier == self.pid)
        LaunchTrace.mark("fixture-post")
        ''' + anchor))
