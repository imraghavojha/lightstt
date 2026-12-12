"""Silent inspection only. Neither command touches media state or emits identifiers."""
from pathlib import Path
import resource
import select
import subprocess
import time
from resources import delta, report, sample, summary

old = Path('AudioSettings.swift').read_text().split('static let nowPlayingScript = """')[1].split('"""')[0]
assert "MRNowPlayingRequest" in old and 'SendCommand' not in old


def cost():
    u = resource.getrusage(resource.RUSAGE_CHILDREN)
    return (u.ru_stime + u.ru_utime) * 1000


with subprocess.Popen(['./activity'], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as tool:
    time.sleep(.4)
    handled = 0
    missing = 0
    results = []
    old_results = []
    for i in range(40):
        before = sample(tool.pid)
        tool.stdin.write(b'x\n')
        tool.stdin.flush()
        assert select.select([tool.stdout], [], [], 5)[0]
        activity, nanos = tool.stdout.readline().split()
        assert activity in (b'idle', b'inUse', b'unavailable')
        missing += activity == b'unavailable'
        handled += activity == b'idle'
        results.append([int(nanos)/1e6] + delta(before, sample(tool.pid)))
        usage = cost()
        t = time.monotonic()
        process = subprocess.run(['/usr/bin/osascript', '-l', 'JavaScript', '-e', old],
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=4)
        old_results.append([(time.monotonic()-t)*1000, cost()-usage, process.returncode != 0])
    tool.stdin.close()
    assert tool.wait(timeout=5) == 0
    report('old_wall_cpu_error', [summary(old_results), sum(r[2] for r in old_results)])
    report('coreaudio_wall_resources', [results[0], summary(results[1:])])
    report('observed_idle_unavailable_total', [handled, missing, len(results)])
    assert missing == 0, 'Core Audio process status unavailable'
