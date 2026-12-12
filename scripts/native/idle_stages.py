"""External subintervals for the same 600 s interval, no target polling or event until after."""
import ctypes as c
from collections import defaultdict
import re
import select
import subprocess
import time
from resources import probe, report, delta, sample

def context(pid):
    out=(c.c_uint64*8)()
    assert probe.context(pid,out)==0
    return list(out)

modes=['foundation','application','stock','symbol','drawn','symbol-panel','drawn-panel','manual-panel']
apps={}
stages=defaultdict(list)
samples=defaultdict(list)
try:
    for group,order in enumerate([modes,modes[::-1]]):
        for mode in order:
            child=apps[mode+str(group)]=subprocess.Popen(['./idle',mode],stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                                                         stderr=subprocess.DEVNULL)
            assert select.select([child.stdout],[],[],10)[0]
            assert child.stdout.readline().strip()==b'ready', (mode,child.poll())
    sleeper=subprocess.Popen(['/bin/sleep','680'])
    sleep0=sample(sleeper.pid)
    marks = [0,1,3,5,10,20,30,60,120,240,360,480,600]
    report('idle.intervals',marks)
    t=time.monotonic()
    try:
        for sec in marks:
            time.sleep(max(0,t+sec-time.monotonic()))
            for key,app in apps.items():
                samples[key].append(sample(app.pid))
                stages[key].append(context(app.pid))
        report('idle.total',time.monotonic()-t)
        report('idle.sleeper',delta(sleep0,sample(sleeper.pid)))
    finally:
        sleeper.terminate()
        sleeper.wait()
    for key,app in apps.items():
        rows,extra=samples[key],stages[key]
        report('idle.'+key,dict(total=delta(rows[0],rows[-1]),system=[b-a for a,b in zip(extra[0],extra[-1])],
            segments=[delta(a,b)[:3] for a,b in zip(rows,rows[1:])]))
    for key,app in apps.items():
        start=time.monotonic()
        out,_=app.communicate(input=bytes([84]),timeout=8)
        assert app.returncode == 0 and re.fullmatch(rb'OK [0-9 ]+\n',out),key
        report('event.'+key,[*map(int,out.split()[1:]),round((time.monotonic()-start)*1000,2)])
finally:
    for app in apps.values():
        if app.poll() is None:
            app.terminate()
            app.wait(timeout=10)
