import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

/// The parent serializes a complete request and reply. A descriptor has a single
/// writer until the command is published, then a single reader that truncates it.
/// No directory entry remains by the time the first audio byte is written.
public enum PCMExchange {
    public enum Failure: Error { case invalidSize, incompleteRead, incompleteWrite }

    private static func byteCount(_ frames: Int) throws -> Int {
        let (bytes, overflow) = frames.multipliedReportingOverflow(by: MemoryLayout<Float>.stride)
        guard !overflow, frames > 0 else { throw Failure.invalidSize }
        return bytes
    }

    public static func anonymousFile(in directory: URL) throws -> FileHandle {
        var name = directory.appendingPathComponent("pcm-XXXXXX").path.utf8CString
        let fd = name.withUnsafeMutableBufferPointer { mkstemp($0.baseAddress!) }
        guard fd >= 0 else { throw POSIXError(.EIO) }
        guard name.withUnsafeBufferPointer({ unlink($0.baseAddress!) }) == 0,
            fcntl(fd, F_SETFD, FD_CLOEXEC) == 0
        else {
            close(fd)
            throw POSIXError(.EIO)
        }
        return FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    public static func write(
        _ samples: [Float], to fd: Int32, check: () throws -> Void
    ) throws {
        try samples.withUnsafeBufferPointer { try write($0, to: fd, check: check) }
    }

    public static func write(
        _ samples: UnsafeBufferPointer<Float>, to fd: Int32, check: () throws -> Void
    ) throws {
        _ = try size(of: fd)
        let bytes = try byteCount(samples.count)
        guard ftruncate(fd, 0) == 0 else { throw Failure.incompleteWrite }
        do {
            let buf = UnsafeRawBufferPointer(samples)
            var offset = 0
            while offset < bytes {
                try check()
                let n = pwrite(
                    fd, buf.baseAddress!.advanced(by: offset),
                    min(1024 * 1024, bytes - offset), off_t(offset))
                if n == -1 && errno == EINTR { continue }
                guard n > 0 else { throw Failure.incompleteWrite }
                offset += n
            }
        } catch {
            _ = ftruncate(fd, 0)
            throw error
        }
    }

    public static func read(frames: Int, from fd: Int32) throws -> [Float] {
        let bytes = try byteCount(frames)
        guard try size(of: fd) == bytes else { throw Failure.invalidSize }
        let samples = try [Float](unsafeUninitializedCapacity: frames) { buf, initialized in
            let dest = UnsafeMutableRawPointer(buf.baseAddress!)
            var offset = 0
            while offset < bytes {
                let n = pread(
                    fd, dest.advanced(by: offset), min(bytes - offset, 1024 * 1024), off_t(offset))
                if n == -1 && errno == EINTR { continue }
                guard n > 0 else { throw Failure.incompleteRead }
                offset += n
            }
            initialized = frames
        }
        guard ftruncate(fd, 0) == 0 else { throw Failure.incompleteWrite }
        return samples
    }

    /// Reject a descriptor for a named file, stream or other unrelated object
    /// before modifying its length. Only our unlinked private regular file qualifies.
    private static func size(of fd: Int32) throws -> Int {
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG),
            info.st_nlink == 0, info.st_uid == geteuid(),
            (info.st_mode & 0o077) == 0, let bytes = Int(exactly: info.st_size)
        else { throw Failure.invalidSize }
        return bytes
    }
}
