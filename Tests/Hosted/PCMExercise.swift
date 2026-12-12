import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

@main enum PCMExercise {
    static func reject(_ work: () throws -> Void) {
        do {
            try work()
            fatalError("A bad payload was accepted")
        } catch {}
    }

    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        let file = try PCMExchange.anonymousFile(in: root)
        let fd = file.fileDescriptor
        defer { try? file.close() }
        precondition(fcntl(fd, F_GETFD) & FD_CLOEXEC != 0)
        let names = try FileManager.default.contentsOfDirectory(atPath: root.path)
        precondition(names.isEmpty)
        var state: UInt64 = 0xb114
        for trial in 0..<1024 {
            let count = [
                1, 2, 3, 4, 7, 11, 13, 17, 23, 29, 31, 37,
                1023, 1024, 1025, 16_001, 262_145,
            ][trial % 17]
            var samples = [Float]()
            for _ in 0..<count {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                samples.append(Float(bitPattern: UInt32(truncatingIfNeeded: state >> 32)))
            }
            try PCMExchange.write(samples, to: fd) {}
            let actual = try PCMExchange.read(frames: count, from: fd)
            precondition(
                samples.withUnsafeBytes { a in actual.withUnsafeBytes { b in a.elementsEqual(b) } })
            precondition(lseek(fd, 0, SEEK_END) == 0)
            reject { _ = try PCMExchange.read(frames: count, from: fd) }
        }
        reject { try PCMExchange.write([], to: fd) {} }
        try PCMExchange.write([0, 1, 2], to: fd) {}
        for bad in [Int.min, -1, 0, 1, 2, 4, 7, Int.max] {
            reject { _ = try PCMExchange.read(frames: bad, from: fd) }
        }
        precondition(ftruncate(fd, 9) == 0)
        reject { _ = try PCMExchange.read(frames: 3, from: fd) }
        var calls = 0
        reject {
            try PCMExchange.write([Float](repeating: 0.5, count: 525_000), to: fd) {
                calls += 1
                if calls == 2 { throw CancellationError() }
            }
        }
        precondition(calls == 2 && lseek(fd, 0, SEEK_END) == 0)
        for count in [1, 3, 7, 12] {
            reject {
                try PCMExchange.write(frames: count, to: fd, check: {}) { write in
                    try [Float(1), -0.5].withUnsafeBufferPointer(write)
                    try [Float(3), 0.7].withUnsafeBufferPointer(write)
                }
            }
            precondition(lseek(fd, 0, SEEK_END) == 0)
        }
        for failAfter in 0...4 {
            reject {
                try PCMExchange.write(frames: 4, to: fd, check: {}) { write in
                    for part in 0...4 {
                        if part == failAfter { throw CancellationError() }
                        try [Float(part)].withUnsafeBufferPointer(write)
                    }
                }
            }
            precondition(lseek(fd, 0, SEEK_END) == 0)
        }
        try PCMExchange.write(frames: 5, to: fd, check: {}) { write in
            for part in 0..<5 { try [Float(part)].withUnsafeBufferPointer(write) }
        }
        let joined = try PCMExchange.read(frames: 5, from: fd)
        precondition(joined == [0, 1, 2, 3, 4])
        reject { try PCMExchange.write([0], to: -1) {} }
        reject { _ = try PCMExchange.read(frames: 1, from: -1) }
        let pipe = Pipe()
        reject { try PCMExchange.write([0], to: pipe.fileHandleForWriting.fileDescriptor) {} }
        let url = root.appendingPathComponent("sentinel")
        let data = Data([1, 2, 3, 4])
        try data.write(to: url)
        let named = try FileHandle(forUpdating: url)
        reject { try PCMExchange.write([0], to: named.fileDescriptor) {} }
        reject { _ = try PCMExchange.read(frames: 1, from: named.fileDescriptor) }
        try named.close()
        let original = try Data(contentsOf: url)
        precondition(original == data)
        try PCMExchange.write([7, 9], to: fd) {}
        let recovered = try PCMExchange.read(frames: 2, from: fd)
        precondition(recovered == [7, 9])
        print(
            "PASS 1024 bitwise PCM round trips, stale reads, invalid lengths, cancellation, wrong descriptor and recovery"
        )
    }
}
