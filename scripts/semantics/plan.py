import os, subprocess, time, json
from receiver import Receiver

assert os.environ["EDIT_GUEST"] == "VirtualMac" and os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"


def launch(*args):
    p = object.__new__(Receiver)
    p.process = subprocess.Popen(
        args, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0
    )
    p.pid = p.expect("online")
    assert p.pid == p.process.pid
    return p


a = launch("./Control.app/Contents/MacOS/Editor")
b = launch("./Probe", str(a.pid))
try:
    failures = [0, 0, 0]
    total = [0, 0, 0]
    for t in range(2):
        for i in range(16):
            for action in [0, 1, 2] if t == 0 else [2, 1, 0]:
                code = i + 16 * action
                assert a.expect("ready", bytes([code])) == code
                began = b.expect("began", bytes([code]))
                status = b.expect("submitted")
                time.sleep(0.20)
                stamp = a.expect("stamp", bytes([128 + code]))
                row = [a.expect("v" + str(k)) for k in range(7)]
                valid, selection, guarded, count, paste, enabled, recovered = row
                accepted = int(i < 8)
                parity = (
                    valid
                    and selection
                    and guarded > 0
                    and enabled == accepted
                    and count == accepted
                    and recovered
                    and (paste == int(action == 0))
                )
                failures[action] += int(not parity)
                total[action] += 1
                print(
                    "LAB edit.parity",
                    json.dumps(
                        [t, code, status, *row, round((stamp - began) / 1e6, 4) if stamp else None]
                    ),
                )
    print("LAB edit.summary", json.dumps([total, failures]))
    for child in [a, b]:
        child.process.stdin.write(bytes([255]))
        assert child.process.wait(timeout=5) == 0
    assert total == [32] * 3 and failures == [0] * 3
finally:
    for child in [a, b]:
        if child.process.poll() is None:
            child.process.kill()
            child.process.wait()
