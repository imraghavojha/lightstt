"use strict";
// This CI test launches a fresh headless process for synthetic data only.
// No browser profile, debugging endpoint, extensions or desktop automation.
const assert = require("node:assert/strict");
const {spawnSync} = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const {pathToFileURL} = require("node:url");
const crypto = require("node:crypto");
const {page} = require("./cli");
assert.equal(process.env.RUNNER_ENVIRONMENT,"github-hosted");
assert.equal(process.platform,"linux");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(),"trace-viewer-"));

function verify(file, html, marker) {
    const source = path.join(tmp,file+".html");
    fs.writeFileSync(source,html);
    const child = spawnSync("google-chrome",[
        "--headless","--disable-gpu","--disable-background-networking","--disable-sync",
        "--disable-extensions","--no-first-run","--mute-audio","--no-default-browser-check",
        "--host-resolver-rules=MAP * ~NOTFOUND","--user-data-dir="+path.join(tmp,file),
        "--virtual-time-budget=3000","--timeout=12000","--dump-dom",pathToFileURL(source).href+"#sample"
    ],{encoding:"utf8", timeout:30000, maxBuffer:2000000});
    assert.equal(child.status,0,"headless page load failed");
    assert.ok(child.stdout.includes(marker),"required visible result missing");
    assert.ok(!child.stdout.includes('data-untrusted="allowed"'),"CSP allowed a second script");
}

try {
    const html = page();
    verify("original",html,"<strong>234 ms</strong>");
    const script = html.split("<script>")[1].split("</script>")[0];
    // Only the scratch copy is authorized to click controls and attempt a
    // blocked, network-free data URL. A second untrusted script must fail.
    const additions = [
        'const $ = id => document.getElementById(id);',
        'const tab = key => document.querySelector("[data-section="+key+"]").click();',
        'const check = x => { if(!x) throw Error(); };',
        'check($("rows").textContent.includes("inputStalled"));',
        '$("rows").querySelector("button").click();',
        'check($("title").textContent.includes("Take 26"));',
        '$("reset").click(); $("next").click(); check($("counter").textContent.startsWith("76"));',
        '$("previous").click(); $("filter").value="inputStalled"; $("filter").oninput();',
        'check($("counter").textContent.endsWith("of 1"));',
        'tab("comparison");check($("rows").textContent.includes("review increase"));',
        'tab("resources");check($("rows").textContent.includes("combined"));',
        '$("clear").click();check($("report").hidden && !$("rows").textContent);',
        'fetch("data:text/plain,blocked").then(()=>{throw Error()},()=>{document.body.dataset.tested="yes"});'
    ].join("\n");
    const hash = js => crypto.createHash("sha256").update(js).digest("base64");
    const test = html.replace(hash(script),hash(script+additions))
        .replace("</script>",()=> additions+'</script><script>document.body.dataset.untrusted="allowed";</script>');
    verify("controls",test,'data-tested="yes"');
    console.log("PASS real offline page, sample, take drill-down, filtering, baseline, counters, clear and CSP");
} finally {
    fs.rmSync(tmp,{recursive:true,force:true});
}
