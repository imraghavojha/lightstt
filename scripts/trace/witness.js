"use strict";

// Exercise the offline reader on the hosted VM. Only counts leave that VM.
// The separate receiver has already compared every rendered byte with the
// standalone helper and checked clipboard restoration, including opaque AX.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {engine} = require("./cli");
assert.equal(process.env.RUNNER_ENVIRONMENT, "github-hosted");
assert.equal(process.env.GITHUB_ACTIONS, "true");
const [dir, launchCount, takeCount, source] = process.argv.slice(2);
assert.ok(source === undefined || source === "--virtual");
const live = source === "--virtual";
const launches = Number(launchCount), takes = Number(takeCount);
const deliveries = live ? 8 : takes;
const files = fs.readdirSync(dir).filter(s => /^local-[0-7]\.jsonl$/.test(s)).sort().reverse();
assert.ok(files.length > 0 && files.length <= 8);
const data = files.map(file => fs.readFileSync(path.join(dir, file), "utf8")).join("");
const {summary, timeline, attempts, resources} = engine.read(data);
const count = event => timeline.filter(t=>t.event === event).length;
for (const key of ["invalid","duplicate","missing","dropping"]) assert.equal(summary[key],0,key);
assert.equal(summary.sessions,launches);
assert.equal(summary.revisions.length,1);
assert.ok(summary.revisions[0] === process.env.GITHUB_SHA.slice(0,12));
assert.equal(summary.starts,takes);
assert.equal(attempts.length,takes);
const required = ["launch", "modelCatalogReady", "helperSpawned", "helperExited", "quitApproved", "shutdown"];
for (const name of required) assert.equal(count(name), launches, name);
for (const name of ["start","captureLive"]) assert.equal(count(name),takes,name);
for (const name of ["stop","drainedFrames","inference","reply","helperReadUS","helperInferenceUS",
                    "deliveryClaimed","clipboardVerified","pastePosted","submitted","clipboardRestored",
                    "historySaved"]) assert.equal(count(name),deliveries,name);
assert.equal(count("fileInput"),live ? 0 : takes);
assert.equal(count("routeVerified"),live ? takes : 0);
if (live) {
    for (const name of ["hotkeyInstalled","microphoneGranted","accessibilityGranted","togglePressed",
                        "pushPressed","pushReleased","cancelPressed","popupVisible"]) assert.ok(count(name)>0,name);
    assert.equal(summary.cancelled,2);
    assert.equal(count("samplesArrived"),takes);
    assert.ok(count("sealVerified") >= deliveries);
    for (const t of attempts) {
        const rows = timeline.filter(r=>r.take === t.take);
        const requested = rows.find(r=>r.event==="requestedRoute")?.value;
        assert.ok(t.source === "pinned" && requested > 0);
        for (const name of ["selectedRoute","actualRoute"]) {
            const devices = rows.filter(r=>r.event===name);
            assert.ok(devices.length > 0 && devices.every(r=>r.value === requested), name);
        }
        for (const name of ["routeVerified","samplesArrived","receiving"])
            assert.ok(rows.some(r=>r.event===name) || (name==="receiving" && t.outcome==="cancelled"),name);
        if (t.outcome === "cancelled")
            assert.ok(!rows.some(r=>["inference","pastePosted","submitted","historySaved"].includes(r.event)));
    }
}
for (const name of ["previousExitUnknown","recoveredTail","helperWaitFailed","helperTimingMissing",
                    "helperExitUnexpected","routeMismatch","routeFailed","failure","timeout","historyFailed"])
    assert.equal(count(name),0,name);
assert.equal(count("pasteObserved")+count("pasteUnconfirmed"), deliveries);
for (const t of attempts) {
    if (live && t.outcome === "cancelled") continue;
    assert.ok(t.source === (live ? "pinned" : "file") && t.helperMS > 0 && t.stopToPostMS > 0, "missing timing");
    assert.ok(["observed","unconfirmed"].includes(t.outcome), "missing delivery outcome");
    assert.equal(t.stopToProofMS !== null, t.outcome === "observed");
    assert.ok(t.group, "missing comparison context");
}
const readings = resources.filter(r=>r.scope === "combined" && r.count === 2 && r.footprintMiB>0);
assert.ok(readings.length >= takes);
console.log("Trace check passed", {launches,takes,events:summary.records,bytes:Buffer.byteLength(data),
    activeReadings:readings.length,observed:summary.observed,unconfirmed:count("pasteUnconfirmed")});
