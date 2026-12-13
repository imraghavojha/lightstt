"use strict";

const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const fs = require("node:fs");
const {page, labels, engine, synthetic} = require("./cli");
const oldText = synthetic(false), text = synthetic(true);
const current = engine.read(text), baseline = engine.read(oldText);
const raw = text.trim().split("\n").map(s => JSON.parse(s));
const lines = a => a.map(row => JSON.stringify(row)+"\n").join("");
const changed = mutate => {
    const clone = JSON.parse(JSON.stringify(raw));
    mutate(clone);
    return engine.read(lines(clone));
};

assert.equal(current.summary.records,826);
assert.equal(current.summary.observed,25);
assert.equal(current.summary.cancelled,1);
assert.equal(current.summary.invalid,0);
assert.equal(current.summary.incidents,2);
assert.deepEqual(current.incidents.map(r=>r.event),["pasteUnconfirmed","inputStalled"]);
assert.equal(current.attempts[25].stopToProofMS,null);
assert.equal(current.attempts[25].stopToPostMS,119);
assert.deepEqual(engine.distribution([4,null,2,1,3]),{n:4,p50:2,p95:4});
assert.deepEqual(engine.distribution([null]),{n:0,p50:null,p95:null});
const differences = engine.compare(baseline,current).rows;
assert.equal(differences.length,8);
assert.equal(differences[2].result,"too few");
assert.equal(differences[4].oldP95,140);
assert.equal(differences[4].newP95,140);
assert.equal(differences[6].oldP95,194);
assert.equal(differences[6].newP95,234);
assert.equal(differences[6].oldN,24);
assert.equal(differences[6].result,"review increase");
assert.deepEqual(engine.compareDays(engine.read(oldText+text)).rows,differences);
assert.equal(engine.compare(current,current).rows.length,0);
assert.equal(engine.compare(current,baseline).rows.length,0);
assert.equal(engine.compare(baseline,changed(a=>a.forEach(row=>row.info.os[0]++))).rows.length,0);
for (const [key,value] of [["recordingOptions",0],["modelPolicy",0],["claimedDefault",0],
                            ["drainedFrames",160000],["deliveryOptions",1]]) {
    const distinct = changed(a=>a.filter(r=>r.event===key).forEach(r=>r.value=value));
    assert.equal(engine.compare(baseline,distinct).rows.length,0,key);
}
const resources = current.trends;
assert.deepEqual(resources.map(r=>r.scope),["app","helpers","combined"]);
assert.equal(resources[0].cpuMS,335.4);
assert.equal(resources[1].cpuMS,1716);
assert.equal(resources[2].cpuMS,2051.4);
assert.ok(Math.abs(resources[2].readMiB - 78*65536/1048576) < 0.001);
assert.equal(resources[2].peakMiB,65+2*6*4096/1048576);
assert.ok(current.resources.every(x=>x.energyMJ===null));
const unavailable = changed(a => delete a.filter(r=>r.usage)[2].usage.processes[1].counters);
assert.equal(unavailable.resources[7].coverage,"unavailable");
assert.equal(unavailable.resources[8].footprintMiB,null);
assert.equal(unavailable.resources[9].coverage,"interval");
assert.equal(unavailable.resources[11].coverage,"snapshot");
const churn = changed(a=>a.filter(r=>r.usage)[2].usage.processes[1].worker=3);
assert.equal(churn.resources[8].cpuMS,null);
assert.equal(churn.resources[11].cpuMS,null);
assert.equal(churn.resources[14].coverage,"interval");
assert.equal(churn.resources[14].lifetimePeakMiB,null);

