import subprocess,sys,os,json,pathlib,re
if sys.platform=='darwin':
    from resources import sample,delta,report
else:
    def report(label,v):
        print('LAB '+label+' '+json.dumps(v,separators=(',',':')),flush=True)
    def sample(pid):
        base=pathlib.Path('/proc/'+str(pid))
        stat={s.split(':')[0]:int(s.split()[1])/1024 for s in (base/'status').read_text().splitlines() if s.startswith('Vm')}
        ticks=(base/'stat').read_text().split()
        cpu=(int(ticks[13])+int(ticks[14]))*1000/os.sysconf('SC_CLK_TCK')
        return [cpu,None,None,None,stat['VmRSS'],stat['VmHWM'],stat['VmRSS'],stat['VmSize'],None]
    def delta(x,y):return y
for seconds,runs in [(3,1),(60,1),(300,1),(900,1),(3600,1),(0,1000)]:
    for mode in [0,1,2,2,1,0]:
        with subprocess.Popen([sys.argv[1],str(mode),str(runs),str(seconds)],stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=0) as p:
            obs=[]
            try:
                for phase in range(3):
                    line=p.stdout.readline().strip()
                    assert re.fullmatch(rb'LAB storage \[[0-9, ]+\]',line),(seconds,runs,mode,phase)
                    row=json.loads(line[12:])
                    assert row[0]==phase
                    if phase==1:
                        status=row[1:]
                    obs.append(sample(p.pid))
                    p.stdin.write(bytes([48+phase]))
                assert p.wait(timeout=5)==0
                assert status[0]==status[2]==sum((seconds or (i*19)%45+1)*16000 for i in range(runs))
                report('storage.result',[seconds,runs,mode,status,delta(obs[0],obs[1]),delta(obs[0],obs[2])])
            finally:
                if p.poll() is None:p.kill()
