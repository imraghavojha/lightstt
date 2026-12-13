import Foundation

/// One ownership domain per supported application. A sandbox check, item
/// lookup or Apple event reply from one cannot delay the other's command.
/// Only the audio session queue schedules batches. It joins the batch before
/// allowing a later Start, Stop or cleanup to use any of the same controllers.
final class IndependentPlayers: MediaControlling {
    private let running: () -> [String]
    private let make: (String) -> PlayerMediaController
    private var controllers: [String: PlayerMediaController] = [:]

    init(running: @escaping () -> [String], make: @escaping (String) -> PlayerMediaController) {
        self.running = running
        self.make = make
    }

    func pausePlaying() throws -> [String] {
        let bundles = Set(running())
        controllers = controllers.filter { bundles.contains($0.key) }
        let jobs = bundles.sorted().map { bundle in
            let player = controllers[bundle] ?? make(bundle)
            controllers[bundle] = player
            return Job(player)
        }
        run(jobs)
        let claims = jobs.flatMap(\.claims)
        if jobs.contains(where: { $0.failed }) {
            throw PlayerPauseError(
                paused: claims, commanded: jobs.contains(where: { $0.commanded }))
        }
        return claims
    }

    func resume(_ players: [String]) -> [String] {
        let groups = Dictionary(grouping: players) { String($0.prefix { $0 != "|" }) }
        let jobs = groups.keys.sorted().compactMap { bundle in
            controllers[bundle].map { Job($0, restore: groups[bundle]) }
        }
        run(jobs)
        return jobs.flatMap(\.claims)
    }

    private func run(_ jobs: [Job]) {
        guard let first = jobs.first else { return }
        guard jobs.count > 1 else { return first.run() }
        let group = DispatchGroup()
        for job in jobs.dropFirst() {
            DispatchQueue.global(qos: .userInitiated).async(group: group) { job.run() }
        }
        first.run()
        group.wait()
    }

    // Writers share no process lists, commands or intent state. Each job
    // writes its own result once. All reads follow DispatchGroup.wait().
    private final class Job: @unchecked Sendable {
        private let player: PlayerMediaController
        private let restore: [String]?
        private(set) var claims: [String] = []
        private(set) var failed = false
        private(set) var commanded = false

        init(_ player: PlayerMediaController, restore: [String]? = nil) {
            self.player = player
            self.restore = restore
        }

        func run() {
            if let restore {
                claims = player.resume(restore)
                return
            }
            do {
                claims = try player.pausePlaying()
            } catch let failure as PlayerPauseError {
                claims = failure.paused
                failed = true
                commanded = failure.commanded
            } catch {
                // Unknown outcomes must also block an untargeted fallback.
                failed = true
                commanded = true
            }
        }
    }
}
