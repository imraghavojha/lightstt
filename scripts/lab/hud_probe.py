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
    "        closeButton.isHidden = !visible",
    """        if HUDCost.mode & 2 != 0 {
            if closeButton.isHidden != !visible { closeButton.isHidden = !visible }
            if closeButton.alphaValue != (visible ? 1 : 0) { closeButton.alphaValue = visible ? 1 : 0 }
            if closeButton.toolTip != help {
                closeButton.toolTip = help
                closeButton.setAccessibilityLabel(help)
            }
            if visible {
                let frame = NSRect(x: center.x - 11, y: center.y - 12, width: 22, height: 24)
                if closeButton.frame != frame { closeButton.frame = frame }
            }
            return
        }
        closeButton.isHidden = !visible""",
)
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
