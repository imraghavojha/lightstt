"""Ask a separate process about output activity. Never call a media-control API."""
import subprocess, sys, os, time, select, re, json
assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
assert subprocess.check_output(['sysctl','-n','hw.model']).startswith(b'VirtualMac')
def launch(name):
    return subprocess.Popen(['./'+name],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=0)
def read(p,expected):
    assert select.select([p.stdout],[],[],5)[0], 'timeout'
    row=p.stdout.readline().strip()
    if re.fullmatch(rb'FAULT [0-9]+',row):
        print('LAB outputs.fault',int(row.split()[1]))
    assert re.fullmatch(expected + rb'( [0-9]+)*',row), ('unexpected stage',expected,p.poll())
    return list(map(int,row.split()[1:]))
def observe():
    listener.stdin.write(b'S')
    return read(listener,b'OBS')
def settle(active):
    data=[]
    for i in range(40):
        data.append(observe())
        if data[-1][:2]==[active,active]: break
        time.sleep(.025)
    return [len(data),data[0],data[-1]]
failures=0
with launch('silent') as source, launch('watch') as listener:
    try:
        print('LAB outputs.route',read(source,b'ROUTE'))
        read(source,b'READY')
        first=settle(0)
        print('LAB outputs.start',first)
        assert first[-1][:2]==[0,0]
        for index in range(20):
            source.stdin.write(b'S')
            read(source,b'RUNNING')
            active=settle(1)
            source.stdin.write(b'T')
            frames=read(source,b'STOPPED')
            inactive=settle(0)
            print('LAB outputs.transition',json.dumps([index,frames,active,inactive]))
            failures += (active[-1][:2]!=[1,1]) + (inactive[-1][:2]!=[0,0])
        for process in (source,listener):
            process.stdin.write(b'Q')
            assert process.wait(timeout=5)==0
        assert failures==0, failures
    finally:
        for process in (source,listener):
            if process.poll() is None:process.kill()
