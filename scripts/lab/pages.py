import os,re,subprocess,sys
from pathlib import Path
tmp=Path(sys.argv[1])
path=tmp/"source/Sources/LightTTS"
if len(sys.argv)==3:
    def replace(name, a,b):
        f=path/name
        data=f.read_text()
        assert data.count(a)==1
        f.write_text(data.replace(a,b))
    replace("LightTTSApp.swift","delegate?.catalogDidLoad()", """delegate?.catalogDidLoad()
            if let controller {
                Task { @MainActor in await PageRetention.run(controller,menu) }
            }""")
    p="Views/MenuBar/MenuBarController.swift"
    replace(p,"AnyView(SettingsView(controller: app).ignoresSafeArea())", "PageRetention.content(app)")
    with (path/p).open("a") as f:
        f.write("""
extension MenuBarController {
    var probeWindow: NSWindow { window! }
    func rebuildProbe() { menuNeedsUpdate(menu) }
}
""")
    (path/"PageRetention.swift").write_bytes(Path("scripts/lab/pages.swift").read_bytes())
else:
    from resources import report,rounded,sample
    app=tmp/"exercise.app/Contents/MacOS/LightTTS"
    child=subprocess.Popen([str(app)],env=dict(os.environ,LIGHTTTS_TEST_AUDIO="no.wav"),stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
    seq=[]
    for line in child.stdout:
        if re.fullmatch(rb'PAGES [0-9]+ [0-9]+\n',line):
            info=list(map(int,line.split()[1:]))
        if re.fullmatch(rb'HEAP [0-9]+ [0-9]+ [0-9]+\n',line):
            heap=list(map(int,line.split()[1:]))
            report('pages.snapshot',info+heap+rounded(sample(child.pid)))
            seq.append(info)
    assert child.wait(timeout=30)==0
    assert seq==[[mode,i] for mode in [13,*range(14),0] for i in range(10,61,10)]
