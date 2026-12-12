import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

public enum HelperDownload {
    public static func run(_ model: Model, staging: UUID? = nil) async throws {
        try Task.checkCancellation()
        let bundled = Bundle.main.bundleURL.appendingPathComponent(
            "Contents/Helpers/LightTTSEngine")
        let sibling =
            (Bundle.main.executableURL
            ?? URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL)
            .deletingLastPathComponent().appendingPathComponent("LightTTSEngine")
        let file = FileManager.default.isExecutableFile(atPath: bundled.path) ? bundled : sibling
        let manifest = String(decoding: try JSONEncoder().encode(model), as: UTF8.self)
        let process = try HelperProcess(spawn: {
            try spawn(file, manifest: manifest, staging: staging)
        })
        let ok = await withTaskCancellationHandler(
            operation: { await process.wait() }, onCancel: { process.terminate() })
        try Task.checkCancellation()
        guard ok else { throw SpeechError.model("Model download failed.") }
    }

    private static func spawn(_ file: URL, manifest: String, staging: UUID?) throws -> pid_t {
        func check(_ status: Int32) throws {
            if status != 0 { throw POSIXError(POSIXErrorCode(rawValue: status) ?? .EIO) }
        }
        #if canImport(Darwin)
            var attributes: posix_spawnattr_t?
            var actions: posix_spawn_file_actions_t?
        #else
            var attributes = posix_spawnattr_t()
            var actions = posix_spawn_file_actions_t()
        #endif
        try check(posix_spawnattr_init(&attributes))
        defer { posix_spawnattr_destroy(&attributes) }
        try check(posix_spawn_file_actions_init(&actions))
        defer { posix_spawn_file_actions_destroy(&actions) }
        var signals = sigset_t()
        sigemptyset(&signals)
        try check(posix_spawnattr_setsigmask(&attributes, &signals))
        var flags = Int16(POSIX_SPAWN_SETSIGMASK)
        #if canImport(Darwin)
            flags |= Int16(POSIX_SPAWN_CLOEXEC_DEFAULT)
        #endif
        try check(posix_spawnattr_setflags(&attributes, flags))
        // Downloads get no live helper pipes, and no file names or server
        // errors are written to user-facing logs.
        for fd in [STDIN_FILENO, STDOUT_FILENO, STDERR_FILENO] {
            try check(
                posix_spawn_file_actions_addopen(
                    &actions, fd, "/dev/null", fd == STDIN_FILENO ? O_RDONLY : O_WRONLY, 0))
        }
        let path: String = file.path
        var arguments: [String] = [path, "download-model", manifest]
        if let staging { arguments.append(staging.uuidString) }
        var args: [UnsafeMutablePointer<CChar>?] = arguments.map { strdup($0) }
        var env: [UnsafeMutablePointer<CChar>?] = ProcessInfo.processInfo.environment.map {
            strdup("\($0.key)=\($0.value)")
        }
        defer {
            for arg in args { free(arg) }
            for field in env { free(field) }
        }
        guard args.allSatisfy({ $0 != nil }), env.allSatisfy({ $0 != nil }) else {
            throw POSIXError(.ENOMEM)
        }
        args.append(nil)
        env.append(nil)
        var pid: pid_t = 0
        try check(posix_spawn(&pid, path, &actions, &attributes, &args, &env))
        return pid
    }
}
