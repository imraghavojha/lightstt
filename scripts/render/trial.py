from pathlib import Path
import os,sys,subprocess,time,re,selectors,wave,json
assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
if len(sys.argv)==3:
    app = Path(sys.argv[1])/'Sources/LightTTS'
    def edit(file,old,new,plus=''):
        p=app/file
        s=p.read_text()
        assert s.count(old)==1,old
        p.write_text(s.replace(old,new)+plus)
    ctrl='AppController.swift'
    setting='Views/Settings/'
    header=setting+'SettingsHeader.swift'
    menu='Views/MenuBar/MenuBarController.swift'
    edit('LightTTSApp.swift','delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            Task { @MainActor in await menu.renderingTrial() }''')
    edit(ctrl,'private(set) var inputStatus: String?', 'private(set) var inputStatus: String?', '''
extension AppController {
    func trialSignal(_ label: String) {
        inputStatus = "Synthetic • " + label
    }
}''')
    edit(menu,'    func windowWillClose(_ notification: Notification) { settingsHost?.rootView = AnyView(EmptyView()) }',
        '''    func windowWillClose(_ notification: Notification) {
        settingsHost?.rootView = AnyView(EmptyView())
        if Trial.mode == "release" || Trial.mode == "pressure" {
            window?.delegate = nil
            window?.contentView = nil
            settingsHost = nil
            window = nil
            if Trial.mode == "pressure" {
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now()+0.1) {
                    _ = malloc_zone_pressure_relief(nil,0)
                }
            }
        }
    }''',Path('scripts/render/SettingsTrial.swift').read_text())
    edit(menu,'w.contentView = host','''if Trial.mode == "bare" {
                w.contentView = NSView()
            } else { w.contentView = host }''')
    edit(menu,'private var settingsRoot: AnyView { AnyView(SettingsView(controller: app).ignoresSafeArea()) }',
         '''private var settingsRoot: AnyView {
         if Trial.mode=="empty" || Trial.mode=="bare" { return AnyView(EmptyView()) }
         return AnyView(SettingsView(controller: app).ignoresSafeArea())
         }''')
    edit(setting+'SettingsView.swift','    var body: some View {','''    var body: some View {
        let _ = Trial.body += 1''')
    edit(setting+'LibraryPageView.swift','    private func rebuildGroups(_ history: [HistoryEntry], query: String) {','''    private func rebuildGroups(_ history: [HistoryEntry], query: String) {
        Trial.groups += 1''')
    edit(header,'        HStack {','''        let _ = Trial.header += 1
        return HStack {''')
    if sys.argv[2]=='scoped':
        for field in ['private var session =', 'var started =', 'var copiedToClipboard =']:
            edit(ctrl,'@Published '+field,field)
        edit(ctrl,'@Published var message = "" { didSet { if oldValue != message { refreshHUD() } } }',
             '''var message = "" {
        willSet { if message != newValue { objectWillChange.send() } }
        didSet { if oldValue != message { refreshHUD() } }
    }''')
        edit(ctrl,'@Published private(set) var inputStatus: String?','''let signalLabel = MicrophoneLabel()
    private(set) var inputStatus: String? {
        get { signalLabel.value }
        set { signalLabel.value = newValue }
    }''')
        edit(header,'    var header: some View {','''    var header: some View {
        StatusHeader(title: controller.settingsSelection, dark: dark,
                     signal: controller.signalLabel, devices: devices, selectedInput: $selectedInput)
    }
}

@MainActor final class MicrophoneLabel: ObservableObject {
    @Published var value: String?
}

private struct StatusHeader: View {
    let title: String
    let dark: Bool
    @ObservedObject var signal: MicrophoneLabel
    let devices: InputCatalogue
    @Binding var selectedInput: String
    var body: some View {''')
        edit(header,'Text(controller.settingsSelection)','Text(title)')
        p=app/header
        p.write_text(p.read_text().replace('controller.inputStatus','signal.value'))
    sys.exit()

from resources import sample,delta,report,summary,rounded
with wave.open('silence.wav','wb') as audio:
    audio.setparams((1,2,16000,0,'NONE','not compressed'))
    audio.writeframes(bytes(64000))
cases=[('base','kept'),('scoped','kept'),('scoped','release'),('scoped','pressure'),
       ('base','bare'),('base','empty')]
fail=[]
for action,(program,mode) in enumerate(cases+cases[::-1]):
    report('render.begin',[action,program,mode])
    p=subprocess.Popen(['./'+program,'--ui-fixture','-soundEffects','Off','-recordingSound','None','-increaseMicVolume','NO','-recordingWindow','Mini'],
        env=dict(os.environ,RENDER_MODE=mode,LIGHTTTS_TEST_AUDIO=str(Path('silence.wav').resolve()),LIGHTTTS_TEST_MODEL='uninstalled'),
        stdout=subprocess.PIPE,stderr=subprocess.PIPE,bufsize=0)
    try:
        records={}
        with selectors.DefaultSelector() as selector:
            selector.register(p.stdout,selectors.EVENT_READ)
            for stage in [*range(15),*range(20,42)]:
                while True:
                    assert selector.select(15), 'timeout'
                    line=p.stdout.readline()
                    assert line, 'exit'
                    if re.fullmatch(rb'LAB event \[[0-9, ]+\]\n',line): break
                array=json.loads(line.split(b' ',2)[2])
                assert array[0]==stage
                records[stage]=(sample(p.pid),array[1:])
                if stage in (0,3,5,14,40,41):
                    report('render.phase',[action,stage,rounded(records[stage][0]),array[1:]])
        assert p.wait(timeout=10)==0
        for before in [1,6,8,10,12]:
            a,ar=records[before]
            b,br=records[before+1]
            report('render.active',[action,before,delta(a,b),[y-x for x,y in zip(ar,br)]])
        report('render.repeat',[action,delta(records[14][0],records[40][0]),summary([[records[j][1][0]/1000] for j in range(20,40,2)])[0],
                          [round(records[j][0][4],3) for j in range(21,41,2)]])
    except Exception as e:
        if p.poll() is None: p.kill()
        p.wait()
        fail.append([action,p.returncode,len(records),[int(n) for n in re.findall(rb'\\.swift:([0-9]+)',p.stderr.read())[:4]]])
        report('render.failure',fail[-1])
assert not fail,fail
