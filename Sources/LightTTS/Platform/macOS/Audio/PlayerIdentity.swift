import AppKit
import Darwin

/// Bind a pause claim to one process lifetime. launchDate is nil for some
/// running applications, including bundles started outside Launch Services.
/// The kernel start time remains stable across player state changes.
enum PlayerIdentity {
    static func token(for app: NSRunningApplication) -> String? {
        guard !app.isTerminated else { return nil }
        if let date = app.launchDate { return "app-\(date.timeIntervalSince1970)" }
        let pid = app.processIdentifier
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout.size(ofValue: info))
        guard pid > 0, proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size,
            info.pbi_pid == UInt32(pid), info.pbi_start_tvsec != 0, !app.isTerminated
        else { return nil }
        return "process-\(info.pbi_start_tvsec)-\(info.pbi_start_tvusec)"
    }
}
