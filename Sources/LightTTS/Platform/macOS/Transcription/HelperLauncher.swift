import Darwin
import Foundation
import LightTTSCore

/// Create a child with exactly three private channels. Build dup2 actions
/// from descriptors above all destinations so the mapping also works when
/// the parent was launched with a closed standard descriptor.
enum HelperLauncher {
    static func spawn(_ executable: URL, command: Int32, reply: Int32, audio: Int32) throws -> pid_t
    {
        var actions: posix_spawn_file_actions_t?
        try check(posix_spawn_file_actions_init(&actions))
        defer { posix_spawn_file_actions_destroy(&actions) }
        var copies: [Int32] = []
        defer { for fd in copies { close(fd) } }
        for (original, destination) in [(command, STDIN_FILENO), (reply, 3), (audio, 4)] {
            let source = fcntl(original, F_DUPFD_CLOEXEC, 5)
            guard source >= 0 else { throw POSIXError(.EIO) }
            copies.append(source)
            try check(posix_spawn_file_actions_adddup2(&actions, source, destination))
            try check(posix_spawn_file_actions_addclose(&actions, source))
        }
        var environment = ProcessInfo.processInfo.environment
        HelperAllocation.configure(&environment)
        if environment["LIGHTTTS_TRACE"] == "1", fcntl(STDERR_FILENO, F_GETFD) != -1,
            ![command, reply, audio].contains(STDERR_FILENO)
        {
            try check(posix_spawn_file_actions_addinherit_np(&actions, STDERR_FILENO))
        } else {
            try check(
                posix_spawn_file_actions_addopen(&actions, STDERR_FILENO, "/dev/null", O_WRONLY, 0))
        }
        try check(posix_spawn_file_actions_adddup2(&actions, STDERR_FILENO, STDOUT_FILENO))
        environment["LIGHTTTS_REPLY_FD"] = "3"
        environment["LIGHTTTS_PCM_FD"] = "4"
        var envp = environment.map { strdup("\($0.key)=\($0.value)") }
        defer { for entry in envp { free(entry) } }
        guard !envp.contains(where: { $0 == nil }), let arg = strdup(executable.path) else {
            throw POSIXError(.ENOMEM)
        }
        defer { free(arg) }
        envp.append(nil)
        var argv: [UnsafeMutablePointer<CChar>?] = [arg, nil]
        var attributes: posix_spawnattr_t?
        try check(posix_spawnattr_init(&attributes))
        defer { posix_spawnattr_destroy(&attributes) }
        try HelperProcess.configure(&attributes)
        var pid: pid_t = 0
        LaunchTrace.mark("helper-spawn-start")
        try check(posix_spawn(&pid, executable.path, &actions, &attributes, &argv, &envp))
        #if LIGHTTTS_EXERCISE
            DispatchQueue.main.async { HostedInteraction.launches += 1 }
        #endif
        return pid
    }

    private static func check(_ status: Int32) throws {
        guard status == 0 else { throw POSIXError(POSIXErrorCode(rawValue: status) ?? .EIO) }
    }
}
