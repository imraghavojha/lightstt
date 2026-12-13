# LightSTT engineering record

[Review handoff](../../VERIFICATION.md) · [Mac packages and SHA-256](packages.md) · [Installation and tracing](../DIAGNOSTICS.md) · [Analyze a synthetic incident](demo/README.md)

This record follows the application from [original main](https://github.com/imraghavojha/lightstt/commit/6090f82c45e584e778ac696627fb43e2e1238eeb) through the integrated review revision. **Use the handoff for acceptance.** A positive result on an intermediate branch can justify a design decision without establishing what the integrated app achieves. No experimental branch needs to be combined manually.

## Start with a question

| Question | Evidence |
|---|---|
| Did the release meet the targets? | [Paired results](performance/README.md), [measurement method](performance/method.md), [ordered historical measurements](studies/benchmarks.md) |
| How many simulated cases ran, and did they catch deliberate faults? | [Seeds, outcomes and fault controls](reliability.md) |
| Which checks failed? | [Final audit](checks.md), [first full run after cleanup](first-checks.md), [pre-cleanup audit](control-checks.md), [failure investigations](findings.md) |
| How stable are the microphone and selected model? | [Route, signal and stream checks](performance/input.md), [1,500-interaction runs](performance/endurance.md), [model switching and stalled delivery](performance/switching.md) |
| Could a change to music, volume, clipboard or history be lost? | [Media observations, clipboard races, WAV recovery and Quit](ownership.md) |
| Did the window appear on the right Space? | [Real AppKit interactions, retention and Settings](windows.md) |
| Did the destination get the text and Return? | [Independent controls and timing](delivery.md) |
| What happens to a long recording at Stop? | [Buffer ownership, peak and release costs](performance/buffers.md) |
| What happens with the secondary model? | [Separate Tiny EN workload and endpoint](performance/secondary.md) |
| How much does tracing cost? | [Local journal and measured overhead](tracing.md) |
| What did the simplification pass remove and keep? | [Maintenance review](maintenance.md), [current automated checks by flow](../../CHECKS.md) |
| Where did the ideas come from? | [Implementation research and pinned sources](../RESEARCH.md), [comparison with another FluidAudio worker](studies/path.md#lab) |
| How do I recheck a number after the CI logs expire? | [Offline reader, schemas and Git reconstruction](archive/README.md) |
| How can I investigate a new failure without sending a trace anywhere? | [Local diagnostics guide](../DIAGNOSTICS.md), [analyzer demonstration](demo/README.md), [bounded recent-event replay](../../CHECKS.md) |

## Experiment chapters

Each section records a question, the implementation or probe used, what could be observed, the decision and the limits of the evidence. Expand the revision table below a section for exact changes and links to the hosted workflow and its individual checks. An intermediate commit with no run may be part of the next measured tree. Revisions shared by multiple studies are indexed once. Search [the index](archive/index.json) for a commit subject, full SHA or job ID. The [decision notes](../EXPERIMENTS.md) include additional cost breakdowns.

1. [Baseline, development and integration](studies/path.md) covers the prior optimization, separate verification and main controls, the model-worker comparison, early failures, application integration, consolidation and release rebuilds.
2. [Models and helpers](studies/models.md) covers scheduling, execution providers, helper memory, transport, missing assets, rapid selection, delayed replies, cancellation and worker retirement.
3. [Application footprint](studies/system.md) compares Swift, Rust and Objective-C shells, component costs, launch options, allocator hints, idle floors, measurement design and compiler policies.
4. [Capture and conversion](studies/capture.md) covers packet ownership, callback cost, numerical equivalence, end-of-stream, silent pages, direct and Audio Unit paths, native listener retention and clock gaps.
5. [Device and signal behavior](studies/routes.md) separates the selected microphone from route readback and actual samples. It includes switching, disconnect, duplicate labels, input profiles, volume ownership, signal signatures and prolonged virtual speech.
6. [History and persistence](studies/storage.md) covers audio backing storage, archive integrity, authenticated index reuse, failed saves, startup retention and migration races. See also [blocked storage at Quit](studies/windows.md#delayed).
7. [Playback ownership](studies/players.md) covers permission availability, slow players, replacement tracks, stale callbacks, intent changes and lost replies.
8. [Text and shortcuts](studies/insertion.md) covers focus, last-instruction switches, protected targets, delayed confirmation, Return, mixed clipboard data, release loss and overlapped restarts.
9. [Windows and termination](studies/windows.md) covers Settings, presentation cost, animation, popup hit testing, per-Space behavior, key focus, retained windows, delayed paste readers and data-safe termination.

## How much confidence does a result deserve?

- **Simulation** uses actual state transitions with scripted devices, players, transport, clocks and observations. An independent oracle checks event order, outcomes and identity. Counts from different suites can overlap. They are not counts of physical dictations or an estimate of a field failure rate.
- **Generated files** give both builds the same PCM at the same pace, with fixed model assets and settings. Actual release app, worker and destination run on hosted Apple Silicon. In the paired runs, instrumentation adds observation points and isolates app identities and histories. These runs measure a controlled software path. They cannot detect whether a real microphone is plugged in.
- **Hosted macOS** covers AppKit, Accessibility, actual processes, synthetic keys, fullscreen test Spaces and separate destination documents. A read by the destination is distinct from app-side confirmation. Exact content, restoration, focus safety, a post and a user-visible effect can disagree. Keep all of them.
- **Virtual capture** uses Core Audio in the guest with a silent VM device or a generated input-only driver. Some tests inject failures into the driver or the client. A callback check, immutable replay, source signature and displayed text establish different facts. A break before the callback can coexist with a bit-perfect replay. See the [raw comparison](studies/capture.md#rawcheck).
- **Physical behavior** such as room sound, Bluetooth profiles, a real headset and MacBook microphone, human perception, hardware power and actual Music or Spotify transport with user consent remains outside these observations. No permission changes, speaker playback or personal workstation interactions were used.

## What the numbers mean

Use within-run comparisons. For latency, cold means a new application process. It does not force a hardware reset or discard OS model caches. Warm uses the existing process. The paired visible endpoint is the receiving application's checked display update. The offline analyzer reports local proof time. These timestamps are related but not interchangeable. Calculate overhead per observation, then take percentiles. Subtracting the p95 of inference from the p95 of total time would compare different takes.

All paired totals include app and helper. Compare physical footprint separately from resident pages, the worker's own pre-load baseline and incremental model cost. Shared mappings can be counted twice in summed RSS. High-water marks need not be simultaneous. Sampled simultaneous peaks can miss intervening spikes. An energy field that stays zero during a calibrated busy operation is unavailable. Wakes and CPU time do not translate directly to joules.

A smaller cost on silence, a short-lived allocation reduction, a prewarmed worker or a faster one-off kernel is insufficient evidence of a product-level benefit. App launch, warm and cold timing, delayed work, process lifetime, failed operations and content checks stay visible. Regression controls include real old code, isolated mutants and checked observer failures. Expected rejection is recorded separately from an unexpected failure to build or reach the check.
