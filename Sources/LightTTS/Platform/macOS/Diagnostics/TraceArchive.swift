import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

/// Single serial writer. No UserDefaults, notification, keyboard, capture or
/// render callback touches the filesystem. Fixed slots avoid a manifest whose
/// partial write might accidentally make the retention bound ineffective.
final class TraceArchive {
    static let segmentBytes = 4 * 1024 * 1024
    static let slots = 8

    private let root: URL
    private let maximum: Int
    private let slots: Int
    private var folder: Int32 = -1
    private var active: Int32 = -1
    private var length = 0
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(root: URL, maximum: Int = TraceArchive.segmentBytes, slots: Int = TraceArchive.slots) {
        precondition(
            (512...Self.segmentBytes).contains(maximum) && (2...Self.slots).contains(slots))
        self.root = root
        self.maximum = maximum
        self.slots = slots
    }

    deinit { closeFiles() }

    private func closeFiles() {
        if active >= 0 {
            close(active)
            active = -1
        }
        if folder >= 0 {
            close(folder)
            folder = -1
        }
        length = 0
    }

    private func directory(create: Bool) throws -> Bool {
        if folder >= 0 { return true }
        if create && mkdir(root.path, 0o700) != 0 && errno != EEXIST {
            throw TraceFailure.unavailable
        }
        let fd = open(root.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        if fd < 0 && !create && errno == ENOENT { return false }
        var entry = stat()
        guard fd >= 0, fstat(fd, &entry) == 0, entry.st_uid == getuid(),
            entry.st_mode & 0o077 == 0
        else {
            if fd >= 0 { close(fd) }
            throw TraceFailure.unavailable
        }
        folder = fd
        return true
    }

    private func name(_ i: Int) -> String { "local-\(i).jsonl" }

    private func file(_ index: Int, writable: Bool = false) throws -> (Int32, Int)? {
        var flags = O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK
        flags |= writable ? O_RDWR | O_CREAT | O_APPEND : O_RDONLY
        let fd = openat(folder, name(index), flags, mode_t(0o600))
        if fd < 0 && !writable && errno == ENOENT { return nil }
        var entry = stat()
        guard fd >= 0, fstat(fd, &entry) == 0, entry.st_uid == getuid(),
            entry.st_mode & S_IFMT == S_IFREG, entry.st_mode & 0o077 == 0, entry.st_nlink == 1,
            entry.st_size >= 0, entry.st_size <= maximum
        else {
            if fd >= 0 { close(fd) }
            throw TraceFailure.invalid
        }
        return (fd, Int(entry.st_size))
    }

    /// Examine at most the final record and a torn successor after a crash.
    /// Keep every complete record. Never silently discard an oversized file.
    func recover() throws -> (last: TraceRecord?, truncated: Bool) {
        _ = try directory(create: true)
        if active < 0 { try openCurrent() }
        for i in 0..<slots {
            guard let (fd, n) = try file(i) else { continue }
            defer { close(fd) }
            guard n > 0 else { continue }
            let size = min(n, TraceRecord.limit * 2 + 1)
            var data = Data(count: size)
            let read = data.withUnsafeMutableBytes {
                pread(fd, $0.baseAddress!, size, off_t(n - size))
            }
            guard read == size else { throw TraceFailure.unavailable }
            let end = data.lastIndex(of: 10).map { $0 + 1 } ?? 0
            let partial = size - end
            guard partial <= TraceRecord.limit else { throw TraceFailure.invalid }
            if partial > 0 {
                guard i == 0, ftruncate(active, off_t(n - partial)) == 0
                else { throw TraceFailure.unavailable }
                length = n - partial
            }
            if end == 0 { return (nil, true) }
            let start = data[..<(end - 1)].lastIndex(of: 10).map { $0 + 1 } ?? 0
            let last = try? decoder.decode(TraceRecord.self, from: data[start..<(end - 1)])
            return (last, partial != 0 || last == nil)
        }
        return (nil, false)
    }

    private func openCurrent() throws {
        guard let (fd, n) = try file(0, writable: true) else { throw TraceFailure.unavailable }
        active = fd
        length = n
    }

    private func rotate() throws {
        close(active)
        active = -1
        for i in (1..<slots).reversed() {
            if renameat(folder, name(i - 1), folder, name(i)) != 0 && errno != ENOENT {
                throw TraceFailure.unavailable
            }
        }
        try openCurrent()
    }

    func append(_ record: TraceRecord) throws {
        let bytes = try record.encoded(encoder)
        guard bytes.count <= maximum else { throw TraceFailure.tooLarge }
        do {
            if active < 0 { _ = try recover() }
            if length + bytes.count > maximum { try rotate() }
            try writeAll(bytes, to: active)
            length += bytes.count
        } catch {
            closeFiles()
            throw error
        }
    }

    private func writeAll(_ bytes: Data, to fd: Int32) throws {
        try bytes.withUnsafeBytes { raw in
            var position = 0
            while position < raw.count {
                let n = write(fd, raw.baseAddress!.advanced(by: position), raw.count - position)
                if n < 0 && errno == EINTR { continue }
                guard n > 0 else { throw TraceFailure.unavailable }
                position += n
            }
        }
    }

    struct Export: Sendable {
        var records = 0
        var invalid = 0
    }

    /// Revalidate every record. Bound memory use to one segment even if a
    /// local file was replaced. Never replace an existing user file.
    func export(to destination: URL) throws -> Export {
        guard try directory(create: false) else { return Export() }
        let fd = open(destination.path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { throw TraceFailure.destination }
        var done = false
        defer {
            close(fd)
            if !done { _ = unlink(destination.path) }
        }
        var summary = Export()
        for index in (0..<slots).reversed() {
            guard let (input, size) = try file(index) else { continue }
            defer { close(input) }
            guard size > 0 else { continue }
            var segment = Data(count: size)
            let n = segment.withUnsafeMutableBytes { pread(input, $0.baseAddress!, size, 0) }
            guard n == size else { throw TraceFailure.unavailable }
            var start = segment.startIndex
            while start < segment.endIndex {
                guard let end = segment[start...].firstIndex(of: 10) else {
                    summary.invalid += 1
                    break
                }
                defer { start = end + 1 }
                guard end - start < TraceRecord.limit,
                    let row = try? decoder.decode(TraceRecord.self, from: segment[start..<end]),
                    let bytes = try? row.encoded(encoder)
                else {
                    summary.invalid += 1
                    continue
                }
                try writeAll(bytes, to: fd)
                summary.records += 1
            }
        }
        guard fsync(fd) == 0 else { throw TraceFailure.destination }
        done = true
        return summary
    }

    func erase() throws {
        defer { closeFiles() }
        guard try directory(create: false) else { return }
        for i in 0..<slots {
            if unlinkat(folder, name(i), 0) != 0 && errno != ENOENT {
                throw TraceFailure.unavailable
            }
        }
    }
}
