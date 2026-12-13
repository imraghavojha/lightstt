# When the broken permission control cancels promptly

[Release tests](../reliability.md) · [Scripted player](../../../scripts/players/Preflight.swift) · [Mutation recipe](../../../scripts/players/preflight.sh) · [Recorded samples](local-measurements.jsonl)

The first full local verification of [db44d0e](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5) on x86-64 Linux, Swift 6.1.2, **exited 1**. The ordinary adapter returned in 187 and 233 µs during cancellation of a blocked permission query with one and two players. Both returned the expected player state. The serial-query control failed as intended. The next control deletes both `preflight.signal()` calls in [MediaGate](../../../Sources/LightTTS/MediaPauseSession.swift). With this deliberate defect, the single-player case returned after 85 µs. Only the two-player case hit the 300 ms limit (300,150 µs). The shell requires **two** such misses. One failure was insufficient to certify the control.

The identical suite in a second clean checkout measured 94 and 204 µs with the normal adapter. The broken one hit 300,164 and 300,930 µs. Both expected failures were detected on this attempt. The original failure remains in `release-clean`, alongside the distinct `release-clean-2`. A count of zero literal FAIL lines in the archive is possible when a shell assertion exits without printing that word.

## Why both observations are possible

In [PlayerPermissionProbe.visit](../../../Sources/LightTTS/Playback/PlayerPermission.swift) the worker can enter the permission query **before** the consumer checks whether the operation is active. The original barrier waits for the worker to enter. Stop can invalidate the operation before the consumer reaches the wait. The consumer then exits without needing a wake signal. If the consumer already committed to the wait, suppressing the signal blocks it. Worker entry does not guarantee that the consumer took the latter path.

I replayed only the single-player case in disposable copies with a semaphore between two selected points. The early order stops the operation after dispatching the worker and before the consumer's active check. The waiting order allows that check to pass first. Both wait for the worker to start, then release the consumer after Stop. The original 300 ms limit, retry and stale-authorization checks stay in force. Five independent processes per cell used the source and the same deleted-signal mutation.

| Adapter | Stop relative to eligibility check | Prompt returns | Range in µs | Exit |
|---|---|---:|---:|---:|
| Original | Before | 5/5 | 127–1,390 | 0 |
| Original | After | 5/5 | 77–4,485 | 0 |
| Missing wake signals | Before | 5/5 | 71–814 | 0 |
| Missing wake signals | After | 0/5 | 300,179–301,673 | 44 |

This explains a possible failure mechanism without assigning a thread schedule to the original run. The broken adapter **is detectable** when the wait is reached. It is not guaranteed to reach it. These are simulated players, with no audio output or macOS permissions involved. The frozen suite retains both required failures and can fail spuriously. Before relying on this as a deterministic merge check, synchronize the test with the decision to wait. Preserve the early order as a distinct case. Neither increasing the timeout nor accepting a single miss can prove both paths.

## Reproduce this diagnosis

Run the regular test with `scripts/players/preflight.sh --mutate`. The schedule of the unsynchronized case depends on the host. The numeric rows under `preflight-order` give flags for the missing-signal adapter and the later schedule, followed by the status and five durations in µs. The following one-off diagnostic is kept here to reproduce the causal test, outside the active test suite. From a full checkout containing the commit, save the code in a private scratch file and use Python 3 with Swift on PATH from the repository root.

```python
"""Reproduce the authorization cancellation mutation without changing tracked files."""
from pathlib import Path
import subprocess, os, json, tempfile,re
rev='db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5'
def gitfile(path):return subprocess.check_output(['git','show',rev+':'+path],text=True)
src=gitfile('Sources/LightTTS/Playback/PlayerPermission.swift')
app=gitfile('Sources/LightTTS/MediaPauseSession.swift')
player=gitfile('Tests/ScriptedPlayers/ImmediatePlayer.swift')
test=gitfile('scripts/players/Preflight.swift')
def change(body, old, new):
    assert body.count(old)==1
    return body.replace(old,new)
sync="""
enum Schedule {
    static let early = CommandLine.arguments.last=="early"
    static let first = DispatchSemaphore(value: 1)
    static let reached = DispatchSemaphore(value: 0)
    static let retired = DispatchSemaphore(value: 0)
    static func pauseOnce() {
        if first.wait(timeout: .now()) == .success {
            reached.signal()
            precondition(retired.wait(timeout: .now()+2) == .success)
        }
    }
}
"""
a='for key in pending.keys { request(key) }'
src=change(src,a,a+'\n        if Schedule.early { Schedule.pauseOnce() }')
a='guard ready.wait(timeout: deadline) == .success'
src=change(src,a,'if !Schedule.early { Schedule.pauseOnce() }\n            '+a)
src+=sync
test=change(test,'        gate.stop()\n        let onTime = done.wait','''        precondition(Schedule.reached.wait(timeout: .now()+2) == .success)
        gate.stop()
        Schedule.retired.signal()
        let onTime = done.wait''')
test=test.split('    static func main() {')[0]+"""    static func main() {
        if !cancel(true) { exit(44) }
    }
}
"""
with tempfile.TemporaryDirectory() as d:
    work=Path(d)
    for fault in (False,True):
        files=[src,player,test,app if not fault else re.sub('(?m)^.*preflight.signal\\(\\).*$','',app)]
        if fault: assert app.count('preflight.signal()')==2 and 'preflight.signal()' not in files[-1]
        names=[]
        for i,data in enumerate(files):
            name=f"Stage{i}.swift"
            (work/name).write_text(data)
            names.append(name)
        subprocess.run(['swiftc','-O','-parse-as-library',*names,'-o','diagnose'],cwd=d,check=True)
        for step in ('early','waiting'):
            trials=[]
            for n in range(5):
                p=subprocess.run(['./diagnose',step],cwd=d,capture_output=True,text=True,timeout=9)
                assert p.returncode==(44 if fault and step=='waiting' else 0),p.returncode
                code,ok,elapsed=json.loads(p.stdout.split('LAB preflight.cancel ')[1])
                assert code==1 and ok==int(not(p.returncode))
                trials.append(elapsed)
            print('LAB permission.order',[int(fault),int(step=='waiting'),p.returncode,trials])
```
