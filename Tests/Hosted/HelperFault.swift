import Foundation

/// Crash only the disposable worker, and only after comparing the entire request.
enum HelperFault {
    static func check(_ samples: [Float]) throws {
        guard let path = ProcessInfo.processInfo.environment["LAB_FAULT"],
            FileManager.default.fileExists(atPath: path)
        else { return }
        let marker = URL(fileURLWithPath: path)
        let expected = try Data(contentsOf: marker)
        guard samples.withUnsafeBytes({ expected.elementsEqual($0) }) else { exit(66) }
        try FileManager.default.moveItem(at: marker, to: marker.appendingPathExtension("read"))
        exit(65)
    }
}
