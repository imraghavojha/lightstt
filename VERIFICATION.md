# LightSTT for Mac · review handoff

**Ready for review. Release blocked.** The full [hosted run](https://github.com/imraghavojha/lightstt/actions/runs/49084275971) recorded 59 successes and 18 failures across 77 requested jobs including the plan. Every requested job started. Several stopped before completing all of their cases. The candidate missed required performance goals and has unresolved reliability risks. Use only for evaluation with noncritical material.

- **One branch** [`cloud/lightstt-unified-dec12`](https://github.com/imraghavojha/lightstt/tree/cloud/lightstt-unified-dec12) starts at [original main `6090f82c45e584e778ac696627fb43e2e1238eeb`](https://github.com/imraghavojha/lightstt/commit/6090f82c45e584e778ac696627fb43e2e1238eeb). Both downloads are built from [`db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5`](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5). The subsequent evidence commit changes only this handoff and `docs/evidence/`. [Review the diff through the build](https://github.com/imraghavojha/lightstt/compare/6090f82c45e584e778ac696627fb43e2e1238eeb...db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5).
- **Downloads** [Standard](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/artifacts/16664190008) keeps persistent tracing off. [Diagnostics](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/artifacts/16664095460) starts local tracing unless previously stopped or erased. Use Diagnostics for the planned multi-day test. Both contain the same optimized app code and helper. Sign in to GitHub. Download before **3 January 2027 at 08:01 UTC**.
- **Requirements** Apple Silicon, macOS 14.2 or later. Ad hoc signatures only, no Developer ID or notarization. Read [SHA-256 and package checks](docs/evidence/packages.md) and [installation, permissions, rollback and rebuild](docs/DIAGNOSTICS.md). Quit the app before backing up the Library. Replace only the application. Weights are separate. Nothing was merged, released or installed on a personal Mac.

## Main against each build

Parakeet V3 on GitHub-hosted Apple Silicon. Each comparison pairs the same input and residency in both orders, with 48 new processes, 100 warm deliveries and two after idle **per arm**. Both arms have measurement hooks. A separate AppKit receiver checks the entire displayed text. The audio is paced from generated files. See [how the measurements work](docs/evidence/performance/method.md). Each job measured its own copy of main. Compare tracing directly in the [same-job comparison](docs/evidence/performance/overhead.md).

Physical and resident memory are in MiB. CPU is process time in ms. Unless specified, costs include the app and worker. Lower is better. Resources are means across orders. Latency percentiles pool matched trials. Gates apply to each order separately.

| Resource | Main → Standard | Main → Diagnostics | Goal |
| --- | ---: | ---: | ---: |
| CPU in first 600 s after delivery | 32.27 → 9.14 (-71.7%) | 32.79 → 14.74 (-55.0%) | −90% |
| CPU in shared 600 s interval | 16.94 → 0.94 (-94.5%) | 14.35 → 6.53 (-54.5%) | Near zero |
| App CPU per input minute | 1,291.03 → 913.37 (-29.3%) | 1,270.43 → 974.31 (-23.3%) | Lower |
| Helper CPU per input minute | 8,807.37 → 9,208.52 (+4.6%) | 8,095.15 → 7,562.74 (-6.6%) | Same model |
| Total CPU per input minute | 10,098.40 → 10,121.89 (+0.2%) | 9,365.59 → 8,537.05 (-8.8%) | −66.7% |
| Idle app RSS | 53.00 → 43.12 (-18.6%) | 53.30 → 43.88 (-17.7%) | <10 MB |
| Idle helper RSS | 1,335.24 → 1,333.56 (-0.1%) | 1,334.48 → 1,332.58 (-0.1%) | Same model |
| Idle total RSS | 1,388.24 → 1,376.69 (-0.8%) | 1,387.78 → 1,376.45 (-0.8%) | −88.9% |
| Idle total physical | 41.76 → 26.36 (-36.9%) | 37.59 → 27.51 (-26.8%) | −50% |
| Idle helper physical | 28.34 → 14.88 (-47.5%) | 24.23 → 16.12 (-33.5%) | Same model |
| Idle app physical | 13.42 → 11.49 (-14.4%) | 13.36 → 11.38 (-14.8%) | <10 MB |
| Unloaded physical | 13.44 → 11.49 (-14.5%) | 13.33 → 11.41 (-14.4%) | <20 MB |
| Unloaded RSS | 52.98 → 43.14 (-18.6%) | 53.27 → 43.90 (-17.6%) | <20 MB |
| Interrupt wakes in first 600 s | 27.50 → 8.50 (-69.1%) | 29.50 → 10.50 (-64.4%) | Lower |
| Package wakes in first 600 s | 15.50 → 4.50 (-71.0%) | 18.00 → 6.00 (-66.7%) | Lower |
| Sampled concurrent peak physical | 161.85 → 136.35 (-15.8%) | 159.22 → 136.33 (-14.4%) | Lower |

| Latency in ms | Standard p50 | Standard p95 | Diagnostics p50 | Diagnostics p95 |
| --- | ---: | ---: | ---: | ---: |
| Cold launch to ready | 240.02 → 187.20 (-22.0%) | 346.51 → 311.79 (-10.0%) | 229.87 → 192.33 (-16.3%) | 429.86 → 407.21 (-5.3%) |
| Cold inference | 444.99 → 416.46 (-6.4%) | 994.44 → 883.20 (-11.2%) | 443.08 → 437.09 (-1.4%) | 1,071.70 → 1,038.90 (-3.1%) |
| Cold outside inference | 34.98 → 24.68 (-29.5%) | 73.04 → 65.56 (-10.2%) | 30.85 → 24.75 (-19.8%) | 71.05 → 63.22 (-11.0%) |
| Cold stop to visible | 486.40 → 440.87 (-9.4%) | 1,036.95 → 913.51 (-11.9%) | 472.43 → 459.66 (-2.7%) | 1,394.33 → 1,114.44 (-20.1%) |
| Warm inference | 382.63 → 371.81 (-2.8%) | 1,094.64 → 1,196.40 (+9.3%) | 339.86 → 318.00 (-6.4%) | 1,053.37 → 936.68 (-11.1%) |
| Warm outside inference | 32.47 → 19.87 (-38.8%) | 59.29 → 51.09 (-13.8%) | 28.39 → 18.86 (-33.6%) | 61.97 → 39.50 (-36.3%) |
| Warm stop to visible | 413.20 → 391.73 (-5.2%) | 1,153.93 → 1,254.83 (+8.7%) | 367.07 → 338.63 (-7.7%) | 1,115.34 → 975.52 (-12.5%) |

The 50% latency goal applies to stop-to-visible p50 and p95. [Standard](docs/evidence/performance/standard.md) missed 22 of 24 numerical checks and [Diagnostics](docs/evidence/performance/diagnostics.md) missed 22 of 24. See [all measurements](docs/evidence/performance/README.md) for order, timing uncertainty, practical floors, peak and model costs, per-process totals and changes against the [earlier optimization](docs/evidence/performance/previous.md). Actual energy was unavailable on these VMs. CPU time and wakeups cannot establish battery life.

**Standard saved CPU close to delivery, but missed the primary goal.** The fixed ten minutes start at the visible receipt. The later shared interval shows a 94.5% saving. It excludes at least 10.14 and 6.27 ms of work in the two Standard orders, already more than the respective budgets of 3.05 and 3.40 ms. During active dictation the app saved 378 ms per input minute while the helper used an additional 401 ms. The worker accounts for 91.0% of active CPU and 96.9% of idle RSS. Its 1,333.56 MiB alone exceeds the 154.25 MiB total RSS budget. The unloaded physical footprint met the 20 MB threshold. Unloaded RSS and the 10 MB app target failed.

**Tail latency remains a concern.** The [cold p95 reversal](docs/evidence/findings.md#why-the-pooled-cold-result-reverses-direction) is a sample-rank effect. Standard’s cold p95 rose 31.3% and 26.4% in the two orders even though the pooled figure fell. Warm p95 rose in both orders. Inference took longer in every one of the 48 slower warm pairs. Work outside inference improved at both warm percentiles. The [first panel](docs/evidence/performance/README.md#first-popup-and-delivery-after-inference) median increased 4.04 → 5.42 ms as setup moved out of launch. The warm median fell 3.99 → 1.70 ms. The p95 from launch through the first receipt rose 1.8%. This comparison does not establish a non-regressing experience.


**Tracing has a cost.** In the [same-host comparison](docs/evidence/performance/overhead.md), Standard → Diagnostics added 12.82 ms combined CPU over ten minutes from delivery and 0.13 MiB idle physical footprint. App CPU during dictation rose 7.6%, total CPU 5.9%. Warm visible p95 rose 2.1%. The pooled cold median rose 36.6%, with slower inference in all 31 slower pairs. The two earlier hosts had lower cold medians with tracing. This uncertainty and the measured overhead favor Standard for routine benchmarking.


**Earlier optimization.** In the [separate V3 comparison](docs/evidence/performance/previous.md) against `b2012aa`, Standard reduced post-delivery CPU 19.46 → 10.11 ms and idle footprint 39.05 → 26.49 MiB. Total active CPU rose 4.0% and warm visible p95 rose 1,290.51 → 1,334.67 ms. This was one order with immediate popup dismissal on both arms and a different medium clip on this host. It is excluded from the main comparison.

## What to trust

[Full audit](docs/evidence/checks.md) · [Investigation of each failure](docs/evidence/findings.md) · [Control before cleanup](docs/evidence/control-checks.md) · [Reproduction by flow](CHECKS.md)

The three [Linux simulation suites](docs/evidence/reliability.md) each completed 100,000 reproducible sequences with no unexplained failures. Tests caught 37 intentional policy defects and eight compound faults. The native macOS tests use hosted Apple Silicon VMs and cover different failure modes.

- **Build and policy tests** passed on hosted Linux and macOS arm64, including 195 distinct XCTest cases with zero skips. The first local Linux suite failed one permission mutation control. I reproduced its timing dependency and preserved the [two schedules](docs/evidence/archive/permission-order.md). A fresh unchanged run passed, with all 53 compared results matching hosted Linux.
- **Input and models** passed 144 guest route checks with positive silent samples, six removal recoveries, 24 separate signal selections and 40 model switches. A stalled Cancel that blocked 1,808 ms in an earlier broken implementation returned in 1 ms. All three [rapid-capture attempts](docs/evidence/windows.md#six-thousand-rapid-input-starts-per-attempted-run) failed at a shared wait, most recently after 1,800 confirmed drains.
- **Extended use** reached 1,200 confirmed text receipts and 300 clean cancellations over 135.51 minutes. [Five recordings differed from the virtual source](docs/evidence/performance/endurance.md), with shifts of 32–64 ms. All five had a clock alert. With a full Library, combined footprint changed 35.427 → 35.443 MiB and its estimated slope was positive. The leak tool reported 286 allocations totaling 14,240 bytes at all four checks. No zero-growth or leak-free claim.
- **Delivery** failed one of 126 Shift trials with no observed paste. Only six of 90 final [recipient switches](docs/evidence/delivery.md) completed. Three lost the paste and three suppressed it before posting. The interrupted Return timing cases remain unverified. WebKit changed the byte representation in three cases, as it did with native paste. A strict Tiny EN reference failed equally on both arms.
- **Data and UI** passed the 450-read history check, 32 clipboard rollback cases and three full-screen guest configurations. The final repeated clipboard job trapped on its historical control after seven complete intervals. The [repaired targeted run](docs/evidence/ownership.md#measuring-clipboard-memory) had completed 96. Explicit Settings requests passed on macOS 15 and 26. Automatic unhide failed on both. On 26, one empty window remained after 20 closes.
- **Hardware** remains open. The guest refused both live player authorization checks. No physical microphone, Bluetooth route, speaker playback, personal desktop, user permission change, battery reading or real-world trace was involved.

## Using Diagnostics privately

Open **Settings → Configuration → Advanced settings → Diagnostics** to stop, export or erase tracing. Local storage rotates at eight 4 MiB segments. A full disk or sudden exit can lose the end of a trace. Open the included **LightTTS Analyzer.html** locally and choose the exported file. Start with Incidents, then inspect the surrounding timeline, matching take, helper, resource and latency tables. Use an earlier comparable period for regressions. Keep all files private. Select **Explore sample** for a [synthetic example](docs/evidence/demo/README.md) that isolates an injected 40 ms delay and an unconfirmed paste. It provides no personal field data. See [journal coverage and measured overhead](docs/evidence/tracing.md).

## Maintainability review

My reading of Theo’s guidance favors removing redundant mechanisms. I removed unused adapters and one-off probes, consolidated workflows and replaced current interaction and capture source rewrites with typed test hooks. My reading of Lauren Tan’s talk favors enforceable boundaries and observable outcomes. I kept the recording and delivery owners, receiver, signal checks, privacy rules and deliberate failures. Neither person endorsed this work. The [diff review and sources](docs/evidence/maintenance.md) identify remaining source-dependent controls and the archive path.

Across the simplification pass the workflow files shrank from 1,068 to 175 lines. Including moved scripts and tests, the combined count fell from 33,126 to 31,737 lines. Production grew by 59 lines in this pass. Four practical jobs run on PRs and main pushes. The expensive Mac checks use an explicit inventory. The full comparison now fails on numerical misses. Some historical controls still rewrite temporary source. The local permission mutation and clipboard trap illustrate the remaining reliability risks in the checks themselves.

**[Engineering record](docs/evidence/README.md)** covers 657 revisions and 528 runs through the release build, including rejected paths. The [offline archive](docs/evidence/archive/README.md) preserves 113,824 structured measurement records, Git history references, control results and replay steps.
