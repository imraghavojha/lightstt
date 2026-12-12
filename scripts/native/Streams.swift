import AVFoundation
import CoreAudio
import Darwin

@inline(never)
func check(_ ok: Bool, _ detail: [Int] = [], line: Int = #line) {
    guard ok else {
        print("LAB stream.fault", [line] + detail)
        fflush(stdout)
        exit(2)
    }
}

protocol Stream: AnyObject {
    init?(_ format: AVAudioFormat)
    var failed: Bool { get }
    func receive(_ buffer: AVAudioPCMBuffer, into samples: inout [Float]) -> Float?
    func finish(into samples: inout [Float])
}

func cpu() -> Double {
    var u = rusage()
    check(getrusage(0, &u) == 0)
    func ms(_ t: timeval) -> Double { Double(t.tv_sec) * 1000 + Double(t.tv_usec) * 0.001 }
    return ms(u.ru_utime) + ms(u.ru_stime)
}

struct Take {
    let pcm: [Float]
    let levels: [Float]
    let cpu: Double
    let wall: Double
    let stop: Double
}

func measure(_ source: Stream.Type, templates: [AVAudioPCMBuffer], length: Int) -> Take {
    let startCPU = cpu()
    let start = DispatchTime.now().uptimeNanoseconds
    let stream = source.init(templates[0].format)!
    var pcm: [Float] = []
    var meters: [Float] = []
    var left = length
    var i = 0
    while left > 0 {
        let buffer = templates[i % templates.count]
        let frames = min(left, Int(buffer.frameCapacity))
        buffer.frameLength = AVAudioFrameCount(frames)
        if let meter = stream.receive(buffer, into: &pcm) { meters.append(meter) }
        left -= frames
        i += 1
    }
    let stopped = DispatchTime.now().uptimeNanoseconds
    stream.finish(into: &pcm)
    let end = DispatchTime.now().uptimeNanoseconds
    let charged = cpu() - startCPU
    check(!stream.failed && !pcm.isEmpty && !meters.isEmpty, [stream.failed ? 1 : 0,pcm.count,meters.count])
    return Take(pcm: pcm, levels: meters, cpu: charged, wall: Double(end - start)/1e6,
                stop: Double(end - stopped)/1e6)
}

func compare(rate: Int, channels: Int, step: Int, seconds: Int, silent: Bool) {
    print("CASE", rate, channels, step, seconds, silent ? 1 : 0)
    fflush(stdout)
    let format = AVAudioFormat(standardFormatWithSampleRate: Double(rate), channels: AVAudioChannelCount(channels))!
    let templates = (0..<13).map { part in
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(step))!
        buffer.frameLength = buffer.frameCapacity
        for channel in 0..<channels {
            let pointer = buffer.floatChannelData![channel]
            for frame in 0..<step {
                let t = Double(frame + part*step) / Double(rate)
                let hz = Double(275 + 40*channel)
                pointer[frame] = silent ? 0 : Float(0.080 * sin(t * 2 * .pi * hz) + 0.011)
            }
        }
        return buffer
    }
    let expected = 16000 * seconds
    let modes: [Stream.Type] = [MainCapture.self,Current.self,Direct.self,Vector.self,Both.self]
    let reference = measure(Current.self, templates: templates, length: rate * seconds)
    if reference.pcm.count != expected {
        print("LAB stream.frames", "[\(rate),\(channels),\(step),\(reference.pcm.count),\(expected)]")
        fflush(stdout)
    }
    check(reference.pcm.count == expected)
    if silent {
        check(reference.pcm.allSatisfy { $0 == 0 })
    } else {
        check(reference.pcm.prefix(256).contains { abs($0) > 0.01 } && reference.pcm.suffix(256).contains { abs($0) > 0.01 })
    }
    let rounds = seconds > 2 ? 10 : 1
    for trial in 0..<rounds {
        for offset in 0..<modes.count {
            autoreleasepool {
                let index = ((trial % 2 == 0 ? offset : 4-offset) + trial) % modes.count
                let type = modes[index]
                let actual = measure(type, templates: templates, length: rate*seconds)
                let equal = actual.pcm.withUnsafeBytes { a in
                    reference.pcm.withUnsafeBytes { b in
                        a.count <= b.count && memcmp(a.baseAddress!, b.baseAddress!, a.count) == 0
                    }
                }
                let lost = expected-actual.pcm.count
                if index != 0 {
                    check(equal && lost == 0 && actual.levels.count == reference.levels.count,[index,lost,equal ? 1 : 0,actual.levels.count,reference.levels.count])
                }
                let levelError = zip(actual.levels, reference.levels).map { abs($0-$1) }.max() ?? 0
                if index != 0 { check(levelError < 0.0001,[index, Int(levelError * 1e6)]) }
                let row: [Double] = [Double(rate),Double(channels),Double(step),Double(seconds),silent ? 1 : 0,Double(trial),Double(index),actual.cpu,actual.wall,actual.stop,Double(lost),equal ? 1 : 0,Double(levelError)]
                print("ROW", String(decoding: try! JSONEncoder().encode(row), as: UTF8.self))
            }
        }
    }
}

@main enum Test {
    static func main() {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var n: UInt32 = 0
        let ok = AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &n)
        var devices = [AudioDeviceID](repeating: 0, count: Int(n) / MemoryLayout<AudioDeviceID>.size)
        var inputs = 0
        if ok == noErr, n > 0, AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &n, &devices) == noErr {
            for id in devices {
                var streams = AudioObjectPropertyAddress(mSelector:kAudioDevicePropertyStreams,mScope:kAudioDevicePropertyScopeInput,mElement:kAudioObjectPropertyElementMain)
                var size: UInt32 = 0
                if AudioObjectGetPropertyDataSize(id,&streams,0,nil,&size) == noErr, size > 0 { inputs += 1 }
            }
        }
        let authorized = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        print("LAB stream.environment [\(devices.count),\(inputs),\(authorized ? 1 : 0)]")
        fflush(stdout)
        for rate in [8000, 16000, 24000, 32000, 44100, 48000, 96000] {
            for ch in 1...2 {
                for size in [113, 512, 1024, 4800] {
                    for silence in [false,true] { compare(rate:rate,channels:ch,step:size,seconds:1,silent:silence) }
                }
            }
        }
        for (rate, ch, step) in [(8000,1,512),(16000,1,1024),(44100,2,1024),(48000,2,1024),(48000,1,4800),(48000,1,512)] {
            compare(rate:rate, channels:ch, step:step, seconds:60, silent:false)
        }
    }
}