const interrupted = changed(a => { a.find(r=>r.event==="deliveryClaimed").event="traceEnabled"; });
assert.equal(interrupted.attempts[0].stopToProofMS,null);
assert.equal(interrupted.resources[8].coverage,"snapshot");
assert.equal(interrupted.resources[8].cpuMS,null);
assert.equal(engine.compare(baseline,interrupted).rows.length,0);
const woke = changed(a => { a.find(r=>r.event==="deliveryClaimed").event="wake"; });
assert.equal(woke.resources[8].cpuMS,null);
const newModel = changed(a=>{a.filter(r=>r.event==="togglePressed")[2].event="warming";});
assert.equal(newModel.attempts[2].mode,"first ready");
const previous = engine.read(lines(raw.slice(0,21)) + oldText.replace('"launch"','"previousExitUnknown"'));
const unknown = previous.incidents.find(row=>row.event==="previousExitUnknown");
assert.ok(unknown && unknown.session === 1 && unknown.take === 1 && unknown.before.includes("stop"));
const missing = changed(a=>a.splice(12,1));
assert.equal(missing.summary.missing,1);
assert.equal(engine.compare(baseline,missing).rows.length,0);
const twice = engine.read(text+text);
assert.equal(twice.summary.duplicate,826);
assert.equal(twice.summary.observed,25);
const damaged = engine.read(text+'{"partial"');
assert.equal(damaged.summary.invalid,1);
const secret = "PRIVATE-CONTENT-NOT-ALLOWED";
const injected = [
    {...raw[0],secret}, {...raw[0],event:secret}, {...raw[0],take:secret},
    {...raw[0],info:{...raw[0].info,version:[secret]}}, {...raw[0],us:-1},
    {...raw[0],wallMS:true}, {...raw[0],value:null}, {...raw[0],usage:{omitted:secret}},
    {...raw[0],usage:{sampledUS:0,omitted:0,processes:[{worker:0,counters:{secret}}]}},
    {...raw[0],event:"__proto__"}, {...raw[0],count:1.5}, {...raw[0],schema:99}
];
const illegal = lines(injected) + JSON.stringify(raw[0]).replace("{",'{"seq":42,') + "\n" +
    "x".repeat(8193)+"\n" + "not JSON\n";
const safe = engine.read(text+illegal);
assert.equal(safe.summary.invalid,injected.length+3);
assert.ok(!JSON.stringify(safe).includes(secret));
assert.throws(()=>engine.read(illegal));
assert.throws(()=>engine.read("0".repeat(engine.maxBytes+1)));
const repeated = changed(a=>a.find(r=>r.event==="historySaved").event="submitted");
assert.ok(repeated.incidents.some(i=>i.description.includes("Repeated")));
const cancelled = changed(a=>a.find(r=>r.event==="deliveryClaimed").event="cancel");
assert.ok(cancelled.incidents.some(i=>i.description.includes("after cancellation")));
assert.equal(cancelled.summary.observed,24);
assert.equal(cancelled.attempts[0].stopToProofMS,null);
const doublePost = changed(a=>{a.find(r=>r.event==="historySaved").event="pastePosted";});
assert.equal(doublePost.attempts[0].stopToProofMS,null);
const wrong = changed(a=>a.find(r=>r.event==="actualRoute").value=22);
assert.ok(wrong.incidents.some(i=>i.description.includes("Different pinned")));
const opaque = changed(a=>a.filter(r=>r.event==="pasteObserved").forEach(r=>r.event="pasteUnconfirmed"));
assert.equal(opaque.summary.observed,0);
assert.ok(!opaque.latencies.some(x=>x.metric==="stopToProofMS"));
assert.equal(engine.compare(baseline,opaque).rows.length,0);
const lost = changed(a=>{a[0].event="lostEvents"; a[0].value=12;});
assert.equal(lost.summary.dropping,12);
assert.equal(engine.compare(baseline,lost).rows.length,0);
assert.ok(labels.includes("pasteObserved") && labels.includes("phaseError"));
const html = page();
const code = html.split("<script>")[1].split("</script>")[0];
assert.doesNotThrow(()=>new Function(code));
assert.ok(html.includes("script-src 'sha256-"+crypto.createHash("sha256").update(code).digest("base64")+"'"));
assert.ok(html.includes("connect-src 'none'") && html.includes("default-src 'none'"));
assert.ok(!/\b(fetch|XMLHttpRequest|WebSocket|sendBeacon|localStorage|sessionStorage|innerHTML|eval)\b/.test(code));
console.log("PASS offline synthetic report, latency shift, matched groups, resource gaps, privacy and fault controls");

// Optional native fixture. Never echo a local row, value or path.
if (process.argv[2]) {
    const report = engine.read(fs.readFileSync(process.argv[2],"utf8"));
    assert.equal(report.summary.invalid,0);
    assert.equal(report.summary.duplicate,0);
    assert.ok(report.timeline.some(x=>x.event==="shutdown"));
    assert.ok(report.resources.some(x=>x.scope==="combined" && x.footprintMiB>0 && x.count===2));
    assert.ok(report.attempts.some(x=>x.helperMS>0 && x.source==="file"));
    assert.equal(report.summary.observed,0);
    console.log("PASS native journal schema, file-only classification and helper resource readings");
}
