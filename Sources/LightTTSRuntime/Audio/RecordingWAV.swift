import Foundation

/// Serializes captured 16 kHz mono Float32 samples as a little-endian IEEE float WAV.
public enum RecordingWAV {
    private static func header(size: UInt32) -> Data {
        var result = Data(capacity: 44)
        func append<T: FixedWidthInteger>(_ value: T) {
            var value = value.littleEndian
            withUnsafeBytes(of: &value) { result.append(contentsOf: $0) }
        }
        result.append(contentsOf: "RIFF".utf8)
        append(size + 36)
        result.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(3))
        append(UInt16(1))
        append(UInt32(16000))
        append(UInt32(64000))
        append(UInt16(4))
        append(UInt16(32))
        result.append(contentsOf: "data".utf8)
        append(size)
        return result
    }

    /// The archive already owns the captured samples. A nonescaping write
    /// lets it stream the same bytes without allocating a second recording.
    public static func write(_ samples: [Float], to file: FileHandle) throws {
        try samples.withUnsafeBufferPointer { try write($0, to: file) }
    }

    public static func write(_ samples: UnsafeBufferPointer<Float>, to file: FileHandle) throws {
        guard let size = UInt32(exactly: samples.count * MemoryLayout<Float>.stride),
            size <= UInt32.max - 36
        else { throw CocoaError(.fileWriteOutOfSpace) }
        #if _endian(little)
            try file.write(contentsOf: header(size: size))
            try file.write(contentsOf: UnsafeRawBufferPointer(samples))
        #else
            try file.write(contentsOf: encode(Array(samples)))
        #endif
    }

    public static func encode(_ samples: [Float]) -> Data {
        let size = UInt32(samples.count * MemoryLayout<Float>.stride)
        var result = header(size: size)
        result.reserveCapacity(Int(size) + 44)
        #if _endian(little)
            samples.withUnsafeBytes { result.append(contentsOf: $0) }
        #else
            for sample in samples { append(sample.bitPattern) }
        #endif
        return result
    }
}
