# Evidence for local diagnostics

[Installation and field guide](../DIAGNOSTICS.md) · [Synthetic example](demo/README.md) · [Paired costs](performance/README.md) · [Handoff](../../VERIFICATION.md)

**No field exports were collected.** These results describe synthetic tests on isolated CI machines. The local journal is private by design. Timing, versions and patterns of use can still be sensitive. Keep exports private.

## What can be reconstructed

| Stage | Evidence | Limits |
|---|---|---|
| Launch, suspension, failure and exit | Session number, monotonic offsets, wall clock, sequence, app and OS version, 12-digit Git revision, sleep, wake, Quit approval or interruption, shutdown and recovered tail | A previous session without a closing marker supports an unclean exit diagnosis. It cannot separate a crash, power loss, force quit, truncated file or a blocked final write. No exception text or memory dump is recorded. |
| Configuration and controls | Grouped option masks, model and mic aliases, power and unload policy, shortcut reconfiguration, action, permission changes and phase transitions | No physical key codes, typed keys, shortcut contents, input names or cloud account details. Permission state is observed at specific boundaries. |
| Input | Request, resolution, actual device, route readback, default changes, mismatch, recovery, frames, signal, stall, clock and render faults, drain count and seal | A positive alias is local to the observation period. No device identity follows the user across sessions. Arrival, digital silence and continuous source delivery require distinct checks. |
| Playback | Authorization, pause and resume requests, observed states, ownership acquisition, revocation and release, changes in volume and restoration outcomes | No song, player identity, artist, volume content or external media history. A send without observation stays uncertain. |
| Model and worker | Model choice at Stop, installation, download, warm, inference, payload timing and size in frames, PCM handoff, retries, error class, cancellation, termination request, signal and wait result | Worker ordinals are temporary. A kill request is independent of a successful wait. A caller can lose the observation after cancellation. |
| Destination | Focus lookup, change, permission, copy verification, post, exact confirmation or uncertainty, Return sent or withheld, delayed clipboard restoration or competing edit | No clipboard, field value, target, window title, transcript or history text. History-only recovery cannot prove insertion. |
| Windows and storage | Panel request, visibility, movement, hide, pending saves, retry, backlog, fallback, removal, migration, flush and quit decisions | A visible popup is a snapshot of the active Space. A save event is distinct from a visible paste. No private paths are stored. |
| Resources | App and available helper CPU, wakes, physical footprint, peak, RSS, read and write counters and reported energy | Sampling time is distinct from event time. An intervening worker or peak can be missed. A missing counter or changed helper membership breaks interval continuity. No joules can be inferred when energy is unavailable. |

The [short event ring](../../Sources/LightTTSRuntime/Support/Diagnostics.swift) is retained in both variants. [Extended events](../../Sources/LightTTSRuntime/Support/TraceEvent.swift) have a closed vocabulary. A take number is used only when the emitter has the matching context. The background sentinel is zero. [Settings](../../Sources/LightTTS/Platform/macOS/Diagnostics/TraceSettings.swift) are projected to option bits, bounded numbers and local aliases. See the [record](../../Sources/LightTTS/Platform/macOS/Diagnostics/TraceRecord.swift) and [helper observer](../../Sources/LightTTS/Platform/macOS/Diagnostics/TraceResources.swift) for exact fields. Emitting an enum in code does not establish that a real user ever encountered the event.

## Local behavior under stress

