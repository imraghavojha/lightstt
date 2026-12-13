"use strict";

// This factory is embedded verbatim into the offline page. Nothing in the
// engine reads files, accesses the network or writes to a console or DOM.
function analyzer(names) {
    const events = new Set(names);
    const maxBytes = 32 * 1024 * 1024;
    const fields = ["cpuUS", "footprint", "peak", "resident", "readBytes", "writtenBytes",
                    "wakeups", "idleWakeups", "energyNJ"];
    const cumulative = ["cpuUS", "readBytes", "writtenBytes", "wakeups", "idleWakeups", "energyNJ"];
    const options = ["recordingOptions", "deliveryOptions", "playbackOptions", "modelPolicy", "modelIdleDeadline"];
    const number = n => Number.isSafeInteger(n) && n >= 0;
    const ms = n => n / 1000;
    const mib = n => n / 1048576;
    const iso = n => new Date(n).toISOString();
    const pct = (a,b) => a > 0 ? Math.round(1000 * (b - a) / a) / 10 : null;
    const rev = n => n.toString(16).padStart(12, "0");
    const unique = values => Array.from(new Set(values));
    const object = x => x && typeof x === "object" && !Array.isArray(x);
    function shape(x, required, optional = []) {
        return object(x) && required.every(k => Object.hasOwn(x, k)) &&
            Object.keys(x).every(k => required.includes(k) || optional.includes(k));
    }
    function parse(line) {
        // Only printable ASCII and unescaped closed labels. Counting keys
        // before and after parsing rejects duplicate JSON object members.
        if (line.length > 8192 || /[^\x20-\x7e]|\\/.test(line)) return null;
        let row, keys = 0;
        try {
            row = JSON.parse(line, (_, v) => {
                if (object(v)) keys += Object.keys(v).length;
                return v;
            });
        } catch { return null; }
        if ((line.match(/"[^"]*"\s*:/g) || []).length !== keys) return null;
        const required = ["schema", "session", "seq", "wallMS", "us", "take", "event", "count", "info"];
        if (!shape(row, required, ["value","usage"]) || row.schema !== 1 ||
            !events.has(row.event) || ![row.session,row.seq,row.wallMS,row.us,row.take,row.count].every(number)
            || !row.session || !row.seq || !row.count || row.wallMS > 8640000000000000 ||
            ("value" in row && (!number(row.value) || row.value > 0xffffffff))) return null;
        const info = row.info;
        if (!shape(info, ["os","version","build","revision"]) || !number(info.revision)
            || info.revision >= 2 ** 48 || !number(info.build) || !Array.isArray(info.os) ||
            info.os.length !== 3 || !Array.isArray(info.version) || info.version.length > 3 ||
            !info.os.concat(info.version).every(x => number(x) && x <= 65535)) return null;
        if ("usage" in row) {
            const sample = row.usage;
            if (!shape(sample, ["sampledUS","processes","omitted"]) || !number(sample.sampledUS) ||
                !number(sample.omitted) || !Array.isArray(sample.processes) || sample.processes.length > 9) return null;
            const ids = new Set();
            for (const p of sample.processes) {
                if (!shape(p, ["worker"], ["counters"]) || !number(p.worker) || ids.has(p.worker)) return null;
                ids.add(p.worker);
                if ("counters" in p && (!shape(p.counters, fields) || !fields.every(k => number(p.counters[k])))) return null;
            }
        }
        return row;
    }

    function distribution(values) {
        const a = values.filter(x => x !== null && Number.isFinite(x)).sort((x,y) => x-y);
        const q = fraction => a.length ? a[Math.ceil(fraction * a.length) - 1] : null;
        return { n: a.length, p50: q(.5), p95: q(.95) };
    }

    // A disappearance is not a drop in cumulative CPU or I/O. Only compute
    // deltas for identical process membership and consecutive usable samples.
    function resources(row, session, output) {
        const {processes, omitted, sampledUS} = row.usage;
        const app = processes.find(p => p.worker === 0);
        const workers = processes.filter(p => p.worker > 0);
        const groups = [["app", app ? [app] : [], !app], ["helpers", workers, omitted > 0],
                        ["combined", processes, !app || omitted > 0]];
        for (const [scope, group, missing] of groups) {
            const usable = !missing && group.every(p => p.counters);
            const membership = group.map(p => p.worker).sort((x,y)=>x-y).join("+");
            const totals = {};
            if (usable) {
                for (const k of fields) totals[k] = group.reduce((n,p) => n + p.counters[k], 0);
            }
            const last = session.previous[scope];
            const stable = usable && last && last.membership === membership && last.sampledUS < sampledUS &&
                cumulative.every(k => totals[k] >= last.totals[k]);
            const delta = key => totals[key] - last.totals[key];
            const delay = Math.max(0, sampledUS - row.us);
            const duration = stable ? (sampledUS - last.sampledUS) / 1e6 : null;
            output.push({
                utc: iso(row.wallMS), session: session.id, revision: rev(row.info.revision),
                take: row.take, event: row.event, scope, count: group.length,
                coverage: !usable ? "unavailable" : stable ? "interval" : "snapshot",
                lagMS: ms(delay), intervalSeconds: duration,
                footprintMiB: usable ? mib(totals.footprint) : null, rssMiB: usable ? mib(totals.resident) : null,
                lifetimePeakMiB: usable && group.length === 1 ? mib(totals.peak) : null,
                cpuMS: stable ? ms(delta("cpuUS")) : null,
                wakeups: stable ? delta("wakeups") : null, idleWakeups: stable ? delta("idleWakeups") : null,
                readMiB: stable ? mib(delta("readBytes")) : null, writtenMiB: stable ? mib(delta("writtenBytes")) : null,
                energyMJ: stable && totals.energyNJ > 0 ? delta("energyNJ") / 1e6 : null
            });
            session.previous[scope] = usable ? {sampledUS, totals, membership} : null;
        }
    }

    function trends(rows) {
        const byDay = new Map();
        for (const row of rows) {
            const date = row.utc.slice(0, 10);
            const key = [date,row.scope,row.revision].join("-");
            if (!byDay.has(key)) byDay.set(key, {
                date, revision: row.revision, scope: row.scope, samples: 0, gaps: 0,
                firstMiB: null, lastMiB: null, peakMiB: null, peakRSSMiB: null,
                seconds: 0, cpuMS: 0, wakeups: 0, readMiB: 0, writtenMiB: 0
            });
            const summary = byDay.get(key);
            if (row.footprintMiB !== null) {
                summary.samples++;
                summary.firstMiB ??= row.footprintMiB;
                summary.lastMiB = row.footprintMiB;
                summary.peakMiB = Math.max(summary.peakMiB || 0, row.footprintMiB);
                summary.peakRSSMiB = Math.max(summary.peakRSSMiB || 0, row.rssMiB);
            }
            if (row.coverage !== "interval") { summary.gaps++; continue; }
            summary.seconds += row.intervalSeconds;
            for (const field of ["cpuMS","wakeups","readMiB","writtenMiB"]) summary[field] += row[field];
        }
        return Array.from(byDay.values(), d => {
            const covered = d.seconds > 0;
            for (const k of ["seconds","cpuMS","wakeups","readMiB","writtenMiB"])
                d[k] = covered ? Math.round(d[k] * 1000) / 1000 : null;
            return d;
        });
    }

    const incidents = {
        previousExitUnknown: "Previous run ended without a clean marker. Crash, force quit and power loss are indistinguishable.",
        recoveredTail: "Incomplete or unreadable final record after restart.",
        lostEvents: "The bounded queue dropped events. Coverage is incomplete.",
        writeFailed: "Trace storage failed. Coverage is incomplete.",
        deliveryFailed: "The take ended without a successful delivery.",
        captureInterrupted: "Capture ended unexpectedly. Check the drain and recovery events.",
        permissionDenied: "Input permission was denied.",
        hotkeyUnavailable: "A shortcut could not be installed.",
        playerAccessDenied: "Player control was denied.",
        pauseUnconfirmed: "Pause could not be verified.",
        resumeUnconfirmed: "Playback restoration could not be verified.",
        volumeUnconfirmed: "Volume change could not be verified.",
        routeFailed: "Requested input could not be verified.",
        routeMismatch: "The opened input did not match the selection.",
        disconnected: "The input disconnected.",
        inputStalled: "Sample arrival stopped or never began.",
        inputClockGap: "Missing input frames indicated by the device clock.",
        inputClockReset: "Input sample clock reset.",
        renderOverrun: "Bounded capture queue overflow.",
        renderFailure: "Audio rendering failed.",
        renderTimeout: "Capture failed to close on time.",
        sealRejected: "Final route or format readback failed.",
        conversionFailure: "Conversion failed.",
        deviceStopFailed: "Hardware stop could not be verified.",
        engineFailure: "Engine failed.",
        helperExitUnexpected: "Unexpected helper exit. Check the preceding signal and request.",
        helperWaitFailed: "Could not establish worker exit status.",
        helperTimedOut: "Helper deadline expired.",
        helperRequestFailed: "Helper rejected or failed a request.",
        helperProtocolError: "Helper reply was invalid.",
        helperTimingMissing: "Helper timing unavailable.",
        timeout: "The recording lifecycle reached a deadline.",
        pasteUnconfirmed: "Paste was posted but exact insertion was not observed.",
        clipboardConflict: "Clipboard publication or restoration conflict.",
        clipboardRestoreFailed: "Original clipboard could not be restored.",
        returnWithheld: "Return withheld without fresh proof.",
        historyFailed: "History read or write failed.",
        historyMoveFailed: "History migration did not complete.",
        historyFallback: "History used the fallback directory.",
        historyBacklog: "History blocked a new recording.",
        popupNotVisible: "The panel was not visible on the active Space at the check.",
        downloadFailed: "Model transfer failed.",
        failure: "App reported a failure. Inspect preceding events."
    };

    function read(text) {
        if (typeof text !== "string" || text.length > maxBytes) throw new Error("Input too large");
        const timeline = [], problems = [], samples = [], sessions = new Map(), takes = new Map();
        let invalid = 0, missing = 0, duplicate = 0, dropping = 0;
        function problem(item, description) {
            problems.push({utc:item.utc, session:item.session, take:item.take, seq:item.seq,
                           event:item.event, description, before:item.before || ""});
        }
        let offset = 0;
        while (offset < text.length) {
            const end = text.indexOf("\n", offset);
            if (end < 0) { invalid++; break; }
            const row = parse(text.slice(offset, end));
            offset = end + 1;
            if (!row) { invalid++; continue; }
            if (!sessions.has(row.session)) sessions.set(row.session, {
                id: sessions.size+1, seq: 0, recent: [], settings: {}, previous: {}, inferences: 0,
                segment:0, version: rev(row.info.revision), os: row.info.os.join(".")
            });
            const s = sessions.get(row.session);
            if (row.seq <= s.seq) { duplicate++; continue; }
            if (s.version !== rev(row.info.revision) || s.os !== row.info.os.join(".")) { invalid++; continue; }
            const item = { utc:iso(row.wallMS), session:s.id, seq:row.seq, take:row.take,
                           ms:ms(row.us), event:row.event, value:row.value ?? null, count:row.count,
                           revision:s.version, os:s.os, version:row.info.version.join("."), build:row.info.build };
            if (row.seq !== s.seq+1) {
                missing += row.seq - s.seq - 1;
                problem(item, s.seq ? "Missing event sequence." : "Older events rotated away or absent.");
                s.previous = {};
            }
            s.seq = row.seq;
            if (row.event === "lostEvents" || row.event === "writeFailed") {
                dropping += row.value || 1;
                s.previous = {};
            }
            if (row.event === "previousExitUnknown" && timeline.length) {
                // The marker belongs to this launch. Link the incident to the
                // last known state in the previous process, never claim a crash.
                const prior = timeline.slice(-8).filter(r=>r.session !== s.id);
                const last = prior.at(-1);
                if (last) problem({...last, event:row.event,
                    before:prior.filter(r=>r.session===last.session).map(r=>r.event).join(" → ")},incidents[row.event]);
                else problem(item,incidents[row.event]);
            } else if (incidents[row.event]) problem({...item, before:s.recent.join(" → ")},incidents[row.event]);
            if (row.event === "traceEnabled") {
                s.segment++;
                s.settings = {};
                s.previous = {};
                s.recent = [];
                s.inferences = 0;
            }
            if (row.event === "wake") s.previous = {};
            if (["warming","unloaded","engineFailure"].includes(row.event)) s.inferences = 0;
            s.recent.push(row.event);
            if (s.recent.length > 6) s.recent.shift();
            timeline.push(item);
            if (row.usage) resources(row, s, samples);
            if (options.includes(row.event)) s.settings[row.event] = row.value;
            if (row.event === "onAC" || row.event === "onBattery") s.settings.power = row.event;
            if (!row.take) continue;
            const key = [s.id,s.segment,row.take].join(".");
            if (!takes.has(key)) takes.set(key, {items:[], settings:{...s.settings}, hadInference:s.inferences > 0});
            const t = takes.get(key);
            if (row.event === "start") t.settings = {...s.settings};
            if (row.event === "stop") t.atStop = {...s.settings};
            if (row.event === "inference") {
                t.hadInference = s.inferences > 0;
                s.inferences++;
            }
            t.items.push(item);
        }
        if (!timeline.length) throw new Error("No valid records");
        const attempts = [];
        for (const t of takes.values()) {
            const items = t.items;
            const at = event => items.find(x => x.event === event);
            const many = event => items.filter(x => x.event === event).length;
            const value = name => at(name)?.value ?? null;
            const start = at("start"), stop = at("stop"), cancelled = at("cancel");
            const post = at("pastePosted"), observed = at("pasteObserved"), confirmed = at("clipboardVerified");
            const first = items[0];
            const issue = (x, description) => problem({...x, before: items.slice(0,items.indexOf(x))
                .slice(-6).map(i => i.event).join(" → ")}, description);
            if (many("start") > 1 || many("submitted") > 1 || many("pastePosted") > 1)
                issue(items.at(-1), "Repeated start, submission or paste for one take.");
            if (cancelled && items.some(x => ["pastePosted","returnPosted","submitted"].includes(x.event)
                && x.seq > cancelled.seq)) issue(cancelled, "Delivery after cancellation. Inspect the sequence.");
            if (many("resumeObserved") > many("resumeRequested") && start)
                issue(at("resumeObserved"), "Resume observation without a matching request.");
            if (many("resumeRequested") > many("pauseObserved") && start)
                issue(at("resumeRequested"), "More resume requests than observed pauses. Inspect ownership across takes.");
            if (observed && !post && start) issue(observed, "Readback without a recorded paste.");
            if (at("routeVerified") && value("requestedRoute") > 0 &&
                value("actualRoute") > 0 && value("actualRoute") !== value("requestedRoute"))
                issue(at("routeVerified"),"Different pinned and observed aliases. Check for a retry.");
            const diff = (a,b) => a && b && b.seq >= a.seq && b.ms >= a.ms ? Math.round((b.ms-a.ms)*100)/100 : null;
            const source = at("fileInput") ? "file" : at("routeVerified") ?
                (at("pinned") ? "pinned" : "default") : "unverified";
            const frames = value("drainedFrames");
            const length = frames === null ? "unknown" : frames <= 80000 ? "0-5s" :
                frames <= 320000 ? "5-20s" : frames <= 960000 ? "20-60s" : "60s+";
            const mode = !at("inference") ? "none" : at("modelWait") ? "load at stop" :
                t.hadInference ? "warm repeat" : "first ready";
            const service = diff(at("inference"), at("reply"));
            const helper = value("helperInferenceUS") === null ? null : ms(value("helperInferenceUS"));
            const toPost = diff(stop,post);
            const proof = post && observed && confirmed && diff(confirmed,post) !== null &&
                diff(post,observed) !== null && many("pastePosted") === 1 && many("pasteObserved") === 1 &&
                !at("pasteUnconfirmed") && (!cancelled || post.seq < cancelled.seq);
            const toObserved = proof ? diff(stop,observed) : null;
            const actual = helper !== null && service !== null && helper <= service + .02 && many("helperInferenceUS") === 1 ? helper : null;
            const outside = toObserved !== null && actual !== null && actual <= toObserved ?
                Math.round((toObserved-actual)*100)/100 : null;
            const outcome = proof ? "observed" : at("pasteUnconfirmed") ? "unconfirmed" :
                post ? "posted" : at("postedCopy") && confirmed ? "copied" :
                at("historyOnly") ? "history only" : at("failure") || at("timeout") || at("phaseError") ? "failed" :
                at("noSpeech") ? "no speech" : cancelled ? "cancelled" : at("fileInput") && at("phaseDone") ?
                "file complete" : start ? "unfinished" : "partial";
            if (start && stop && !cancelled && at("phaseIdle") && outcome === "unfinished")
                issue(at("phaseIdle"),"Take ended without recorded delivery or outcome.");
            const config = t.atStop || t.settings;
            const criteria = [...options, "power"];
            const matched = start && stop && actual !== null && value("claimedDefault") === 1 &&
                criteria.every(k => config[k] !== undefined && config[k] === t.settings[k]) &&
                source !== "unverified" && length !== "unknown";
            const group = matched ? [first.os,source,length,mode,...criteria.map(k => config[k])].join(" / ") : null;
            attempts.push({utc:first.utc, session:first.session, take:first.take, revision:first.revision,
                source, length, mode, outcome, startToLiveMS:diff(start,at("captureLive")),
                captureToSampleMS:diff(at("captureLive"),at("samplesArrived")),
                drainMS:diff(stop,at("drainedFrames")), serviceMS:service, helperMS:actual,
                stopToPostMS:toPost, stopToProofMS:toObserved, outsideHelperMS:outside,
                clipboardMS:diff(confirmed,at("clipboardRestored")), group});
        }
        const metrics = ["startToLiveMS","captureToSampleMS","drainMS","serviceMS","helperMS","stopToPostMS",
                         "stopToProofMS","outsideHelperMS","clipboardMS"];
        const latencies = [];
        for (const mode of ["all","load at stop","first ready","warm repeat"]) {
            const subset = attempts.filter(t => mode === "all" || t.mode === mode);
            for (const metric of metrics) {
                const stats = distribution(subset.map(t => t[metric]));
                if (stats.n) latencies.push({mode,metric,...stats});
            }
        }
        const summary = { records:timeline.length, sessions:sessions.size, starts:timeline.filter(r=>r.event==="start").length,
            invalid, duplicate, missing, dropping, incidents:problems.length,
            observed:attempts.filter(t=>t.outcome==="observed").length,
            cancelled:attempts.filter(t=>t.outcome==="cancelled").length,
            revisions: unique(timeline.map(x=>x.revision)) };
        return { summary, latencies, trends:trends(samples), attempts, incidents:problems, resources:samples, timeline };
    }

    function compare(older, current) {
        // A field observation is not a hosted, instrumented receiver frame.
        // Compare only independently confirmed default-model takes with
        // matched conditions and disjoint timings. Reject partial exports.
        const bad = r => r.summary.invalid || r.summary.duplicate || r.summary.dropping || r.summary.missing;
        if (bad(older) || bad(current)) return { reason:"Coverage gaps prevent a clean comparison.", rows:[] };
        const select = report => report.attempts.filter(t => t.group && t.outcome === "observed")
            .sort((x,y) => x.utc.localeCompare(y.utc));
        const a = select(older), b = select(current);
        const groups = unique(a.map(t => t.group));
        const rows = [];
        const index = values => {
            const result = new Map();
            for (const t of values) {
                if (!result.has(t.group)) result.set(t.group,[]);
                result.get(t.group).push(t);
            }
            return result;
        };
        const left = index(a), right = index(b);
        for (const group of groups) {
            const baseline = left.get(group), latest = right.get(group);
            if (!latest || baseline.at(-1).utc >= latest[0].utc ||
                unique(baseline.map(t=>t.revision)).length !== 1 || unique(latest.map(t=>t.revision)).length !== 1) continue;
            for (const metric of ["helperMS","serviceMS","stopToProofMS","outsideHelperMS"]) {
                const old = distribution(baseline.map(x => x[metric]));
                const now = distribution(latest.map(x => x[metric]));
                const change = pct(old.p95,now.p95);
                const result = Math.min(old.n,now.n) < 20 ? "too few" : change === null ? "no ratio" :
                    change >= 10 && now.p95-old.p95 >= 10 ? "review increase" : "within screen";
                rows.push({group,metric,oldN:old.n,newN:now.n,oldP50:old.p50,newP50:now.p50,
                    oldP95:old.p95,newP95:now.p95,changePct:change,result});
            }
        }
        return { reason: rows.length ? "" : "No disjoint, comparable, verified default-model takes.", rows };
    }

    function csv(data) {
        if (!data.length) return "";
        const keys = Object.keys(data[0]);
        const quote = x => '"' + String(x ?? "").replace(/"/g,'""') + '"';
        return [keys, ...data.map(row => keys.map(k => row[k]))]
            .map(fields => fields.map(quote).join(",")).join("\r\n") + "\r\n";
    }

    function compareDays(report) {
        const dates = unique(report.attempts.filter(t=>t.group && t.outcome==="observed").map(t=>t.utc.slice(0,10))).sort();
        if (dates.length < 2) return {reason:"No two eligible UTC dates in this trace.", rows:[]};
        const day = date => ({ summary:report.summary, attempts:report.attempts.filter(t=>t.utc.startsWith(date)) });
        const result = compare(day(dates[0]),day(dates.at(-1)));
        result.periods = [dates[0],dates.at(-1)];
        return result;
    }

    return { read, compare, compareDays, distribution, csv, maxBytes };
}

if (typeof module !== "undefined") module.exports = analyzer;
