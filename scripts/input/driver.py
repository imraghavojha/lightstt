import os,re,subprocess,selectors,time
from resources import sample,delta,rounded,report

def sysctl(name):
    return subprocess.run(['sysctl','-n',name],capture_output=True).stdout.strip()
assert sysctl('hw.model').startswith(b'VirtualMac') or sysctl('kern.hv_vmm_present')==b'1'
env=dict(os.environ,VIRTUAL_RUNNER='yes')
failed=[]
for index,mode in enumerate([0,1,2,3,4,4,3,2,1,0]):
    p=subprocess.Popen(['./driver',str(mode)],env=env,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=0)
    def event(label,n):
        with selectors.DefaultSelector() as s:
            s.register(p.stdout,selectors.EVENT_READ)
            assert s.select(15)
        line=p.stdout.readline().strip()
        if re.fullmatch(rb'FAIL [0-9]+',line): report('driver.fail',[index,mode,int(line.split()[1])])
        assert re.fullmatch(label+rb'( [0-9]+)'*n,line)
        return list(map(int,line.split()[1:]))
    try:
        ready=event(b'READY',3)
        report('driver.ready',[index,mode,*ready])
        before=sample(p.pid)
        p.stdin.write(b'S')
        event(b'ACTIVE',0)
        active=sample(p.pid)
        begin=time.monotonic()
        time.sleep(30 if mode else 15)
        after=sample(p.pid)
        elapsed=time.monotonic()-begin
        p.stdin.write(b'T')
        counts=event(b'END',5)
        time.sleep(.25)
        stopped=sample(p.pid)
        p.stdin.write(b'Q')
        report('driver.cost',[index,mode,rounded(before),delta(before,active),delta(active,after,60/elapsed),delta(after,stopped),counts])
        assert p.wait(timeout=4)==0 and counts[2]==counts[4]==0
        assert mode==0 or abs(counts[1]/ready[1]-elapsed)<.15
        assert mode<3 or counts[3]>410
    except Exception as e:
        failed.append([mode,index,type(e).__name__])
    finally:
        if p.poll() is None: p.kill()
        p.wait()
assert not failed,failed
