#!/usr/bin/env node
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const here = name => path.join(__dirname, name);
const source = name => fs.readFileSync(here(name), "utf8");

// Both readers are built against the reviewed Swift enums. Identifier sources,
// free-form fields and arbitrary strings never become display labels.
function events(file, type) {
    const swift = source("../../Sources/LightTTSRuntime/Support/"+file+".swift");
    const body = swift.split("public enum "+type+":")[1].split("{")[1].split("}")[0];
    const labels = body.trim().replace(/^case /,"").replace(/\bcase\s+/g,",").split(",").map(s => s.trim());
    if (!labels.every(x => /^[a-z][a-zA-Z0-9]+$/.test(x))) throw new Error("unexpected field");
    return labels;
}
const labels = events("Diagnostics","Event").concat(events("TraceEvent","Step"));
if (new Set(labels).size !== labels.length) throw new Error("overlapping trace names");
const engine = require("./analyzer")(labels);
const synthetic = require("./demo");

function page() {
    const code = [
        source("analyzer.js"), source("demo.js"), "const engine = analyzer("+JSON.stringify(labels)+");",
        source("viewer.js")
    ].join("\n");
    if (/<\/script/i.test(code)) throw new Error("script boundary");
    const digest = crypto.createHash("sha256").update(code).digest("base64");
    return source("viewer.html").replace("SCRIPT_HASH",digest).replace("ENGINE_CODE",()=>code);
}

function file(input) {
    const st = fs.statSync(input);
    if (!st.isFile() || st.size > engine.maxBytes) throw new Error("Input too large");
    return fs.readFileSync(input,"utf8");
}
function run(args) {
    process.umask(0o077);
    if (args[0] === "--build" && args.length === 2) {
        fs.writeFileSync(args[1],page(),{flag:"wx"});
        console.log("Built the self-contained offline report viewer.");
        return;
    }
    if (![2,3].includes(args.length) || args.includes("--help")) {
        console.log("node scripts/trace/cli.js --demo NEW_FOLDER\nnode scripts/trace/cli.js TRACE.jsonl NEW_FOLDER [EARLIER.jsonl]\nnode scripts/trace/cli.js --build NEW_PAGE.html");
        process.exitCode = args.includes("--help") ? 0 : 64;
        return;
    }
    const [input,directory,previous] = args, demo = input === "--demo";
    if (demo && previous) throw new Error();
    const current = engine.read(demo ? synthetic(true) : file(input));
    const baseline = demo ? engine.read(synthetic(false)) : previous ? engine.read(file(previous)) : null;
    const comparison = baseline ? engine.compare(baseline,current) : engine.compareDays(current);
    fs.mkdirSync(directory,{mode:0o700});
    const save = (name,value) => fs.writeFileSync(path.join(directory,name),value,{flag:"wx"});
    for (const key of ["latencies","trends","attempts","incidents","resources","timeline"]) {
        save(key+".csv",engine.csv(current[key]));
    }
    if (demo) {
        save("synthetic-earlier.jsonl",synthetic(false));
        save("synthetic-current.jsonl",synthetic(true));
    }
    if (comparison) save("comparison.csv",engine.csv(comparison.rows));
    const summary = {data:demo ? "synthetic" : "local", ...current.summary, comparison,
                     latencies:current.latencies, trends:current.trends};
    save("summary.json",JSON.stringify(summary,null,2)+"\n");
    console.log(demo ? "Synthetic demonstration" : "Local analysis");
    console.log(summary.records+" events, "+summary.observed+" observed pastes, "+
        summary.incidents+" incident markers, "+summary.invalid+" invalid rows");
    if (summary.invalid || summary.duplicate || summary.dropping) process.exitCode = 2;
}

module.exports = {page, labels, engine, synthetic};
if (require.main === module) {
    try { run(process.argv.slice(2)); } catch {
        console.error("Input or output rejected. Use a valid local trace and a new destination.");
        process.exitCode = 1;
    }
}
