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
            assert sender.expect("handoff", bytes([144 + mode])) == mode
            ack(b, 7)
            Path("switched").touch()
            warning = sender.expect("warned")
            print("LAB recipient.warning", [trial,mode,warning])
            publication = sender.expect("posted")
            assert sender.expect("ack") == 144 + mode
            time.sleep(0.15)
            seen = []
            for p in hosts:
                route = p.expect("route", bytes([128 + mode]))
                print("LAB recipient.route",[trial,mode,len(seen),route])
                seen.append(p.expect("receipt"))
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
