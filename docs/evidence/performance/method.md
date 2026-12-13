# What each benchmark can establish

[Results](README.md) · [Machine-readable observations](../archive/README.md) · [Long run](endurance.md) · [Review guide](../../../VERIFICATION.md)

## Scope of the matched release jobs

The [runner](../../../scripts/lab/releases.sh) builds optimized Swift packages on GitHub-hosted arm64 Macs. Each pair uses the same dependencies, macOS image, V3 assets, generated clips, recording pace, popup setting, clipboard settings and model residency inside a single job. The [manifest](../../../scripts/lab/measurements.py) binds both source revisions, order, launch policies, helper allocator policies, input hash and model catalog hash to the run and attempt. The model download verifies each file against the [pinned manifest](../../../scripts/lab/parakeet-v3.sha256) before and after. The cost of fetching assets is outside the dictation window.

These are **instrumented release builds**. The staging script adds [observation points](../../../scripts/lab/observe.py), distinct bundle identifiers, isolated histories, shortcuts for supplying a fixture and an independent receiving application. The measured apps use the release source and tracing policy, with instrumentation on **both** arms. The packaged binaries have a separate launch, Tiny EN file transcription and shutdown smoke check with automatic paste disabled described in [packages](../packages.md). Do not infer that an instrumented run exercised microphone pickup or every stage of the physical keyboard path.

| Job | Purpose | Matched controls |
|---|---|---|
| `release-series` | Main vs Standard | Mini with confirmation. Reverse arm order and repeat with fresh processes. |
| `trace-series (diagnostic-series)` | Main vs Diagnostics | Same fixture and confirmation. Diagnostics starts with an empty private directory. |
| `trace-series (overhead-series)` | Incremental cost of the journal | One optimized link. The twin uses the Standard policy. The other bundle enables Diagnostics. Both have distinct app identities. |
| `releases` | Earlier optimization `b2012aa` vs Standard | Both close the Mini popup immediately. A single order. Compare only within this job. |
| `release-pair` | Secondary model and compatibility | Separate [workload and endpoint](../../../scripts/measure/run.sh). Keep this out of Parakeet comparisons. |

The original main is `6090f82c45e584e778ac696627fb43e2e1238eeb`. Earlier results against verification `886c66ec04aaa6634c20a275f1dae2ed187683f4` and the prior optimization are indexed [by measurement protocol](../studies/benchmarks.md). A new implementation of the user interface, a different model or changing residency would need a separate comparison. Three complete runs used this protocol. The pre-cleanup control predates the check simplification. The first run after simplification and the final build have the same production tree, dependencies and benchmark logic. They differ in the package revision stamp and the separate clipboard study and its verification. The repetition discloses how sensitive results can be to the hosted machine. Use the final run for acceptance.

## What counts as delivery

The [driver](../../../scripts/lab/releases.py) uses a standalone copy of each helper to warm, transcribe four generated clips and reject nonempty output on three seconds of digital silence. The outputs for the speech clips must be nonempty and **byte-identical between helpers**. The script checks input PCM at the model boundary, the history waveform, unique history IDs, archived audio bytes after the WAV header and exact UTF-8 text. It requires one completion path, an unchanged worker PID per session, one load for the warm process, verified exits, and the expected total number of receipts.

A separate [AppKit editor](../../../Tests/Hosted/VisibleText.swift) prepares an empty document and a distinct clipboard sentinel, requires frontmost status and verifies focus on the active Space. Its real `NSTextView.paste` lays out text, requests display and flushes the Core Animation transaction. The receiver timestamps that flush and checks that the nonempty layout fits and the **entire** UTF-8 value matches. It checks the value again after sentinel restoration. No screenshot or human readback is involved. Visible time here ends at that verified software display update. It is a useful approximation of appearance. It cannot include the final display scanout.

The shortcut is a controlled command for timed trials. A separate post-idle trial uses the distributed toggle. The end-to-end time starts on entry to app Stop. The external request-to-receipt column also includes dispatch to the app and delivery of the observer acknowledgment. The journal's stop-to-proof metric measures Accessibility readback when available. A post, a pasteboard write, a visible receipt and app-side proof are distinct observations.

## Timing and uncertainty

- Each order starts 24 new app processes per arm with a fresh helper for each initial delivery. Cold refers to this process lifetime. OS caches and prior compile or model activity can remain. Launch-to-ready ends at the app marker. Launch-to-first-delivery also includes setup and the paced short clip.
- The last process in each arm continues for 50 warm takes. It transcribes 13 brief, 26 short, 7 medium and 4 long clips. The [clips](../../../scripts/lab/fixtures.py) span about 1.4 to 18.9 seconds including takes beyond 15 seconds. Long-clip p95 has very few observations. Inspect the tables by length. The input is rendered to files on the VM without speaker playback.
- The helper, service, app, observer and display stages are timestamped on the same host. For each take, outside inference equals stop to visible minus inference. It includes service overhead, app work and the destination. The remainder after service includes work at both ends of the service call. Command-to-display stages overlap this remainder. Do not add overlapping columns or subtract percentiles.
- The [report](../../../scripts/lab/report.py) uses the ordinary median, nearest-rank p95 and 2,000 paired bootstrap samples with seed 314159. The range is the 2.5th to 97.5th percentile of the relative change with paired trials resampled together. Trials on one VM can be autocorrelated. This is a sensitivity check. A range spanning zero cannot establish a benefit or exclude regression. Use latency distributions alongside all the failed cases and timeouts.

