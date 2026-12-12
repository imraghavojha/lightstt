import os, sys, json, selectors, re, subprocess, array, random, wave
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"

experiment = os.getenv("TWEEN_STUDY") == "transaction"
if len(sys.argv) == 2:
    root = Path(sys.argv[1]) / "Sources/LightTTS"

    def edit(file, key, value):
        p = root / file
        text = p.read_text()
        assert text.count(key) == 1, (file, key)
        p.write_text(text.replace(key, value))

    edit(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            Task { @MainActor in await menu.meterTest() }""",
    )
    menu = root / "Views/MenuBar/MenuBarController.swift"
    menu.write_text(menu.read_text() + "\n" + Path("scripts/meter/Trial.swift").read_text())
    hud = "Views/Popup/RecordingHUDView.swift"
    tag = "        let changed = motion.update(value, scale: stroke.contentsScale, island: isIsland)"
    edit(
        hud,
        tag,
        """        let target = CGFloat(min(1, max(0, value)))
        precondition(isIsland == Trial.island)
        defer { Trial.observe(target,level,stroke.contentsScale) }
        let changed = motion.update(value, scale: stroke.contentsScale, island: isIsland)
        if changed { Trial.rendered += 1 }""",
    )
    if experiment:
        tag = "        CATransaction.begin()\n        CATransaction.setAnimationDuration(interval)"
        edit(
            hud,
            tag,
            """        if !Trial.nested && !isIsland {
            drawMeter(duration: interval)
            return
        }
"""
            + tag,
        )
        edit(
            hud,
            "step.fromValue = stroke.presentation()?.path ?? stroke.path",
            """if Trial.settled && stroke.animation(forKey: "path") == nil {
                step.fromValue = stroke.path
            } else {
                step.fromValue = stroke.presentation()?.path ?? stroke.path
            }""",
        )
    else:
        edit(
            hud,
            "private let stroke = CAShapeLayer()",
            """
        private let stroke = CAShapeLayer()
        private let cachedTween = CABasicAnimation(keyPath: "path")
        """,
        )
        edit(
            hud,
            'let step = CABasicAnimation(keyPath: "path")\n            step.fromValue = stroke.presentation()?.path ?? stroke.path',
            """let step = Trial.reuse ? cachedTween : CABasicAnimation(keyPath: "path")
                if Trial.current { step.fromValue = stroke.presentation()?.path ?? stroke.path }""",
        )
    p = root / hud
    p.write_text(p.read_text() + "\n" + Path("scripts/meter/Probe.swift").read_text())
    edit(
        "AudioCapture.swift",
        "                while let self {",
        "                let epoch=ProcessInfo.processInfo.systemUptime\n                while let self {",
    )
    edit(
        "AudioCapture.swift",
        "Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)",
        "Thread.sleep(forTimeInterval:max(0,epoch+Double(file.framePosition)/16000-ProcessInfo.processInfo.systemUptime))",
    )
    sys.exit()
from fixtures import sound
from resources import sample, rounded, report, delta

sound("spoken", "The quick brown fox jumps over the lazy dog.")
with wave.open("spoken.wav", "rb") as x:
    phrase = array.array("h", x.readframes(x.getnframes()))
assert len(phrase) <= 60 * 1024 and any(phrase)
n = 60 * 1024
noise = random.Random(56)
speech = phrase + array.array("h", [0]) * (n - len(phrase))
pause = array.array("h", [0]) * n
ambient = array.array("h", (noise.randrange(-82, 83) for _ in range(n)))
variable = array.array(
    "h", (noise.randrange(-20 - 14 * (x // 1024), 20 + 14 * (x // 1024)) for x in range(n))
)
stream = speech + pause + ambient + variable
with wave.open("meter.wav", "wb") as out:
    out.setparams((1, 2, 16000, 0, "NONE", ""))
    out.writeframes(stream.tobytes())

variants = ["explicit-mini", "implicit-mini", "cache-mini", "shared-mini"]
if experiment:
    variants = ["explicit-mini", "direct-mini", "settled-mini", "together-mini"]
order = [variants[k % 4 :] + variants[: k % 4] for k in range(4)]
bad = []
for index, block in enumerate(order + [order[2][::-1], order[0][::-1]]):
    for test in block:
        name = test if experiment or index % 2 == 0 else test.replace("-mini", "-island")
        with subprocess.Popen(
            [
                "./Run.app/Contents/MacOS/LightTTS",
                "--ui-fixture",
                "-soundEffects",
                "Off",
                "-recordingSound",
                "None",
                "-increaseMicVolume",
                "NO",
                "-recordingWindow",
                "Island" if name.endswith("-island") else "Mini",
            ],
            env=dict(
                os.environ,
                LIGHTTTS_TEST_AUDIO=str(Path("meter.wav").resolve()),
                LIGHTTTS_TEST_MODEL="uninstalled",
                TRIAL=name,
            ),
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            bufsize=0,
        ) as p:
            try:
                with selectors.DefaultSelector() as sel:
                    sel.register(p.stdout, selectors.EVENT_READ)
                    proof = None
                    for phase in range(5):
                        while True:
                            assert sel.select(15), "deadline"
                            line = p.stdout.readline()
                            assert line, ("exit", index, name, phase)
                            if re.fullmatch(rb"LAB animation \[[0-9, -]+\]\n", line):
                                proof = json.loads(line.split(b" ", 2)[2])
                                report("animation." + name, proof)
                                continue
                            if re.fullmatch(rb"LAB meter \[[0-9, ]+\]\n", line):
                                break
                        row = json.loads(line.split(b" ", 2)[2])
                        current = sample(p.pid)
                        assert row[0] == 60 * phase
                        if phase > 0:
                            report(
                                "meter." + name,
                                [
                                    index,
                                    phase,
                                    row[1] - prev[1],
                                    row[2],
                                    row[3] - prev[3],
                                    delta(last, current),
                                ],
                            )
                        prev = row
                        last = current
                    assert p.wait(timeout=10) == 0
                    if experiment:
                        assert len(proof) == 9
                        a, b, c, d = proof[5:]
                        if not (155 < a < 870 and abs(a - b) < 180 and b < c < 999 and d == 1000):
                            bad.append([index, variants.index(test), 2])
                        proof = proof[:5]
                    assert len(proof) == 5
                    low, mid, second, high, finish = proof
                    if not (
                        low <= 2
                        and 125 <= mid <= 800
                        and mid + 75 <= second < high
                        and high >= 995
                        and 595 <= finish <= 605
                    ):
                        bad.append([index, variants.index(test)])
            finally:
                if p.poll() is None:
                    p.kill()
report("meter.totals", [24, len(stream) * 24])

assert not bad, bad
