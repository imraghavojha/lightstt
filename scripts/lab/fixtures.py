"""Synthetic speech rendered only to a file plus digital zero samples."""
import array
import subprocess
import wave
from pathlib import Path


def sound(name, phrase, rate=140):
    source = name + '.aiff'
    output = name + '.wav'
    subprocess.run(['say', '-v', 'Daniel', '-r', str(rate), '-o', source, phrase], check=True)
    subprocess.run(['afconvert', source, output, '-f', 'WAVE', '-d', 'LEI16@16000', '-c', '1'], check=True)
    with wave.open(output, 'rb') as audio:
        assert (audio.getsampwidth(), audio.getframerate(), audio.getnchannels()) == (2, 16000, 1)
        data = array.array('h', audio.readframes(audio.getnframes()))
    assert len(data) == audio.getnframes() and any(data)
    Path(name + '.pcm').write_bytes(array.array('f', (x / 32768 for x in data)).tobytes())


if __name__ == '__main__':
    sound('short', 'The quick brown fox jumps over the lazy dog.')
    sound('brief', 'Call me tomorrow morning.', 158)
    sound('medium', 'The appointment moved to Tuesday afternoon. Please send the updated agenda to the team before we arrive.', 132)
    sound('long', 'At the station we found an old timetable on the wall. '
                  'Three trains were still running across the river. '
                  'By the time we reached the platform the rain had stopped. '
                  'The children were watching the boats below the bridge. '
                  'We bought tickets and took the last train back to the city. '
                  'Please remember to bring the blue notebook tomorrow.', 125)
    Path('silence.pcm').write_bytes(bytes(3 * 16000 * 4))
    assert Path('long.pcm').stat().st_size > 15 * 16000 * 4
