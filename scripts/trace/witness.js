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
const [dir, launchCount, takeCount] = process.argv.slice(2);
const launches = Number(launchCount), takes = Number(takeCount);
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
for (const name of ["start","fileInput","captureLive","stop","drainedFrames","inference","reply",
                    "helperReadUS","helperInferenceUS","deliveryClaimed","clipboardVerified","pastePosted",
                    "submitted","clipboardRestored","historySaved"]) assert.equal(count(name),takes,name);
for (const name of ["previousExitUnknown","recoveredTail","helperWaitFailed","helperTimingMissing",
                    "helperExitUnexpected","routeVerified","routeFailed","failure","timeout","historyFailed"])
    assert.equal(count(name),0,name);
assert.equal(count("pasteObserved")+count("pasteUnconfirmed"), takes);
for (const t of attempts) {
    assert.ok(t.source === "file" && t.helperMS > 0 && t.stopToPostMS > 0, "missing timing");
    assert.ok(["observed","unconfirmed"].includes(t.outcome), "missing delivery outcome");
    assert.equal(t.stopToProofMS !== null, t.outcome === "observed");
    assert.ok(t.group, "missing comparison context");
}
const readings = resources.filter(r=>r.scope === "combined" && r.count === 2 && r.footprintMiB>0);
assert.ok(readings.length >= takes);
console.log("Trace check passed", {launches,takes,events:summary.records,bytes:Buffer.byteLength(data),
    activeReadings:readings.length,observed:summary.observed,unconfirmed:count("pasteUnconfirmed")});
