"""CPU spans by thread around the existing release observation. Aggregate codes only."""
from pathlib import Path
import os
import sys

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
root = Path(sys.argv[1]) / "Sources/LightTTS"
assert root.resolve() != Path("Sources/LightTTS").resolve()
(root / "PostCost.swift").write_text(r'''
import Foundation
struct CostSample {
    let cpu = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
    let overall = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
    let ticks = mach_absolute_time()
    func end(_ id:Int) {
        let used = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - cpu
        let now = mach_absolute_time()
        let total = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
        fputs("MEASURE \(id) \(ticks) \(now) \(used) \(overall) \(total)\n", stderr)
    }
}
''')
def span(code, path, anchor, insert=False):
    source = root / (path+".swift")
    text = source.read_text()
    assert text.count(anchor) == 1, (code, anchor)
    start = text.index(anchor)
    if insert:
        snippet = f"CostSample().end({code}); "
    else:
        # Include open braces supplied with the tag where defaults use closures.
        start = text.index("{",start+len(anchor)-int(anchor.endswith("{"))) + 1
        snippet = f"\n        let cost{code} = CostSample(); defer {{ cost{code}.end({code}) }}\n"
    source.write_text(text[:start]+snippet+text[start:])
span(0,"FocusTarget",'LaunchTrace.mark("fixture-post")',True)
span(1,"FocusTarget","private func hasLiveFocus()")
span(2,"FocusTarget","private func requireSafeFocus(")
span(3,"Platform/macOS/Insertion/AccessibilityReadback","static func check(")
span(4,"Platform/macOS/Insertion/ClipboardSession","private func restore(")
span(5,"Platform/macOS/Insertion/ClipboardSession","func publish(")
span(6,"Views/Popup/PopupPresenter","func show(")
span(7,"Views/Popup/PopupPresenter","func hide(")
span(8,"Views/Popup/RecordingHUDView","func apply(")
span(9,"Views/Popup/RecordingHUDView","func didHide(")
span(10,"AppController","private func hide()")
span(11,"AppController","private func finishDelivery(")
span(12,"History/HistoryIndex","func save(")
span(13,"History/HistoryLibrary","private func saved(")
span(14,"History/HistoryLibrary","func commit(_ entry: HistoryEntry, audio")
span(16,"HistoryArchive","prepare?()",True)
span(17,"HistoryArchive","let result = SaveResult(",True)
span(18,"AppController","private func showPanel(")
span(19,"FocusTarget","keyUp.postToPid(pid)",True)
span(20,"Platform/macOS/Transcription/ModelSession","func selected()")
