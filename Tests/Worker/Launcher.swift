import Darwin
import Foundation

// Only the test target substitutes the trace sink. The real launcher sets up
// all descriptors and spawn options, including the child's signal mask.
enum LaunchTrace {
    static func mark(_ label: String) {}
}

@main enum SignalChecks {
    private static func trial(mask: Bool, ignored: Bool) throws -> Int32 {
        let executable = URL(fileURLWithPath: CommandLine.arguments[1])
        var prior = sigset_t()
        var signals = sigset_t()
        sigemptyset(&signals)
        sigaddset(&signals, SIGTERM)
        if !mask { sigemptyset(&signals) }
        precondition(pthread_sigmask(SIG_BLOCK, &signals, &prior) == 0)
        defer { pthread_sigmask(SIG_SETMASK, &prior, nil) }
        let old = ignored ? signal(SIGTERM, SIG_IGN) : nil
        defer { if ignored { signal(SIGTERM, old) } }
        let null = open("/dev/null", O_RDWR)
        guard null >= 0 else { throw POSIXError(.EIO) }
        defer { close(null) }
        let pid = try HelperLauncher.spawn(executable, command: null, reply: null, audio: null)
        var status: Int32 = 0
        var waited: pid_t
        repeat { waited = waitpid(pid, &status, 0) } while waited < 0 && errno == EINTR
        guard waited == pid, status & 0x7f == 0 else { throw POSIXError(.ECHILD) }
        return status >> 8
    }

    static func main() throws {
        let direct = try trial(mask: false, ignored: false)
        let masked = try trial(mask: true, ignored: false)
        let inherited = try trial(mask: false, ignored: true)
        let finished = DispatchSemaphore(value: 0)
        print("Direct, blocked, ignored", direct, masked, inherited)
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let dispatch = try trial(mask: false, ignored: false)
                print("Background dispatch", dispatch)
                guard direct == 0 && masked == 0 && inherited == 0 && dispatch == 0 else {
                    print("FAIL inherited cancellation signal state")
                    exit(1)
                }
                finished.signal()
            } catch { exit(2) }
        }
        precondition(finished.wait(timeout: .now() + 10) == .success)
        print("PASS inference children accept SIGTERM from all four launch contexts")
    }
}
