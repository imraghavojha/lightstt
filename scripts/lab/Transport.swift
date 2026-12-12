import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

/// A synthetic PCM transfer. The child verifies every byte and constructs
/// the same [Float] that engines consume. Dispatch, inference and history
/// are intentionally excluded and are measured separately by releases.sh.
private struct Command: Codable {
    let id: String
    let frames: Int
    let mode: String
    let audio: String?
}

private func cpu() -> Double {
    var ts = timespec()
    precondition(clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &ts) == 0)
    return 1.0e3 * Double(ts.tv_sec) + Double(ts.tv_nsec) / 1.0e6
}

private func fill(_ n: Int) -> [Float] {
    var x: UInt32 = 3495
    return (0..<n).map { _ in
        x = x &* 1664525 &+ 1013904223
        return Float(bitPattern: x)
    }
}

private func readFrames(_ n: Int, source: UnsafeMutablePointer<FILE>) -> [Float] {
    [Float](unsafeUninitializedCapacity: n) { bytes, count in
        count = fread(bytes.baseAddress!, MemoryLayout<Float>.stride, n, source)
        precondition(count == n)
    }
}

private func receive(_ command: Command, mapping: UnsafeMutableRawPointer?) -> [Float] {
    switch command.mode {
    case "pipe":
        return readFrames(command.frames, source: stdin)
    case "direct":
        let file = fopen(command.audio!, "rb")!
        defer { fclose(file) }
        return readFrames(command.frames, source: file)
    case "shared":
        let buf = UnsafeRawBufferPointer(start: mapping!, count: command.frames * 4)
        return Array(buf.bindMemory(to: Float.self))
    default:
        let bytes = try! Data(
            contentsOf: URL(fileURLWithPath: command.audio!), options: .mappedIfSafe)
        return bytes.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
    }
}

private func child() {
    let frames = Int(CommandLine.arguments[2])!
    let source = fill(frames)
    var mapping: UnsafeMutableRawPointer?
    if CommandLine.arguments.count == 4 {
        let fd = transport_open(CommandLine.arguments[3], O_RDONLY, 0)
        precondition(fd >= 0)
        mapping = mmap(nil, 4 * frames, PROT_READ, MAP_SHARED, fd, 0)
        precondition(mapping != MAP_FAILED)
        close(fd)
    }
    print("ready")
    fflush(stdout)
    while let line = readLine() {
        let start = cpu()
        let cmd = try! JSONDecoder().decode(Command.self, from: Data(line.utf8))
        let samples = receive(cmd, mapping: mapping)
        let elapsed = cpu() - start
        precondition(samples.count == source.count)
        samples.withUnsafeBytes { a in
            source.withUnsafeBytes { b in
                precondition(memcmp(a.baseAddress!, b.baseAddress!, a.count) == 0)
            }
        }
        print(elapsed)
        fflush(stdout)
    }
}

private func send(_ fd: Int32, _ buffer: UnsafeRawBufferPointer) {
    var pos = 0
    while pos < buffer.count {
        var item = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
        let r = poll(&item, 1, 5_000)
        if r < 0 && errno == EINTR { continue }
        precondition(r > 0)
        let n = write(fd, buffer.baseAddress!.advanced(by: pos), buffer.count - pos)
        if n < 0 && (errno == EINTR || errno == EAGAIN) { continue }
        precondition(n > 0)
        pos += n
    }
}

private func run(mode: String, duration: Int, rounds: Int) {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: dir) }
    let samples = fill(duration * 16000)
    let process = Process()
    let input = Pipe()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    var args = ["child", String(samples.count)]
    var mapping: UnsafeMutableRawPointer?
    if mode == "shared" {
        let key = "/pcm-" + UUID().uuidString.prefix(22)
        let fd = transport_open(String(key), O_CREAT | O_EXCL | O_RDWR, 0o600)
        precondition(fd >= 0 && ftruncate(fd, off_t(samples.count * 4)) == 0)
        mapping = mmap(nil, samples.count * 4, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0)
        precondition(mapping != MAP_FAILED)
        close(fd)
        args.append(String(key))
    }
    process.arguments = args
    process.standardInput = input
    process.standardOutput = output
    try! process.run()
    let fd = input.fileHandleForWriting.fileDescriptor
    precondition(fcntl(fd, F_SETFL, O_NONBLOCK) == 0)
    let reader = output.fileHandleForReading
    func response() -> String {
        let bytes = reader.availableData
        precondition(!bytes.isEmpty)
        return String(decoding: bytes, as: UTF8.self).trimmingCharacters(
            in: .whitespacesAndNewlines)
    }
    precondition(response() == "ready")
    if mapping != nil { precondition(shm_unlink(args[2]) == 0) }
    var rows = [[Double]]()
    for index in 0..<(rounds + 2) {
        let start = DispatchTime.now().uptimeNanoseconds
        let cost = cpu()
        var file: URL?
        if mode == "file" || mode == "direct" {
            file = dir.appendingPathComponent(UUID().uuidString + ".pcm")
            try! samples.withUnsafeBytes { raw in
                let view = Data(
                    bytesNoCopy: UnsafeMutableRawPointer(mutating: raw.baseAddress!),
                    count: raw.count, deallocator: .none)
                try view.write(to: file!)
            }
        }
        if let dest = mapping {
            samples.withUnsafeBytes { raw in
                dest.copyMemory(from: raw.baseAddress!, byteCount: raw.count)
            }
        }
        let cmd = Command(
            id: UUID().uuidString, frames: samples.count, mode: mode, audio: file?.path)
        var header = try! JSONEncoder().encode(cmd)
        header.append(10)
        header.withUnsafeBytes { send(fd, $0) }
        if mode == "pipe" { samples.withUnsafeBytes { send(fd, $0) } }
        let reply = Double(response())!
        if let f = file { try! FileManager.default.removeItem(at: f) }
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
        let app = cpu() - cost
        if index >= 2 { rows.append([elapsed, app, reply, app + reply]) }
    }
    try! input.fileHandleForWriting.close()
    process.waitUntilExit()
    precondition(process.terminationStatus == 0)
    if let mapping { precondition(munmap(mapping, samples.count * 4) == 0) }
    print(String(decoding: try! JSONEncoder().encode(rows), as: UTF8.self))
}

let args = CommandLine.arguments
if args[1] == "child" {
    child()
} else {
    run(mode: args[1], duration: Int(args[2])!, rounds: Int(args[3])!)
}
