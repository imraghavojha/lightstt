import subprocess, sys, re, json, time
import pathlib
if sys.platform=='darwin':
    from resources import report,sample,delta
else:
    def report(label,v):
        print('LAB '+label+' '+json.dumps(v,separators=(',',':')),flush=True)
    def sample(pid):
        data=pathlib.Path('/proc/'+str(pid)+'/status').read_text().splitlines()
        tick=pathlib.Path('/proc/'+str(pid)+'/stat').read_text().split()
        stat={s.split(':')[0]:int(s.split()[1])/1024 for s in data if s.startswith('Vm')}
        return [(int(tick[13])+int(tick[14]))*10,None,None,None,None,stat['VmHWM'],stat['VmRSS']]
    def delta(x,y):return y

for seconds,runs in [(3,1),(60,1),(180,1),(900,1),(3600,1),(0,1000)]:
    for reserve in [0,60,300,1024,4096,4096,1024,300,60,0]:
        p=subprocess.Popen([sys.argv[1],str(reserve),str(seconds),str(runs)],stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=0)
        def observe(phase):
            line=p.stdout.readline().strip()
            assert re.fullmatch(rb'LAB chunk \[[0-9, ]+\]',line),(seconds,runs,reserve,phase)
            row=json.loads(line[10:])
            assert row[0]==phase
            return row[1:]
        try:
            observe(0)
            base=sample(p.pid)
            p.stdin.write(b'S')
            status=observe(1)
            working=sample(p.pid)
            p.stdin.write(b'T')
            observe(2)
            closed=sample(p.pid)
            p.stdin.write(b'Q')
            assert p.wait(timeout=5)==0
            assert status[0]==sum((seconds or (i*19)%45+1)*16000 for i in range(runs))
            report('arrays.result',[seconds,runs,reserve,status,delta(base,working),delta(base,closed)])
        finally:
            if p.poll() is None:p.kill()
            p.wait()
