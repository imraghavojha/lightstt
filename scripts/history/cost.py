import json
import select
import subprocess
import statistics
import sys
import time
if sys.platform=='darwin':
    from resources import sample,report
else:
    def report(name,record):
        print(name,json.dumps(record))
    def sample(pid):
        fields=open(f'/proc/{pid}/stat').read().split()
        mem={k.strip(':'):int(v.split()[0])/1024 for k,v in (line.split(None,1) for line in open(f'/proc/{pid}/status') if line.startswith(('VmHWM:','VmRSS:')))}
        return [(int(fields[13])+int(fields[14]))*10,0,0,0,mem['VmRSS'],mem['VmHWM'],mem['VmRSS'],0,0]
modes=['stock','stream','bounded','verify']+(['compressed'] if sys.platform=='darwin' else [])
for size,repeats,trials in [(10,3,60),(100,4,40),(500,4,40),(500,100,12),(500,-100,12)]:
    for n,mode in enumerate(modes+modes[::-1]):
        p=subprocess.Popen(['./study',mode,str(size),str(repeats),str(trials)],stdin=subprocess.PIPE,stdout=subprocess.PIPE)
        try:
            def line():
                assert select.select([p.stdout],[],[],90)[0]
                return p.stdout.readline().strip()
            assert line()==b'READY'
            a=sample(p.pid)
            p.stdin.write(b'begin\n')
            p.stdin.flush()
            result,data,times=line().split(None,2)
            b=sample(p.pid)
            assert result==b'DONE'
            p.stdin.write(b'verify\n')
            p.stdin.flush()
            assert p.wait(timeout=45)==0
            t=json.loads(times)
            vals=[t[0],statistics.median(t[1:]),sorted(t)[int(.95*len(t))-1],(b[0]-a[0])/trials,b[4]-a[4],b[5]-a[4],b[6]-a[6],b[8]-a[8]]
            report(f'index.{size}.{repeats}.{n}.{mode}',[int(data)]+[round(v,3) for v in vals])
        finally:
            if p.poll() is None:
                p.kill()
                p.wait()
