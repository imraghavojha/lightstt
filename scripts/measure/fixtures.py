"""Characterize reproducibility of the public synthetic sentence, without logging text."""
from pathlib import Path
import subprocess
import struct
import sys
import wave

root = Path(sys.argv[1])
model = Path.home()/'Library/Application Support/LightTTS/Models/whisper-tiny.en'
for voice in ([],['-v','Samantha','-r','155'],['-v','Daniel','-r','140'],['-v','Samantha','-r','130']):
    src = root/'in.aiff'
    dest = root/'in.wav'
    src.unlink(missing_ok=True)
    dest.unlink(missing_ok=True)
    subprocess.run(['say',*voice,'-o',src,'The quick brown fox jumps over the lazy dog.'],check=True)
    subprocess.run(['afconvert',src,dest,'-f','WAVE','-d','LEI16@16000','-c','1'],check=True)
    with wave.open(str(dest)) as f:
        n=f.getnframes()
        pcm=struct.unpack('<%dh'%n,f.readframes(n))
    for padding in (0,4000,8000,16000):
        audio = root/'input.pcm'
        audio.write_bytes(bytes(padding*4)+struct.pack('<%df'%n,*(x/32768 for x in pcm))+bytes(padding*4))
        result = subprocess.check_output([root/'threads',model,audio,'control'],stderr=subprocess.DEVNULL)
        print('voice',voice,'frames',n,'padding',padding,'word positions',result.strip().decode(),'expected 012345067')
