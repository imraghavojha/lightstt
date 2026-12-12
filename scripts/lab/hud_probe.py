from pathlib import Path
import sys

root = Path(sys.argv[1])
assert root.resolve() != Path("Sources/LightTTS/Views/Popup").resolve()
view = root / "RecordingHUDView.swift"
text = view.read_text()


def change(a, b):
    global text
    assert text.count(a) == 1
    text = text.replace(a, b)


change(
    "            let animation = CASpringAnimation(keyPath: key)",
    """            if HUDCost.mode & 4 != 0, let old = fromValue as? NSObject, old.isEqual(toValue),
                shape.animation(forKey:key) == nil { continue }
            let animation = CASpringAnimation(keyPath: key)""",
)
change(
    "    func didHide() {",
    """    var animatedCount: Int {
        [shape,barGroup,stroke,icon,badge,dot,spinner].reduce(0) {
            $0 + ($1.animationKeys()?.count ?? 0)
        }
    }
    func correctButton(_ active:Bool, island:Bool) -> Bool {
        let expected = state == "error" ? "Dismiss" : island ? "Cancel transcription" : "Cancel"
        return island == isIsland && closeButton.toolTip == expected
            && closeButton.accessibilityLabel() == expected && closeButton.isHidden == !active && closeButton.alphaValue == (active ? 1 : 0)

    }
    func didHide() {
        let trim = HUDCost.mode & 1 != 0
        if trim {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for layer in [shape,barGroup,stroke,icon,badge,dot,spinner] { layer.removeAllAnimations() }
        }
        defer { if trim { CATransaction.commit() } }
""",
)
view.write_text(text)
with (root / "PopupPresenter.swift").open("a") as f:
    f.write("""
extension PopupPresenter {
    var outstanding:Int { hud!.animatedCount }
    var closed:Bool { panel?.isVisible == false && hud?.accessibilityLabel() == "Idle" }
    func validControls(_ show:Bool,island:Bool) -> Bool { hud!.correctButton(show,island:island) }
}
""")

panel = root / "PopupPresenter.swift"
text = panel.read_text()
change(
    "let appearing = !p.isVisible || wasHiding",
    """let replace = HUDCost.mode & 2 != 0 && (state == "done" || state == "error")
        if replace { hud.didHide() }
        let appearing = !p.isVisible || wasHiding || replace"""
)
change(
    "    var outstanding:Int",
    """    var renderedLabel:String? { hud?.accessibilityLabel() }
    var keyNumber:Int { panel!.windowNumber }
    var onSpace:Bool { panel!.isOnActiveSpace }
    var frame:NSRect { panel!.frame }
    var outstanding:Int"""
)
panel.write_text(text)
