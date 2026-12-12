"""Fit the retained-worker harness to a controlled hardware-routing comparison.
All engine choices consume the production PCM protocol and immutable V3 files.
Compare exact text with the default before accepting any timing conclusion.
"""
from pathlib import Path
import os

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
swift = Path("Sources/LightTTSInference/Engines.swift")
s = swift.read_text()
tag = 'else { models = try await AsrModels.load(from: directory, version: variant) }'
assert s.count(tag) == 1
swift.write_text(s.replace(tag, '''else {
            let config = AsrModels.defaultConfiguration()
            switch ProcessInfo.processInfo.environment["LAB_COMPUTE"] {
            case "all": config.computeUnits = .all
            case "cpu": config.computeUnits = .cpuOnly
            case "gpu": config.computeUnits = .cpuAndGPU
            case "control":
                precondition(config.computeUnits == .cpuAndNeuralEngine)
            default: preconditionFailure()
            }
            models = try await AsrModels.load(from: directory, configuration: config, version: variant)
        }'''))
p = Path("scripts/lab/compact.py")
s = p.read_text()
s = s.replace('arms = ["stock", "compact", "uncached"]', 'arms = ["control", "cpu", "all", "gpu"]')
s = s[:s.index("        if arm ==")] + '''        env["MallocLargeCache"] = "0"
        env["LAB_COMPUTE"] = arm
        self.arm = arm
''' + s[s.index("        # First reserve"):]
s = s.replace('assert text == reference.setdefault(name, text), "content changed"', '''
        if self.arm == "control":
            assert reference.setdefault(name, text.encode()) == text.encode(), "unstable reference"
        epoch_data[self.arm] = text.encode()
        ''')
s = s[:s.index('for model_name in')] + '''
model = next(m for m in catalog if m["id"] == "parakeet-v3")
metrics = defaultdict(list)
reference = {}
errors = defaultdict(int)
for epoch in range(8):
    def order(i):
        row = [arms[(k + i + epoch) % 4] for k in (0, 1, 3, 2)]
        return row[::-1] if (epoch // 4) % 2 else row
    plan = clips * 2 + ["short", "brief", "short", "long"]
    rng.shuffle(plan)
    plan = ["short", *plan, "extended", "short", "short"]
    # Four co-resident V3 helpers caused hundreds of MiB of disk reads
    # per request. Only keep the resident worker a user would actually have.
    rows = [{} for _ in plan]
    texts = [{} for _ in plan]
    for arm in order(0):
        w = Worker(arm)
        try:
            w.request("warm", model=model)
            metrics[arm + ".load"].append([(monotonic() - w.start) * 1000, *sample(w.pid)])
            for i, name in enumerate(plan):
                phase = "first" if not i else "extended" if name == "extended" else "warm"
                epoch_data = texts[i]
                row = rows[i][arm] = w.transcribe(name)
                metrics[arm + "." + phase].append(row)
            sleep(2)
            metrics[arm + ".settled"].append(sample(w.pid))
            w.close()
        finally:
            w.abort()
    for i, name in enumerate(plan):
        matches = [int(texts[i][arm] == reference[name]) for arm in arms]
        for arm, ok in zip(arms, matches):
            errors[arm] += 1 - ok
        report("compute.trial", [epoch, i, name, matches, *[rows[i][a] for a in arms]])
for key, rows in metrics.items():
    report("compute." + key, summary(rows))
for arm in arms:
    rows = metrics[arm + ".warm"]
    assert len(rows) == 176
    report("cpu." + arm, round(sum(v[1] for v in rows), 3))
report("compute.mismatches", dict(errors))
assert len(reference) == len(inputs) and not any(errors.values())
'''
compile(s, str(p), 'exec')
p.write_text(s)
