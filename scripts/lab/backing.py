"""Run each policy in its own menu app and verify the same resting frames."""

from pathlib import Path
import sys, subprocess, os, json, re

assert __debug__
assert os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted"
folder = Path(sys.argv[1]).resolve()
assert folder != Path("Sources/LightTTS/Views/Popup").resolve()
if len(sys.argv) == 2:
    view = folder / "RecordingHUDView.swift"
    s = view.read_text()
    start = s.index("        canvas.layer = CALayer()")
    end = s.index("        root.isOpaque = false", start)
    s = (
        s[:start]
        + """        let root: CALayer
        if Backing.mode == 2 || Backing.mode == 5 {
            let host = CALayer()
            host.frame = bounds
            host.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
            layer!.addSublayer(host)
            root = host
        } else {
            canvas.layer = CALayer()
            canvas.wantsLayer = true
            canvas.frame = bounds
            canvas.autoresizingMask = [.width, .height]
            addSubview(canvas)
            root = canvas.layer!
        }
"""
        + s[end:]
    )
    idx = s.index("    private let canvas")
    view.write_text(
        s[:idx]
        + """    override var wantsUpdateLayer: Bool { Backing.mode == 1 || Backing.mode == 2 }
    override func updateLayer() { if !wantsUpdateLayer { super.updateLayer() } }
    var isMoving: Bool { stroke.animation(forKey: "path") != nil && stroke.path != nil }
    func verify(_ shown: Bool, _ island:Bool) {
        Backing.require(shape.superlayer != nil, 10)
        Backing.require(isIsland == island, 11)
        Backing.require(layer != nil, 12)
        Backing.require(closeButton.isHidden == !shown, 13)
        Backing.require(closeButton.alphaValue == (shown ? 1 : 0), 14)
        if shown {
            let point = NSPoint(x: closeButton.frame.midX, y:closeButton.frame.midY)
            let hit = hitTest(point)
            Backing.require(hit === closeButton, hit === messageLabel ? 15 : (hit === self ? 16 : (hit == nil ? 17 : 18)))
            Backing.require(closeButton.accessibilityLabel() == closeButton.toolTip, 19)
        }
    }
"""
        + s[idx:]
    )
    p = folder / "PopupPresenter.swift"
    s = p.read_text()
    key = "            Diagnostics.shared.record(.popupHidden)"
    assert s.count(key) == 1
    s = s.replace(
        key,
        key
        + """
            if Backing.mode == 3 || Backing.mode == 4 {
                panel?.contentView=nil
                hud=nil
                if Backing.mode == 4 {
                    panel?.close()
                    panel=nil
                    NSWorkspace.shared.notificationCenter.removeObserver(self)
                    NotificationCenter.default.removeObserver(self)
                }
            }""",
    )
    s = s.replace(
        "            p.isFloatingPanel = true",
        """            if Backing.mode == 4 { p.isReleasedWhenClosed = false }
            p.isFloatingPanel = true""",
    )
    key = "        if panel == nil {"
    assert s.count(key) == 1
    s = s.replace(
        key,
        """        if let panel, hud==nil {
            let view = RecordingHUDView(frame:NSRect(origin:.zero,size:panel.frame.size))
            view.autoresizingMask = [.width, .height]
            view.onCancel = { [weak self] in self?.cancel?() }
            panel.contentView = view
            hud=view
        }
"""
        + key,
    )
    p.write_text(
        s
        + """
extension PopupPresenter {
    var idle:Bool { panel?.isVisible != true && (hud == nil || hud?.accessibilityLabel() == "Idle") }
    var view: RecordingHUDView { hud! }
    var onSpace: Bool { panel!.isOnActiveSpace }
}
"""
    )
    sys.exit(0)
exe = sys.argv[2]


def test(mode, render):
    out = subprocess.run([exe, str(mode), str(int(render))], capture_output=True, timeout=60)
    rows = [json.loads(l) for l in out.stdout.splitlines() if re.fullmatch(rb"\[[0-9, ]+\]", l)]
    for row in rows:
        assert len(row) < 35
        print("LAB backing." + ("render" if render else "cost"), json.dumps(row), flush=True)
    if out.returncode != 0:
        for line in out.stdout.splitlines():
            if re.fullmatch(rb"EXPECTED \[[0-9, ]+\]", line):
                print("LAB backing.expected", json.loads(line.split(b" ", 1)[1]))
        errors = re.findall(rb"Backing.swift:([0-9]+):", out.stderr)
        print(
            "LAB backing.failed",
            [mode, int(render), out.returncode, len(rows)] + [int(n) for n in errors[:3]],
            flush=True,
        )
        return []
    assert len(rows) == (10 if render else 8)
    return rows


failed = []
if os.environ.get("HUD_ACTIVE") == "1":
    for order in [[0, 2, 1], [2, 1, 0], [1, 0, 2], [2, 0, 1]]:
        for mode in order:
            result = subprocess.run([exe, str(mode), "2"], capture_output=True, timeout=50)
            traces = [
                json.loads(l) for l in result.stdout.splitlines() if re.fullmatch(rb"\[[0-9, ]+\]", l)
            ]
            for row in traces:
                assert len(row) == 16
                print("LAB backing.motion", json.dumps(row), flush=True)
            assert result.returncode == 0 and len(traces) == 2, (mode, result.returncode)
    sys.exit(0)
for repeat in range(6):
    for order in [0, 1, 5, 2, 4, 3]:
        mode = (order + repeat) % 6
        if not test(mode, False):
            failed.append([repeat, mode])
controls = test(0, True)
for mode in [0, 5, 1, 2, 4, 3]:
    readings = test(mode, True)
    if not readings or [d[1:] for d in readings] != [c[1:] for c in controls]:
        failed.append([6, mode])
print("LAB backing.verification", failed, flush=True)
assert not failed