- [Start, stop and export](../../Sources/LightTTS/Platform/macOS/Diagnostics/LocalTracing.swift) are controlled from [Advanced settings](../../Sources/LightTTS/Views/Settings/Advanced/TraceControls.swift). Standard lacks the launch flag. A previous stop suppresses automatic recording in Diagnostics. Erasing the journal first stops collection. Exports and the dictation Library have separate lifetimes.
- The [writer](../../Sources/LightTTS/Platform/macOS/Diagnostics/TraceJournal.swift) bounds pending admission at 256, batches on a utility queue and uses one coalescing slot. The first and latest observations of a burst retain an aggregate count. Changes of category or take flush it. Oversubscription and write failure are counted. A permanently full disk or an abrupt exit can prevent even a loss marker from being saved. Process shutdown waits at most one second for the journal.
- Stage boundaries sample resources. A timer schedules a sample approximately every 300 seconds with 30 seconds of leeway while enabled. The [archive](../../Sources/LightTTS/Platform/macOS/Diagnostics/TraceArchive.swift) rotates eight 4 MiB segments. It checks file ownership and modes, rejects symlinks and hard links and rebuilds an export from typed records. New exports are separate files. Log growth is bounded, the number of days retained is workload-dependent.
- [Portable tests](../../Tests/Trace/TraceCheck.swift) check that private canaries do not survive, aliases are scoped, a late callback stays on its original take, mixed bursts preserve popup and route counts, a truncated last row recovers, and rotation retains a readable suffix. A blocked writer with 16 pending slots is hit by 10,000 concurrent events. The drop count must be exact. The [architecture rules](../../scripts/BoundaryRules.swift) and injected violations test the closed schema. The writer and analyzer are also exercised by the sealed package job.
- The [offline reader](../../scripts/trace/analyzer.js) treats gaps, revision changes, unmatched cohorts, unconfirmed deliveries and too few samples explicitly. The [synthetic test](../../scripts/trace/test.js) injects delay and malformed or private fields. The [browser test](../../scripts/trace/browser.js) exercises the self-contained page. An incident list is an aid to investigation. It contains no new evidence beyond the exported records.

## Independent trace checks

The [hosted witness](../../scripts/trace/witness.js) runs **inside** each disposable VM. Only counts are retained. Success requires session counts, revision, start and end stages, helper timing and positive two-process readings with no invalid, duplicate, missing or dropped records. It distinguishes exact proof from a post without readback. The separate destination also checks real content, restoration and submission count. The virtual run additionally checks the requested device, arrival, seal and two cancels. A blank row means no success summary was observed. The status covers the entire job, including any later numerical gate.

| Job | Revision | Input | Launches | Takes | Records | Bytes | Two-process samples | Observed | Unconfirmed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) · success | c74c77011845 | File | 48 | 150 | 9233 | 2482019 | 1250 | 150 | 0 |
| [150907699912](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699912) · success | c74c77011845 | Twin file | 48 | 150 | 9230 | 2485247 | 1250 | 150 | 0 |
| [150907700049](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907700049) · success | c74c77011845 | Virtual | 1 | 10 | 674 | 169582 | 66 | 8 | 0 |
| [150916309089](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309089) · success | 8db658c08d1c | File | 1 | 2 | 137 | 36437 | 18 | 2 | 0 |
| [150916309141](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309141) · success | 8db658c08d1c | Virtual | 1 | 10 | 673 | 168689 | 66 | 8 | 0 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) · failure | a867d0340da7 | File | 48 | 150 | 9233 | 2482961 | 1249 | 150 | 0 |
| [150934651914](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651914) · success | a867d0340da7 | Twin file | 48 | 150 | 9230 | 2486324 | 1250 | 150 | 0 |
| [150934652028](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652028) · success | a867d0340da7 | Virtual | 1 | 10 | 674 | 168951 | 66 | 8 | 0 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) · failure | db44d0ec6a4c | File | 48 | 150 | 9230 | 2484739 | 1250 | 150 | 0 |
| [150986049964](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049964) · success | db44d0ec6a4c | Twin file | 48 | 150 | 9233 | 2486272 | 1250 | 150 | 0 |
| [150986050118](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050118) · success | db44d0ec6a4c | Virtual | 1 | 10 | 671 | 168905 | 66 | 8 | 0 |

### Reading the size counters

These are bytes of the exported records in a hosted run, including launches and idle samples. They can differ from the live directory size. The table divides each run by all starts, including cancels. The last column is a sizing illustration only. It divides seven 4 MiB files by the observed average bytes per start. The eighth file can be near empty immediately after rotation and whole records leave some slack. A different number of starts, pauses, route changes or errors changes the estimate. A workload with no starts can still write records.

| Final workload | Export KiB | KiB per start | Records per start | Approximate starts at 28 MiB |
| --- | ---: | ---: | ---: | ---: |
| Main comparison | 2,426.50 | 16.18 | 61.53 | 1,772 |
| Twin comparison | 2,428.00 | 16.19 | 61.55 | 1,771 |
| Virtual input | 164.95 | 16.49 | 67.10 | 1,738 |

For a multi-day review, check that tracing is on at startup. Export after any incident and again before replacing the app. Start the comparison with matching model, input mode and delivery path. The viewer shows missing or incomparable evidence separately. Keep exports outside sync folders and erase them separately if no longer needed. An automatic rotation is not an erasure of exported files.


## Incremental cost on the same host

