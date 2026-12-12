from resources import sample,delta,report,rounded
import subprocess,sys,re,os,json,time,selectors
assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
for seconds,runs in [(3,1),(60,1),(900,1),(3600,1),(0,200)]:
    expected=None
    for reserve in [0,2048,4096,4096,2048,0]:
        env=dict(os.environ, SECONDS_IN=str(seconds), LOOPS=str(runs), RESERVE=str(reserve), LIGHTTTS_TEST_MODEL='uninstalled')
        with subprocess.Popen([sys.argv[1],'--ui-fixture','-soundEffects','Off','-recordingSound','None','-increaseMicVolume','NO'],
                              env=env, stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=0) as p:
            try:
                metrics=[]
                with selectors.DefaultSelector() as sel:
                    sel.register(p.stdout,selectors.EVENT_READ)
                    for stage in range(7):
                        limit=time.monotonic()+100
                        while True:
                            assert sel.select(max(0,limit-time.monotonic()))
                            line=p.stdout.readline()
                            assert line, (stage,seconds,runs,reserve,p.poll())
                            if re.fullmatch(rb'LAB capacity \[[0-9, ]+\]\n',line):break
                        row=json.loads(line[13:])
                        assert row[0]==stage
                        if stage==0:
                            time.sleep(.15)
                            initial=sample(p.pid)
                        else:metrics.append(delta(initial,sample(p.pid)))
                        if stage==1:
                            summary=row[1:]
                            assert summary[1]==sum((seconds or (i*19)%17+1)*16000 for i in range(runs))
                        if stage==3:
                            if expected is None:expected=row[1:]
                            assert expected==row[1:] and len(expected)==32
                        if stage==5:
                            released=row[1:]
                        p.stdin.write(bytes([stage+48]))
                assert p.wait(timeout=10)==0
                report('capacity.released',[seconds,runs,reserve,summary,rounded(initial),released]+metrics)
            finally:
                if p.poll() is None:p.kill()
