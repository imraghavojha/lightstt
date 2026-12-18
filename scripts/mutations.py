"""Each isolated mutation must compile and fail on the intended invariant."""
import pathlib
import subprocess
import sys

tmp = pathlib.Path(sys.argv[1])
files = list(map(pathlib.Path, sys.argv[2:]))
changes = [
    ('MediaPauseSession.swift', 'guard ownership[player]?.stage == .checking else { return false }',
     'if ownership[player]?.stage == .awaitingPause { return false }', 'overrode manual transport before Pause'),
    ('MediaPauseSession.swift', 'guard ownership[player]?.stage == .paused else { return false }',
     'if ownership[player]?.stage == nil { return true }', 'unowned Play after premature notification'),

    ('RecordingTriggerRouter.swift', 'mouse = nil\n            let pressedAt',
     'if mouse != nil { return }\n            let pressedAt', 'oracle lifecycle'),
    ('RecordingLifecycle.swift', ', self.revision == token else', ' else', 'retired opening timer fired'),
    ('RecordingLifecycle.swift', 'case .delivering: return 8', 'case .delivering: return 330', 'unbounded insertion'),
    ('RecordingLifecycle.swift', 'clock.monotonicTime - openedAt.uptime', 'clock.wallTime.timeIntervalSince(openedAt.wall)', 'wall clock changed take'),
    ('InputActivity.swift', 'requireProgress || previous', 'false || previous', 'lost held shortcut progress'),
    ('InputActivity.swift', 'silentUpdates < 32 else', 'true else', 'unbounded queued meter'),
    ('InputSession.swift', 'publishSignal()\n            // An observer may cancel and reopen a different input synchronously.\n            guard epoch == take else { return }', 'publishSignal()', 'previous meter reached a new observer'),
    ('InputSession.swift', 'retrying: attempt > 0', 'retrying: false', 'failed capture path repeated'),
    ('PlaybackTrace.swift', 'log.record(event, attempt: attempt)', 'log.record(event, attempt: log.currentAttempt())', 'late playback trace lost operation identity'),
    ('Diagnostics.swift', 'if signals == 3 {', 'if false {', 'signal storm evicted recent history'),
    ('PasteReadback.swift', 'return content.utf16.elementsEqual(text.utf16)', 'return true', 'false paste confirmation'),
    ('VolumeOwnership.swift', 'let value = read(channel) else { return [] }', 'let value = read(channel) else { continue }', 'accepted a partially writable device'),
    ('VolumeOwnership.swift', 'verifiedLayout && previous.count', 'previous.count', 'claimed mute on a new channel'),
    ('VolumeOwnership.swift', '!changed.contains(channel) && ', '', 'overwrote user volume'),
    ('RemotePlayback.swift', 'generation == token, state == .checking', 'generation == token', 'overrode a player change during lookup'),
    ('RemotePlayback.swift', 'guard owner == players else', 'guard owner != nil else', 'another player took the remote pause'),
    ('RemotePlayback.swift', 'intent.isValid(), client.snapshot() == expected,', '', 'played from a stale snapshot'),
    ('RemotePlayback.swift', 'return true\n        }\n        guard attempted', 'return sent\n        }\n        guard attempted', 'repeated a remote Play after a lost reply'),
    ('RemotePlayback.swift', 'hash.combine(opaque)', 'hash.combine(0)', 'remote item replacement ignored'),
    ('RemotePlayback.swift', '["Title", "Artist", "Album"], ', '', 'volatile item ID lost the pause claim'),
    ('RemotePlayback.swift', 'sent && observed(players, playing: true)', 'sent', 'resume reported without readback'),
    ('InputSession.swift', 'case 2 where attached:', 'case 2 where !attached:', 'headset profile rejected too early'),
    ('RouteIdentity.swift', ' && self.uid == uid', '', 'wrong microphone accepted'),
    ('InsertionContracts.swift', 'guard !submitted, !attempting', 'guard !attempting', 'duplicate publication'),
    ('InsertionService.swift', 'guard focus.receipt.mayPublish()', 'guard true', 'overwrote newer clipboard'),
    ('RecordingSession.swift', ', !claimed else', ' else', 'duplicate claim'),
    ('RecordingTriggerRouter.swift', 'recording.snapshot.sessionID == session', 'true', 'release stopped another take'),
    ('MediaPauseSession.swift', 'confirmed == "paused", players.ownershipValid(player)', 'confirmed == "paused"', 'changed item while awaiting paused reply'),
    ('MediaPauseSession.swift', 'state == "paused", players.ownershipValid(player)', 'state == "paused"', 'unintended or missing resume'),
    ('MediaPauseSession.swift', 'guard fresh == "playing" else', 'guard fresh != "dummy" else', 'claimed a manual pause'),
    ('MediaPauseSession.swift', 'guard confirmed == "paused",', 'guard confirmed != "dummy",', 'played after a manual change'),
    ('MediaPauseSession.swift', 'observe("paused", for: player)', 'true', 'unobserved pause'),
    ('MediaPauseSession.swift', '(state != "paused" || !players.ownershipValid(player))', 'false', 'reused a superseded pause after rapid restart'),
    ('MediaPauseSession.swift', 'let play = players.command(.play, for: player)', 'let play = { self.players.command(.play, for: player)() }', 'played after restart during player discovery'),
    ('MediaPauseSession.swift', 'let pause = players.command(.pause, for: player)', 'let pause = { self.players.command(.pause, for: player)() }', 'paused after cancellation during player discovery'),
    ('MediaPauseSession.swift', 'guard let reply else { resumable.insert(player); return }', 'guard let reply, reply else { resumable.insert(player); return }', 'issued a second Play after a lost reply'),
]

# Check every anchor before spending minutes compiling individual controls.
if not __debug__:
    sys.exit("Mutation tests require Python assertions")
for file, before, after, invariant in changes:
    source, = [f for f in files if f.name == file]
    assert before != after and source.read_text().count(before) == 1, (file, invariant)

for file, before, after, invariant in changes:
    source, = [f for f in files if f.name == file]
    code = source.read_text()
    assert code.count(before) == 1, (file, invariant)
    mutant = tmp/file
    mutant.write_text(code.replace(before, after))
    binary = tmp/'mutated'
    subprocess.run(['swiftc', '-whole-module-optimization', '-Onone', '-parse-as-library', *[mutant if f == source else f for f in files],
                    '-o', binary], check=True, timeout=120)
    run = subprocess.run([binary], timeout=20, capture_output=True)
    if not run.returncode or invariant.encode() not in run.stderr:
        sys.exit('Mutation not detected as intended: ' + invariant)
    print('Rejected mutation:', invariant)
