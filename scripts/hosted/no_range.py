"""A slow receiver with no accessible insertion range must still read each value."""

import json
import os
import re
import subprocess
import sys

assert __debug__ and os.environ["LAB_NO_RANGE"] == "1"
assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")

failures = []
passed = 0
for index in range(3):
    for mode, count in [("senddeferred", 1), ("burst", 2)]:
        for restore in (0, 1):
            output = subprocess.run(
                sys.argv[1:],
                env=dict(os.environ, LAB_PASTE=mode, LAB_NO_RESTORE=str(1 - restore)),
                timeout=20,
                capture_output=True,
            )
            seen = {}
            for line in output.stdout.splitlines():
                if re.fullmatch(rb"LAB paste\.[a-z]+ [\[\]0-9, ]+", line):
                    _, key, value = line.decode().split(maxsplit=2)
                    print(line.decode(), flush=True)
                    assert key not in seen or key == "paste.fault"
                    seen[key] = json.loads(value)
            if (
                output.returncode
                or seen.get("paste.queued") != [count, count, 0, 1, 1, 0]
                or seen.get("paste.evidence") != [0, count, 0, count, restore]
            ):
                failures.append([index, count, restore])
            else:
                passed += 1
print("LAB missing.summary", [passed, len(failures)])
assert passed == 12 and not failures, failures
