import Foundation

/// Runs on the archive queue. Only the private staging directory belongs to
/// this operation. Names in the selected folder may be created by another app
/// at any time, including during a long copy or a cancellation.
struct HistoryFolderCopy {
    let source: URL
    let destination: URL
    let progress: Progress
    private let files = FileManager.default
    private let names = ["Recordings", "history.json"]

    func run() throws {
        try checkDestination()
        let recordings = source.appendingPathComponent("Recordings", isDirectory: true)
        if try exists(recordings) {
            var relationship = FileManager.URLRelationship.other
            try files.getRelationship(
                &relationship, ofDirectoryAt: recordings, toItemAt: destination)
            guard relationship == .other else {
                throw NSError(
                    domain: "LightTTS", code: 3,
                    userInfo: [
                        NSLocalizedDescriptionKey:
                            "Choose a folder outside the current Recordings folder."
                    ])
            }
        }
        var count: Int64 = 0
        try visit { _, _, _ in count += 1 }
        progress.totalUnitCount = max(1, count)
        try checkCancellation()
        let stage = destination.appendingPathComponent(
            ".lighttts-copy-" + UUID().uuidString, isDirectory: true)
        try files.createDirectory(
            at: stage, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? files.removeItem(at: stage) }

        // Walk twice to retain a determinate progress bar without retaining
        // a path pair and resource values for every recording at once.
        try visit { input, relative, directory in
            let output = stage.appendingPathComponent(relative, isDirectory: directory)
            if directory {
                try files.createDirectory(at: output, withIntermediateDirectories: false)
            } else {
                try files.copyItem(at: input, to: output)
            }
            progress.completedUnitCount += 1
        }
        guard count == progress.completedUnitCount else { throw CocoaError(.fileReadUnknown) }
        try checkDestination()
        try checkCancellation()
        // Past this point the copy is committed. Publish the index last.
        // If a concurrent writer wins between the two exclusive renames,
        // never recursively erase a now-visible Recordings directory. The
        // caller keeps its original folder on all errors.
        for name in names {
            let input = stage.appendingPathComponent(name)
            guard try exists(input) else { continue }
            let output = destination.appendingPathComponent(name)
            #if os(macOS)
                guard renamex_np(input.path, output.path, UInt32(RENAME_EXCL)) == 0 else {
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
            #else
                try files.moveItem(at: input, to: output)
            #endif
        }
    }

    private func exists(_ url: URL) throws -> Bool {
        // fileExists follows a final link and treats a dangling link as absent.
        var info = stat()
        if lstat(url.path, &info) == 0 { return true }
        guard errno == ENOENT else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        return false
    }

    private func checkDestination() throws {
        for name in names where try exists(destination.appendingPathComponent(name)) {
            throw NSError(
                domain: "LightTTS", code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "The selected folder already contains \(name). Choose an empty folder."
                ])
        }
    }

    private func checkCancellation() throws {
        if progress.isCancelled { throw CancellationError() }
    }

    private func visit(_ apply: (URL, String, Bool) throws -> Void) throws {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
        func directory(_ url: URL) throws -> Bool {
            let value = try url.resourceValues(forKeys: keys)
            guard value.isSymbolicLink != true,
                value.isRegularFile == true || value.isDirectory == true
            else {
                throw NSError(
                    domain: "LightTTS", code: 4,
                    userInfo: [
                        NSLocalizedDescriptionKey:
                            "Library contains a link or a special file. Move it out of Library before copying."
                    ])
            }
            return value.isDirectory == true
        }
        for name in names {
            try checkCancellation()
            let input = source.appendingPathComponent(name)
            guard try exists(input) else { continue }
            let isFolder = try directory(input)
            guard isFolder == (name == "Recordings") else { throw CocoaError(.fileReadCorruptFile) }
            try apply(input, name, isFolder)
            guard isFolder else { continue }
            var failure: Error?
            guard
                let sequence = files.enumerator(
                    at: input, includingPropertiesForKeys: Array(keys), options: [],
                    errorHandler: { _, error in
                        failure = error
                        return false
                    })
            else { throw CocoaError(.fileReadUnknown) }
            var components: [String] = []
            for case let url as URL in sequence {
                try checkCancellation()
                let depth = sequence.level
                guard depth > 0, depth - 1 <= components.count else {
                    throw CocoaError(.fileReadUnknown)
                }
                components.removeLast(components.count - depth + 1)
                components.append(url.lastPathComponent)
                try apply(url, name + "/" + components.joined(separator: "/"), directory(url))
            }
            if let failure { throw failure }
        }
    }
}
