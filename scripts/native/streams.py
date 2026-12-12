"""Build the controls from checked-in code, preserving main's buffer handling."""
from pathlib import Path
import subprocess
import sys
tmp=Path(sys.argv[1])
def git(rev, path):
    return subprocess.check_output(['git','show',rev+':Sources/LightTTS/'+path+'.swift']).decode()
stock = git('039d0461bb6ab40cb1fdc88fb5daf245aafc7a87', 'Platform/macOS/Capture/MicrophoneStream')
base = git('6090f82c45e584e778ac696627fb43e2e1238eeb', 'AudioCapture')
body=base[base.index('            guard let self, let output'):base.index('            self.append(chunk)')]
body=body.replace('guard let self, let output','guard let output').replace('else { return }','else { failed = true; return nil }')
(tmp/'MainCapture.swift').write_text('''import AVFoundation
final class MainCapture: Stream {
    let converter: AVAudioConverter
    let format: AVAudioFormat
    let target: AVAudioFormat
    var failed = false
    init?(_ format: AVAudioFormat) {
        self.format = format
        target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
        converter = AVAudioConverter(from: format, to: target)!
    }
    func receive(_ buffer: AVAudioPCMBuffer, into samples: inout [Float]) -> Float? {
''' + body + '''
        samples.append(contentsOf: chunk)
        let rms = sqrt(chunk.reduce(Float(0)) { $0 + $1 * $1 } / Float(max(chunk.count, 1)))
        return min(1, rms * 8)
    }
    func finish(into samples: inout [Float]) {}
}
''')
for name in ['Current','Vector','Direct','Both']:
    source = 'import Accelerate\n' + stock.replace('class MicrophoneStream {', 'class '+name+': Stream {')
    if name in ['Vector','Both']:
        source = source[:source.index('        let sum =')] + '''        var level: Float = 0
        samples.withUnsafeBufferPointer { values in
            vDSP_rmsqv(values.baseAddress!.advanced(by: start), 1, &level, vDSP_Length(values.count-start))
        }
        return min(1, level * 8)
''' + source[source.index('    }\n\n    func finish'):]
    if name in ['Direct','Both']:
        source = source.replace('    private let converter:', '    private var direct: Bool\n    private let converter:')
        source = source.replace('        self.converter = converter', '''        direct = format.commonFormat == .pcmFormatFloat32 && format.sampleRate == 16000 && format.channelCount == 1 && !format.isInterleaved
        self.converter = converter''')
        source = source.replace('        convert(buffer, into: &samples)','''        // AVAudioConverter can delay part of a large callback into the
        // next one, even at 16 kHz. Keep those meter boundaries unchanged.
        if buffer.frameLength > 1024 { direct = false }
        if direct {
            samples.append(contentsOf: UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
        } else { convert(buffer, into: &samples) }''')
        source = source.replace('        convert(nil, into: &samples)','        if !direct { convert(nil, into: &samples) }')
    (tmp/(name+'.swift')).write_text(source)
