from pathlib import Path
import sys
app=Path(sys.argv[1])/'Sources/LightTTS'
def edit(name, old, new):
    p=app/(name+'.swift')
    code=p.read_text()
    assert code.count(old)==1, old
    p.write_text(code.replace(old,new))

menu='Views/MenuBar/MenuBarController'
# Use the very same template/deferred HUD as the earlier meter experiment.
edit(menu,'    static let mark = name != "stock"', '    static let mark = ["both","overlap","defer"].contains(name)')
edit(menu,'    static let lazyViews = name != "stock"', '    static let lazyViews = mark')
edit(menu,'    private let inputs = InputCatalogue.shared', '''    private lazy var inputs = InputCatalogue.shared''')
edit(menu,'        self.app = app','''        self.app = app
        if MeterVariant.name != "defer" { _ = InputCatalogue.shared }''')
edit('LightTTSApp','await menu.sampleMeter()', 'await menu.bootStudy()')
edit('InputDevices','''    private init() {
        for selector in''', '''    private(set) var read = false
    private init() {
        LaunchTrace.mark("inputs-init")
        if ["worker", "overlap"].contains(MeterVariant.name) {
            Task.detached(priority: .userInitiated) { [self] in
                listen()
                await refresh()
            }
        } else {
            listen()
            refresh()
        }
    }

    private nonisolated func listen() {
        for selector in''')
edit('InputDevices','''        refresh()
    }

    func choices''','''        LaunchTrace.mark("inputs-listen")
    }

    func choices''')
edit('InputDevices','''            refreshing = false''','''            refreshing = false
            if !read {
                read = true
                LaunchTrace.mark("inputs-complete")
            }''')
edit('History/HistoryLibrary','''FileManager.default.temporaryDirectory.appendingPathComponent(
                "LightTTS-Fixture", isDirectory: true)''','''URL(fileURLWithPath: ProcessInfo.processInfo.environment["START_DIRECTORY"]!, isDirectory:true)''')
with (app/(menu+'.swift')).open('a') as stream:
    stream.write('''
extension MenuBarController {
    func bootStudy() async {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        precondition(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] != nil)
        func phase(_ name: String) {
            print("PHASE", name, app.history.count)
            fflush(stdout)
        }
        phase("ready")
        app.start()
        precondition(app.recordingPanelVisible && app.state == "recording")
        LaunchTrace.mark("opened")
        phase("opened")
        try! await Task.sleep(nanoseconds: 230_000_000)
        app.cancel()
        precondition(!app.recordingPanelVisible && app.state == "idle")
        try! await Task.sleep(nanoseconds: 180_000_000)
        phase("repeat")
        LaunchTrace.mark("menu-start")
        menuNeedsUpdate(menu)
        LaunchTrace.mark(inputs.read ? "menu-complete" : "menu-pending")
        precondition(menu.numberOfItems > 0)
        for _ in 0..<500 where !inputs.read { try! await Task.sleep(nanoseconds: 10_000_000) }
        precondition(inputs.read)
        phase("choices")
        try! await Task.sleep(nanoseconds: 35_000_000)
        exit(0)
    }
}
''')
