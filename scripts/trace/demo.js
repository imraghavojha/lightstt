"use strict";

// Construct a reproducible trace. No part of this is field or runner evidence.
function synthetic(later) {
    const session = later ? 202 : 101;
    const info = {version:[0,1], build:1, revision: later ? 0x222222222222 : 0x111111111111, os:[26,1,0]};
    const base = Date.UTC(2026,0,later ? 9 : 2,12);
    let t = 0, take = 0, ticks = 0;
    const records = [];
    function process(worker) {
        const footprint = (worker ? 52 : 13)*1048576 + (ticks%7)*4096;
        return {worker, counters:{
            cpuUS:ticks*(worker ? 22000 : 4300), footprint, peak:footprint+1048576,
            resident:footprint+5242880, readBytes:ticks*32768, writtenBytes:worker ? 0 : ticks*4096,
            wakeups:ticks*4, idleWakeups:ticks, energyNJ:0
        }};
    }
    function emit(event, delta=0, value, sample=false) {
        t += delta;
        const row = {schema:1, session, seq:records.length+1, wallMS:base+t,
                     us:t*1000, take, event, value, count:1, info};
        if (sample) {
            ticks++;
            row.usage = { sampledUS:t*1000+100, processes:[process(0),process(1)], omitted:0 };
        }
        records.push(row);
    }
    emit("launch");
    for (const [key,value] of [["recordingOptions",16],["deliveryOptions",7],["playbackOptions",1],
                               ["modelPolicy",1],["modelIdleDeadline",300]]) emit(key,1,value);
    emit("onAC");
    for (let i=0; i<26; i++) {
        take++;
        emit("togglePressed",1000);
        emit("start",1,undefined,true);
        emit("phaseStarting");
        emit("requestedRoute",1,2);
        emit("pinned");
        emit("selectedRoute",3,2);
        emit("actualRoute",20,2);
        emit("routeVerified");
        emit("captureLive",5);
        emit("pauseRequested");
        emit("pauseObserved",18);
        emit("samplesArrived",12);
        emit("receiving");
        emit("stop",2970,undefined,true);
        emit("draining");
        emit("modelClaimed",1,1);
        emit("claimedDefault",0,1);
        emit("drainedFrames",4,48000);
        emit("resumeRequested");
        emit("resumeObserved",4);
        if (i === 0) {
            emit("modelWait");
            emit("modelAvailable",850);
        }
        emit("inference",3);
        const cost = 100 + (i%5)*10;
        emit("helperInferenceUS",cost,cost*1000);
        emit("reply",3);
        emit("deliveryClaimed");
        emit("clipboardVerified",2);
        emit("pastePosted",2);
        emit("submitted");
        emit("historySaved",10);
        emit(i === 25 ? "pasteUnconfirmed" : "pasteObserved",25+(later ? 40 : 0),undefined,true);
        emit("clipboardRestored",150);
        emit("phaseIdle",1);
    }
    take++;
    emit("start",7000);
    emit("waiting",100);
    emit("inputStalled",2400);
    emit("recoveryQueued",2);
    emit("historySaved",15);
    emit("phaseError");
    emit("phaseIdle",4000);
    take++;
    emit("start",900);
    emit("cancel",50);
    emit("phaseIdle");
    take = 0;
    emit("shutdown",500,undefined,true);
    return records.map(x => JSON.stringify(x)).join("\n")+"\n";
}
if (typeof module !== "undefined") module.exports = synthetic;
