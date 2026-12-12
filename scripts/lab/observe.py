"""Paced file source with the real recording archive, unique per-process history and a private test pipe."""
from pathlib import Path
import re
import subprocess
import sys


root = Path(sys.argv[1])
subprocess.run([sys.executable, Path(__file__).parent.parent / 'measure/observe.py', root], check=True)
controller = root / 'Sources/LightTTS/AppController.swift'
code = controller.read_text()
code, n = re.subn(r'(?:self\.)?isTestAudio \? nil : rawSamples', 'rawSamples', code)
assert n == 1, 'missing history fixture switch'
old = 'FileManager.default.temporaryDirectory.appendingPathComponent("LightTTS-Fixture", isDirectory: true)'
assert code.count(old) == 1
code = code.replace(old, 'URL(fileURLWithPath: ProcessInfo.processInfo.environment["LAB_HISTORY"]!, isDirectory: true)')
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
controller.write_text(code)
