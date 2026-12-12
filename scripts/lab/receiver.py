"""Independent, visible AppKit receiver. Fail closed on a focus or permission fault."""
from pathlib import Path
import os, re, select, subprocess, sys

def property_value(name):
    return subprocess.run(['sysctl','-n',name],capture_output=True).stdout.strip()

class Receiver:
    def __init__(self):
        assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
        assert property_value('hw.model').startswith(b'VirtualMac') or property_value('kern.hv_vmm_present')==b'1'
        self.process = subprocess.Popen(['./Receipt.app/Contents/MacOS/Receipt'], stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                                        stderr=subprocess.DEVNULL,bufsize=0,env=dict(os.environ,VIRTUAL_RUNNER='yes'))
        self.count=0
        self.pid=self.expect('online')
        assert self.pid == self.process.pid

    def expect(self,event,command=None):
        if command is not None:
            self.process.stdin.write(command)
        assert select.select([self.process.stdout],[],[],15)[0], 'receiver timeout at '+event
        line=self.process.stdout.readline().strip()
        if re.fullmatch(rb'fault [0-9]+',line):
            raise RuntimeError('receipt precondition at line '+line.split()[1].decode())
        assert re.fullmatch(event.encode()+rb' [0-9]+',line), 'unexpected receipt at '+event
        return int(line.split()[1])

    def prepare(self,text):
        Path('expected.bin').write_bytes(text)
        self.count+=1
        assert self.expect('ready',b'P')==self.count

    def arm(self):
        assert self.expect('armed',b'A')==self.count

    def close(self):
        self.process.stdin.write(b'Q')
        assert self.process.wait(timeout=10)==0