## Cost accounting

The [counter reader](../../../scripts/lab/resources.m) records user plus system CPU, interrupt and package wakes, physical footprint, process lifetime peak footprint, RSS, disk I/O and available energy via `proc_pid_rusage`. During matched runs each app has exactly one helper. The per-process columns and the sum include tracing when enabled. The receiver, observer, host daemons and VM scheduler are separate. Receiver counters are retained. The hardware and host-side costs cannot be recovered by summing process counters.

| Interval | How to interpret the numbers |
|---|---|
| Per input minute | Counters from before the first warm pair until after the last, scaled by 60 divided by one arm’s input seconds. This includes waiting on the other arm, cleanup and background work. Clip-specific counters use only that take’s interval. Memory is the endpoint reading. |
| 600 seconds after delivery | The primary idle window begins at the first receipt of each arm’s last warm display, before checking restoration and archive completion. This captures delayed work. Each duration must be within 0.5 s of 600. |
| Shared 600 seconds | Both arms finished delivery and integrity checks. The interval overlaps the primary window. The cumulative readings show when remaining work occurred. Both processes remain loaded. Do not add these windows. |
| Unloaded | After a further verified request, explicitly request unload and verify no child remains. Wait for a separate 60-second window. The helper cannot be counted as a zero-cost resident worker in this window. |
| Peak | For warm runs each process reports its own high-water footprint. Combined peak samples both every 25 ms and can miss brief spikes. Cold peak totals sum individual maxima, an upper bound. |
| Model | A separate worker run records cost while empty, after warm-up and after the last input including silence. Differences include mappings, runtime, scratch buffers and allocator effects. They do not isolate pure weight bytes. No one of these differences is subtracted from the paired total. |

RSS sums resident mappings, potentially counting shared pages twice. Physical footprint measures a different OS charge. A small footprint change does not imply the same RSS change. Units are binary MiB even when a goal is in decimal MB. Wakes are OS counters. The [positive controls](../../../scripts/lab/calibration.py) exercise the counters from the no-work bracket through 10 µs, 100 µs, 1 ms and 100 ms. A separate sleeper provides a zero-work reference during the longer windows. A low-level clock tick gives the unit of measurement. The controls show practical precision. Zero energy even under the 100 ms control means energy is unavailable. No watt or battery claim follows from CPU time.

For replay see the [archive commands](../archive/README.md). Both `--require-manifest` and `--require-targets` validate all trial counts and identities. The second check additionally fails a main comparison if any per-order numerical threshold misses. Neither mode can replace the separate native, capture, privacy or recovery tests.

## A separate reference for idle AppKit

The [first post-cleanup idle control](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651854) ran two small [AppKit programs](../../../scripts/measure/floor.m) together on a separate hosted VM. Each took its own counters between the start and end of one nominal 600-second timer. The app with a status item showed a panel for one second and hid it 250 ms before sampling started. Neither program loads a model.

| Program | CPU ms | Interrupt wakes | Package wakes | Final physical MiB |
|---|---:|---:|---:|---:|
| Accessory app | 79.613 | 449 | 358 | 5.580 |
| Plus status item and hidden panel | 96.592 | 456 | 363 | 9.502 |
| Difference | +21.3% | +1.6% | +1.4% | +70.3% |

The [release idle control](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049936) repeated this protocol on another guest.

| Program | CPU ms | Interrupt wakes | Package wakes | Final physical MiB |
|---|---:|---:|---:|---:|
| Accessory app | 50.917 | 409 | 150 | 5.673 |
| Plus status item and hidden panel | 65.951 | 415 | 156 | 9.392 |
| Difference | +29.5% | +1.5% | +4.0% | +65.6% |

A 10 MB limit corresponds to 9.537 MiB. The second minimal program came within 0.145 MiB of that ceiling on the final guest and within 0.035 MiB on the earlier one. Neither has a model, dictation, Settings, editor, Library or detailed journal. These two measurements per program give context for the 10 MB goal. These programs have a different launch path, activity, event loop and sampling method from LightTTS. Their CPU can be **higher** than an idle dictation process on another guest. They are neither a universal lower bound nor a cost to subtract. Prefer each paired run’s own sleeper and timing controls for interpreting small changes.