One optimized program, signed as two test identities. The twin uses Standard and the candidate enables local tracing. The same 48 cold and 100 warm dictations plus two after-idle trials run per arm. The table uses mean resource counters across the two orders. Latencies use all matched observations, in milliseconds. Physical disk I/O is an OS counter. Buffered journal bytes above may not appear in that counter during the measurement. Compare both. The helper runs the same model. Its variability can dominate the observed difference.


### [c74c77011845 comparison](performance/control-overhead.md)

| Metric | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| Post-delivery 600 s CPU ms | 18.388 → 18.898 (+2.8%) | 0.60527 → 0.51904 (-14.2%) | 18.993 → 19.417 (+2.2%) |
| Shared 600 s CPU ms | 7.707 → 10.746 (+39.4%) | 0.27600 → 0.09006 (-67.4%) | 7.983 → 10.836 (+35.7%) |
| Post interrupt wakes | 9.000 → 10.500 (+16.7%) | 1.000 → 1.000 (+0.0%) | 10.000 → 11.500 (+15.0%) |
| Post package wakes | 5.000 → 4.000 (-20.0%) | 0.50000 → 0.00000 (-100.0%) | 5.500 → 4.000 (-27.3%) |
| Idle footprint MiB | 11.533 → 11.447 (-0.7%) | 15.730 → 14.840 (-5.7%) | 27.263 → 26.287 (-3.6%) |
| Idle RSS MiB | 43.883 → 43.945 (+0.1%) | 1332.633 → 1332.688 (+0.0%) | 1376.516 → 1376.633 (+0.0%) |
| Active CPU ms/min | 997.513 → 1063.628 (+6.6%) | 12758.832 → 12387.630 (-2.9%) | 13756.346 → 13451.258 (-2.2%) |
| Interrupt wakes/min | 873.449 → 864.133 (-1.1%) | 13.487 → 13.626 (+1.0%) | 886.935 → 877.759 (-1.0%) |
| Package wakes/min | 402.659 → 421.986 (+4.8%) | 5.701 → 5.144 (-9.8%) | 408.360 → 427.131 (+4.6%) |
| Disk written MiB/min | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Stage | p50 | p95 | p95 resampling range |
| --- | ---: | ---: | ---: |
| Cold launch to ready | 248.686 → 261.842 (+5.3%) | 420.682 → 389.299 (-7.5%) | -42.9% to +21.8% |
| Cold outside inference | 38.397 → 36.072 (-6.1%) | 95.755 → 71.844 (-25.0%) | -76.7% to +30.8% |
| Cold visible | 755.242 → 702.452 (-7.0%) | 1371.230 → 1282.563 (-6.5%) | -28.2% to +16.2% |
| Warm inference | 641.660 → 656.839 (+2.4%) | 1434.319 → 1387.436 (-3.3%) | -15.1% to +7.2% |
| Warm outside inference | 25.590 → 27.417 (+7.1%) | 69.900 → 61.732 (-11.7%) | -28.5% to +6.3% |
| Warm visible | 682.460 → 681.253 (-0.2%) | 1480.746 → 1449.250 (-2.1%) | -14.4% to +7.7% |

### [a867d0340da7 comparison](performance/first-overhead.md)

