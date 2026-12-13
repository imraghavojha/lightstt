"use strict";
(() => {
    const byId = id => document.getElementById(id);
    const text = (id,value) => { byId(id).textContent = value; };
    const tag = (name,value) => {
        const element = document.createElement(name);
        if (value !== undefined) element.textContent = value;
        return element;
    };
    const sections = {
        incidents:["Incidents","Investigate these markers before drawing conclusions. Select a take for the surrounding events."],
        attempts:["Takes","One row per take. Only exact text readback counts as observed. A missing value is unknown."],
        latencies:["Latency","Milliseconds, grouped by model readiness. The sample size counts only complete timings for each stage."],
        trends:["Daily resources","CPU time and I/O cover measured intervals only. First, last and peak refer to physical footprint. End dates are UTC."],
        resources:["Samples","App, helper group and simultaneous combined readings. Snapshot rows have no comparable preceding counters."],
        comparison:["Comparison","Choose an earlier export. Comparable default-model groups need 20 observations per period for the screen. A p95 increase of at least 10% and 10 ms is flagged for review."],
        timeline:["Timeline","Ordered observations in UTC. The millisecond column uses a monotonic clock from trace startup. Take 0 covers events outside a take."]
    };
    const labels = {
        utc:"Time (UTC)", us:"Elapsed µs", ms:"Elapsed ms", coverage:"Coverage",
        lagMS:"Sample lag (ms)", intervalSeconds:"Interval (s)", seq:"Event #",
        scope:"Processes", rssMiB:"RSS (MiB)", footprintMiB:"Physical (MiB)", peakMiB:"Peak (MiB)",
        peakRSSMiB:"Peak RSS (MiB)", lifetimePeakMiB:"Lifetime peak (MiB)", cpuMS:"CPU (ms)",
        firstMiB:"First (MiB)", lastMiB:"Last (MiB)", seconds:"Covered (s)", energyMJ:"Energy (mJ)",
        readMiB:"Read (MiB)",writtenMiB:"Written (MiB)", changePct:"p95 change (%)",
        group:"Matched conditions", mean:"Mean", n:"Count", p50:"p50",p95:"p95",
        oldP50:"Earlier p50",newP50:"Current p50",oldP95:"Earlier p95",newP95:"Current p95",
        oldN:"Earlier n",newN:"Current n", stopToProofMS:"Stop to verified text (ms)",
        stopToPostMS:"Stop to post (ms)", helperMS:"Helper inference (ms)", serviceMS:"Transcription service (ms)",
        outsideHelperMS:"Outside helper inference (ms)", startToLiveMS:"Start to live (ms)",
        drainMS:"Stop to drain (ms)", captureToSampleMS:"Live to sample notice (ms)",
        clipboardMS:"Clipboard to restore (ms)",os:"macOS"
    };
    const pageSize = 75;
    let current, comparison, active, selected, offset, filtered = [], token = 0, demo = false;

    function table() {
        const host = byId("rows");
        host.replaceChildren();
        if (filtered.length) {
            const keys = Object.keys(filtered[0]);
            const grid = tag("table");
            const head = tag("thead"), tr = tag("tr");
            for (const key of keys) tr.append(tag("th",labels[key] || key[0].toUpperCase()+key.slice(1)));
            head.append(tr); grid.append(head);
            const body = tag("tbody");
            for (const row of filtered.slice(offset,offset+pageSize)) {
                const line = tag("tr");
                if (row.result === "review increase") line.className = "flag";
                for (const key of keys) {
                    let value = row[key];
                    const cell = tag("td");
                    if (typeof value === "number" && !Number.isInteger(value)) value = Number(value.toFixed(3));
                    if (key === "metric") value = labels[value] || value;
                    if (key === "take" && value && active !== "timeline") {
                        const button = tag("button",String(value));
                        button.onclick = () => show("timeline",[row.session,row.take]);
                        cell.append(button);
                    } else cell.textContent = value ?? "—";
                    if (["group","before","description"].includes(key)) cell.className = "wrap";
                    line.append(cell);
                }
                body.append(line);
            }
            grid.append(body); host.append(grid);
        } else {
            const empty = active === "comparison" && comparison?.reason ? comparison.reason : "No matching rows.";
            host.append(tag("p",empty));
        }
        text("counter", filtered.length ? (offset+1)+"–"+Math.min(filtered.length,offset+pageSize)+" of "+filtered.length : "0 rows");
        byId("previous").disabled = !offset;
        byId("next").disabled = offset+pageSize >= filtered.length;
        byId("download").disabled = filtered.length === 0;
    }
    function filter() {
        offset = 0;
        const q = byId("filter").value.trim().toLowerCase();
        const all = active === "comparison" ? comparison?.rows || [] : current[active];
        filtered = all.filter(row => (!selected || row.session === selected[0] && row.take === selected[1])
            && (!q || Object.values(row).join(" ").toLowerCase().includes(q)));
        table();
    }
    function show(section, selection) {
        active = section;
        selected = selection;
        byId("filter").value = "";
        byId("reset").hidden = !selected;
        const [title,caption] = sections[active];
        text("title",title + (selected ? " · Session "+selected[0]+" · Take "+selected[1] : ""));
        const period = section === "comparison" && comparison?.periods ? comparison.periods.join(" → ")+" UTC. " : "";
        text("caption",period+caption);
        for (const button of byId("tabs").children)
            button.setAttribute("aria-pressed",button.dataset.section === section ? "true" : "false");
        filter();
    }
    function display(report, earlier, isDemo) {
        current = report;
        comparison = earlier ? engine.compare(earlier,current) : engine.compareDays(current);
        demo = isDemo;
        byId("report").hidden = false;
        byId("empty").hidden = true;
        byId("clear").hidden = false;
        byId("baseline").disabled = demo;
        byId("kind").hidden = false;
        byId("kind").className = demo ? "demo" : "";
        text("kind",demo ? "Synthetic example" : "Local export");
        const s = current.summary;
        text("status",s.sessions+" session(s) · "+s.records+" events · Revision "+s.revisions.slice(0,4).join(", "));
        const stats = byId("stats"); stats.replaceChildren();
        const tail = current.latencies.find(x => x.mode==="all" && x.metric==="stopToProofMS");
        for (const [label,value] of [["Starts",s.starts],["Observed pastes",s.observed],
            ["Cancellations",s.cancelled],["Incident markers",s.incidents],["p95 to proof",tail ? tail.p95+" ms" : "—"]]) {
            const card = tag("div"); card.append(tag("span",label),tag("strong",value));stats.append(card);
        }
        const warnings = [];
        if (isDemo) warnings.push("Generated data only. The sample adds 40 ms before paste confirmation.");
        if (s.invalid || s.duplicate || s.missing || s.dropping)
            warnings.push("Partial history. Invalid rows "+s.invalid+", out-of-order or duplicate rows "+s.duplicate+
                ", absent sequence numbers "+s.missing+", reported omissions "+s.dropping+".");
        if (comparison?.rows.some(r=>r.result==="review increase"))
            warnings.push("A matched group has higher p95 latency. See Comparison.");
        text("notice",warnings.join(" "));
        byId("notice").hidden = !warnings.length;
        show(earlier && !isDemo ? "comparison" : s.incidents ? "incidents" : "attempts");
    }
    function reset() {
        token++;
        current = comparison = selected = undefined;
        filtered = [];
        demo = false;
        byId("trace").value = byId("earlier").value = byId("filter").value = "";
        byId("report").hidden = byId("clear").hidden = byId("kind").hidden = true;
        byId("baseline").disabled = true;
        byId("empty").hidden = false;
        byId("rows").replaceChildren();
        byId("stats").replaceChildren();
        for (const key of ["status","notice","title","counter"]) text(key,"");
    }
    async function open(input, older) {
        const file = input.files[0];
        if (!file) return;
        input.value = "";
        if (!older) reset();
        const work = ++token;
        text("status","Reading locally…");
        try {
            if (file.size > engine.maxBytes) throw new Error();
            const data = await file.text();
            if (token !== work) return;
            const result = engine.read(data);
            if (older) display(current,result,false); else display(result,null,false);
        } catch {
            if (token !== work) return;
            if (older) { comparison = null; show("comparison"); }
            text("status","Could not read a supported trace. Choose the JSONL export, up to 32 MiB.");
        }
    }
    for (const [name,[label]] of Object.entries(sections)) {
        const button = tag("button",label);
        button.dataset.section = name;
        button.onclick = () => show(name);
        byId("tabs").append(button);
    }
    byId("open").onclick = () => byId("trace").click();
    byId("baseline").onclick = () => byId("earlier").click();
    byId("trace").onchange = () => open(byId("trace"),false);
    byId("earlier").onchange = () => open(byId("earlier"),true);
    byId("demo").onclick = () => { reset(); display(engine.read(synthetic(true)),engine.read(synthetic(false)),true); };
    byId("clear").onclick = reset;
    byId("next").onclick = () => { offset += pageSize; table(); };
    byId("previous").onclick = () => { offset -= pageSize; table(); };
    byId("filter").oninput = filter;
    byId("reset").onclick = () => show("timeline");
    byId("download").onclick = () => {
        const link = tag("a");
        const blob = new Blob([engine.csv(filtered)],{type:"text/csv;charset=utf-8"});
        link.href = URL.createObjectURL(blob);
        link.download = "LightTTS-" + (demo ? "synthetic-" : "") + active+".csv";
        link.click();
        setTimeout(()=>URL.revokeObjectURL(link.href),2000);
    };
    if (location.hash === "#sample") byId("demo").click();
})();
