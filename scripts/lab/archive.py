"""New process per run. Measure encoding work before validating the saved data."""
import json
import select
import subprocess
from resources import report, rounded, sample, summary

for duration, trials in [(3,80), (15,40), (60,24), (300,10), (900,6)]:
    expected = None
    for i, mode in enumerate(['before','after','after','before']):
        with subprocess.Popen(['./compare',mode,str(duration),str(trials)],
                              stdin=subprocess.PIPE,stdout=subprocess.PIPE) as process:
            def read():
                if not select.select([process.stdout],[],[],90)[0]:
                    process.kill()
                    raise TimeoutError(mode)
                return process.stdout.readline().strip()
            assert read() == b'READY'
            start = sample(process.pid)
            process.stdin.write(b'begin\n')
            process.stdin.flush()
            kind, check, times = read().split(b' ',2)
            end = sample(process.pid)
            assert kind == b'DONE'
            if expected is None:
                expected = check
            assert expected == check
            process.stdin.write(b'verify\n')
            process.stdin.flush()
            assert process.wait(timeout=30) == 0
            latency, = summary([[t] for t in json.loads(times)])
            report(f'archive.{duration}.{i}.{mode}',dict(
                wall_ms=latency, cpu_ms=round((end[0]-start[0])/trials,4),
                baseline=rounded(start[4:7]),end=rounded(end[4:7]),
                additional_peak=round(end[5]-start[4],3),
                written=round((end[8]-start[8])/trials,4)))
