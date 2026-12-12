import json, select, subprocess, statistics
from resources import sample, report
modes = ['stock', 'row', 'verified', 'verified', 'row']
for size,repeats,trials in [(3,3,600),(10,3,480),(32,3,300),(100,4,200),(500,4,110),(500,100,32),(500,-100,32),(10,1200,16)]:
    for n,mode in enumerate(modes + modes[::-1]):
        p=subprocess.Popen(['./study-row' if mode=='row' else './study',mode,str(size),str(repeats),str(trials)],stdin=subprocess.PIPE,stdout=subprocess.PIPE)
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
