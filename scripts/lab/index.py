import json, select, subprocess, statistics
from resources import sample, report
modes = ['stock', 'previous', 'verified']
for size,repeats,trials in [(10,3,60),(100,4,40),(500,4,90),(500,100,36),(500,-100,36),(500,0,65)]:
    for n,mode in enumerate(modes+modes[1:]+modes[::-1]+modes[:0:-1]):
        p=subprocess.Popen(['./previous' if mode == 'previous' else './study',mode,str(size),str(repeats),str(trials)],stdin=subprocess.PIPE,stdout=subprocess.PIPE)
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
            vals=[t[0],statistics.median(t[1:]),sorted(t)[(95*len(t)+99)//100-1],(b[0]-a[0])/trials,b[4]-a[4],b[5]-a[4],b[6]-a[6],b[8]-a[8]]
            report(f'index.{size}.{repeats}.{n}.{mode}',[int(data)]+[round(v,3) for v in vals])
        finally:
            if p.poll() is None:
                p.kill()
                p.wait()
