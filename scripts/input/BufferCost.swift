import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

@inline(never)
private func build(total: Int, reservation: Int, seed: Float) -> [Float] {
    var samples = [Float]()
    if reservation > 0 { samples.reserveCapacity(reservation) }
    let chunk = (0..<171).map { Float($0) + seed }
    var offset = 0
    while offset < total {
        let n = min(total - offset, offset % 512 == 0 ? 170 : 171)
        chunk.withUnsafeBufferPointer { block in
            samples.append(contentsOf: UnsafeBufferPointer(start: block.baseAddress!, count: n))
        }
        offset += n
    }
    return samples
}

@inline(never)
private func use(_ items: [Float], total: Int, seed: Float) -> Int {
    precondition(items.count == total && items.first == seed)
    var checked = 0
    items.withUnsafeBufferPointer { block in
        for i in stride(from: 0, to: items.count, by: 8191) {
            let expected = seed + Float((i % 512) < 170 ? i % 512 : (i % 512 + 1) % 171)
            precondition(block[i] == expected)
            checked += 1
        }
    }
    return checked
}

@main
enum Trial {
    static func main() {
        let args = CommandLine.arguments
        let reservation = Int(args[1])! * 16_000
        let duration = Int(args[2])!
        let count = Int(args[3])!
        var total = 0
        var checked = 0
        func event(_ id: Int, _ values: [Int]) {
            print("LAB chunk", [id] + values)
            fflush(stdout)
        }
        event(0, [])
        precondition(getchar() == 83)
        var elapsed = 0
        var cap = 0
        for i in 0..<count {
            let frames = (duration > 0 ? duration : (i * 19) % 45 + 1) * 16_000
            let t = DispatchTime.now().uptimeNanoseconds
            let samples = build(total: frames, reservation: reservation, seed: Float(i % 32))
            elapsed += Int(DispatchTime.now().uptimeNanoseconds - t)
            cap = max(cap, samples.capacity)
            checked += use(samples, total: frames, seed: Float(i % 32))
            total += samples.count
            if i + 1 == count {
                withExtendedLifetime(samples) {
                    event(1, [total, elapsed / 1000, cap, checked])
                    precondition(getchar() == 84)
                }
            }
        }
        event(2, [])
        precondition(getchar() == 81)
    }
}
