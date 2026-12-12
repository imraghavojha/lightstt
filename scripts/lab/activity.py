"""Apply the per-process treatment only to a temporary checkout."""

from pathlib import Path
import os, sys

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
root = Path(sys.argv[1]) / "Sources/LightTTS"
assert root.resolve() != Path("Sources/LightTTS").resolve()


def add(file, tag, addition):
    p = root / file
    s = p.read_text()
    assert s.count(tag) == 1, tag
    p.write_text(s.replace(tag, tag + "\n" + addition))


add(
    "Platform/macOS/Transcription/HelperLauncher.swift",
    "var environment = ProcessInfo.processInfo.environment",
    """
        let assignment = environment["SCHEDULER_TRIAL"]!
        environment["MallocSpaceEfficient"] = assignment == "engine" ? "1":nil
        environment["MallocLargeCache"] = assignment == "uncached" ? "0":nil
        LaunchTrace.mark(environment["MallocSpaceEfficient"] == "1" ? "helper-compact":(environment["MallocLargeCache"] == "0" ? "helper-uncached":"helper-stock"))
        LaunchTrace.mark(getenv("MallocSpaceEfficient") != nil ? "application-compact":"application-stock")""",
)
add(
    "../LightTTSEngine/Helper.swift",
    'trace("helper-pcm-read-end")',
    """                    trace(getenv("MallocSpaceEfficient") != nil ? "child-compact":(getenv("MallocLargeCache") != nil ? "child-uncached":"child-stock"))""",
)