| Metric | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| Post-delivery 600 s CPU ms | 16.543 → 20.090 (+21.4%) | 0.34487 → 0.34302 (-0.5%) | 16.888 → 20.433 (+21.0%) |
| Shared 600 s CPU ms | 8.214 → 9.059 (+10.3%) | 0.11979 → 0.12456 (+4.0%) | 8.334 → 9.184 (+10.2%) |
| Post interrupt wakes | 7.500 → 11.000 (+46.7%) | 1.000 → 1.000 (+0.0%) | 8.500 → 12.000 (+41.2%) |
| Post package wakes | 3.000 → 6.000 (+100.0%) | 0.50000 → 0.50000 (+0.0%) | 3.500 → 6.500 (+85.7%) |
| Idle footprint MiB | 11.549 → 11.541 (-0.1%) | 15.777 → 15.832 (+0.3%) | 27.326 → 27.373 (+0.2%) |
| Idle RSS MiB | 43.922 → 44.055 (+0.3%) | 1333.461 → 1332.039 (-0.1%) | 1377.383 → 1376.094 (-0.1%) |
| Active CPU ms/min | 946.335 → 1034.760 (+9.3%) | 10727.362 → 10434.851 (-2.7%) | 11673.697 → 11469.610 (-1.7%) |
| Interrupt wakes/min | 885.545 → 880.957 (-0.5%) | 14.321 → 14.043 (-1.9%) | 899.866 → 895.000 (-0.5%) |
| Package wakes/min | 398.210 → 416.842 (+4.7%) | 6.396 → 5.701 (-10.9%) | 404.606 → 422.542 (+4.4%) |
| Disk written MiB/min | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Stage | p50 | p95 | p95 resampling range |
| --- | ---: | ---: | ---: |
| Cold launch to ready | 142.397 → 145.480 (+2.2%) | 298.232 → 256.270 (-14.1%) | -65.6% to +15.6% |
| Cold outside inference | 17.923 → 17.017 (-5.1%) | 46.698 → 40.448 (-13.4%) | -80.5% to +58.5% |
| Cold visible | 341.738 → 328.250 (-3.9%) | 688.703 → 690.417 (+0.2%) | -40.2% to +37.1% |
| Warm inference | 513.764 → 516.005 (+0.4%) | 1486.916 → 1385.822 (-6.8%) | -19.8% to +4.8% |
| Warm outside inference | 22.507 → 23.042 (+2.4%) | 75.478 → 64.148 (-15.0%) | -34.1% to +10.3% |
| Warm visible | 536.455 → 539.088 (+0.5%) | 1545.076 → 1417.079 (-8.3%) | -19.8% to +5.5% |

### [db44d0ec6a4c comparison](performance/overhead.md)

| Metric | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| Post-delivery 600 s CPU ms | 13.872 → 26.100 (+88.1%) | 0.59348 → 1.18394 (+99.5%) | 14.466 → 27.284 (+88.6%) |
| Shared 600 s CPU ms | 2.858 → 7.156 (+150.4%) | 0.25802 → 0.90625 (+251.2%) | 3.116 → 8.062 (+158.7%) |
| Post interrupt wakes | 6.500 → 9.500 (+46.2%) | 1.000 → 1.000 (+0.0%) | 7.500 → 10.500 (+40.0%) |
| Post package wakes | 3.500 → 5.000 (+42.9%) | 0.50000 → 0.00000 (-100.0%) | 4.000 → 5.000 (+25.0%) |
| Idle footprint MiB | 11.603 → 11.494 (-0.9%) | 15.090 → 15.324 (+1.6%) | 26.693 → 26.818 (+0.5%) |
| Idle RSS MiB | 43.922 → 43.945 (+0.1%) | 1332.211 → 1333.203 (+0.1%) | 1376.133 → 1377.148 (+0.1%) |
| Active CPU ms/min | 1008.001 → 1084.701 (+7.6%) | 10336.719 → 10932.432 (+5.8%) | 11344.720 → 12017.133 (+5.9%) |
| Interrupt wakes/min | 883.877 → 877.203 (-0.8%) | 13.348 → 13.765 (+3.1%) | 897.224 → 890.968 (-0.7%) |
| Package wakes/min | 432.414 → 405.301 (-6.3%) | 5.979 → 5.979 (-0.0%) | 438.393 → 411.280 (-6.2%) |
| Disk written MiB/min | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Stage | p50 | p95 | p95 resampling range |
| --- | ---: | ---: | ---: |
| Cold launch to ready | 214.624 → 233.706 (+8.9%) | 460.321 → 366.716 (-20.3%) | -65.3% to +62.4% |
| Cold outside inference | 28.891 → 33.007 (+14.2%) | 61.677 → 61.195 (-0.8%) | -84.7% to +45.8% |
| Cold visible | 562.674 → 768.338 (+36.6%) | 1275.107 → 1235.414 (-3.1%) | -21.1% to +10.7% |
| Warm inference | 464.088 → 477.262 (+2.8%) | 1194.203 → 1212.763 (+1.6%) | -7.9% to +15.5% |
| Warm outside inference | 22.070 → 24.027 (+8.9%) | 56.604 → 57.404 (+1.4%) | -10.4% to +34.1% |
| Warm visible | 486.504 → 500.725 (+2.9%) | 1234.052 → 1260.482 (+2.1%) | -8.8% to +18.5% |

Use the [matched measurement method](performance/method.md) for order, floor, workload and limitations. This sample cannot establish a multi-day field cost. Standard keeps the ordinary event ring. The post-delivery interval captures delayed cleanup. A lower measured helper time in Diagnostics is not evidence that writing a journal accelerated inference.
