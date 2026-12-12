import AVFoundation
import Darwin

@main
enum Blocks {
    static func require(_ value: @autoclosure () -> Bool, line: Int = #line) {
        if !value() {
            print("LAB block.assert", line)
            fflush(stdout)
            exit(65)
        }
    }
    static func check(_ hz: Int, _ channels: Int, _ step: Int, _ silence: Bool) -> [Int] {
        let count = UInt32(channels)
        let simple = AVAudioFormat(standardFormatWithSampleRate: Double(hz), channels: count)
        let layout = AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | count)
        guard
            let format = simple
                ?? layout.map({
                    AVAudioFormat(standardFormatWithSampleRate: Double(hz), channelLayout: $0)
                })
        else { return [hz, channels, step, silence ? 1 : 0, -5, -5, -5] }
        if step == 0 && silence {
            print("LAB block.simple", [hz, channels, simple != nil ? 1 : 0])
            fflush(stdout)
        }
        guard let baseline = MicrophoneStream(format), let blocks = MicrophoneStream(format)
        else { return [hz, channels, step, silence ? 1 : 0, -1, -1, -1] }
        let single = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        guard let ordered = InputBlock(format: format, capacity: UInt32(hz / 10 + 4096)) else {
            return [hz, channels, step, silence ? 1 : 0, -6, -6, -6]
        }
        var meters = [UInt32?]()
        var collected = [UInt32?]()
        let frames = hz * 2
        let stride = hz * 6 / 100
        var expected: [Float] = []
        var actual: [Float] = []
        var at = 0
        var calls = 0
        var random = UInt64(hz + channels * 719)
        while at < frames {
            random = random &* 6364136223846793005 &+ 1442695040888963407
            let n = min(frames - at, step == 0 ? Int(random >> 32) % 4096 + 1 : step)
            single.frameLength = UInt32(n)
            for channel in 0..<channels {
                let output = single.floatChannelData![channel]
                for i in 0..<n {
                    let phase = 0.142 * Double((channel + 1) * (i + at))
                    output[i] = silence ? 0 : Float(0.4 * sin(phase) + 0.04)
                }
            }
            require(
                ordered.append(UInt32(n)) { list in
                    let views = UnsafeMutableAudioBufferListPointer(list)
                    require(views.count == channels)
                    for channel in 0..<channels {
                        require(views[channel].mDataByteSize == UInt32(n * 4))
                        memcpy(views[channel].mData!, single.floatChannelData![channel], n * 4)
                    }
                    return noErr
                })
            meters.append(baseline.receive(single, into: &expected)?.bitPattern)
            at += n
            if calls == 0 || ordered.full || ordered.length >= stride || at == frames {
                ordered.consume { view in
                    collected.append(blocks.receive(view, into: &actual)?.bitPattern)
                }
                require(collected == meters && actual.count == expected.count)
                meters.removeAll(keepingCapacity: true)
                collected.removeAll(keepingCapacity: true)
            }
            calls += 1
        }
        baseline.finish(into: &expected)
        blocks.finish(into: &actual)
        if blocks.failed || baseline.failed {
            return [
                hz, channels, step, silence ? 1 : 0, expected.count, actual.count,
                (blocks.failed ? -2 : 0) + (baseline.failed ? -4 : 0),
            ]
        }
        let bad = zip(expected, actual).reduce(0) {
            $0 + ($1.0.bitPattern == $1.1.bitPattern ? 0 : 1)
        }
        return [hz, channels, step, silence ? 1 : 0, expected.count, actual.count, bad]
    }

    static func main() {
        var total = 0
        var failures = 0
        var compared = 0
        for hz in [8000, 16000, 24000, 32000, 44100, 48000, 96000] {
            for channels in [1, 2, 4] {
                print("LAB block.stage", [hz, channels])
                fflush(stdout)
                for step in [0, 64, 128, 256, 441, 480, 512, 1024, 2048, 4096] {
                    for silence in [true, false] {
                        autoreleasepool {
                            if hz == 8000 && channels == 4 {
                                print("LAB block.part", [step, silence ? 1 : 0])
                                fflush(stdout)
                            }
                            let row = check(hz, channels, step, silence)
                            total += 1
                            if row[4] != 32000 || row[5] != 32000 || row[6] != 0 {
                                if failures < 14 { print("LAB block.mismatch", row) }
                                failures += 1
                            }
                            compared += row[4]
                        }
                    }
                }
            }
        }
        print("LAB block.totals", [total, compared, failures])
        fflush(stdout)
        if failures != 0 { exit(62) }
    }
}
