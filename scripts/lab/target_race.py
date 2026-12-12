"""Exercise a cross-application switch at the Swift/OS boundary. Hosted VM only."""

from pathlib import Path
import os
import subprocess
import time
from receiver import Receiver

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")


def start(*args):
    peer = object.__new__(Receiver)
    peer.process = subprocess.Popen(
        args, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0
    )
    peer.pid = peer.expect("online")
    assert peer.pid == peer.process.pid
    return peer


hosts, bad = [], []
try:
    for name in ("Target", "Other"):
        hosts.append(start(f"./{name}.app/Contents/MacOS/Receiver"))
    a, b = hosts
    sender = start("./Publisher", str(a.pid))
    peers = [*hosts, sender]
    for trial in range(10):
        for mode in range(3):

            def ack(peer, k):
                assert peer.expect("ack", bytes([16 * k + mode])) == 16 * k + mode

            Path("switched").unlink(missing_ok=True)
            ack(a, 1)
            ack(sender, 2)
            if mode == 2:
                print("LAB recipient.action", sender.expect("method", bytes([146])))
                assert sender.expect("handoff") == mode
            else:
                assert sender.expect("handoff", bytes([144 + mode])) == mode
            ack(b, 7)
            Path("switched").touch()
            if mode != 0:
                # The return handoff has already occurred when mode == 2.
                if mode == 1: print("LAB recipient.action", sender.expect("method"))
            publication = sender.expect("posted")
            assert sender.expect("ack") == 144 + mode
            time.sleep(0.15)
            seen = []
            for p in hosts:
                seen.append(p.expect("receipt", bytes([128 + mode])))
                assert p.expect("ack") == 128 + mode
            # Each control reports Return count, paste count and exact final text.
            row = [publication, *seen]
            print("LAB recipient.swap", [trial, mode, *row], flush=True)
            if row != [[0, 0, 0], [10, 11, 0], [11, 111, 0]][mode]:
                bad.append([trial, mode])
    for p in peers:
        p.process.stdin.write(bytes([255]))
        assert p.process.wait(timeout=10) == 0
    print("LAB recipient.complete", [30, len(bad)])
    assert not bad, bad
finally:
    for peer in locals().get("peers", hosts):
        if peer.process.poll() is None:
            peer.process.kill()
            peer.process.wait()
