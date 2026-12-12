# LightSTT verification

Branch [cloud/lightstt-efficiency-dec12](https://github.com/imraghavojha/lightstt/tree/cloud/lightstt-efficiency-dec12) started at [6090f82](https://github.com/imraghavojha/lightstt/commit/6090f82c45e584e778ac696627fb43e2e1238eeb). The final app sources are at [6401d23](https://github.com/imraghavojha/lightstt/commit/6401d2397c1c9e58fcaf4aa6d44d07acaa6361c7).

## Result

The [final pair](https://github.com/imraghavojha/lightstt/actions/runs/48945852894/job/150541389026) passed. Each version delivered the complete nine-word output on 12 cold and 20 warm takes plus a post-idle distributed notification check. For all 66 takes the submitted PCM matched the source and the field text matched the full standalone helper output. Each helper used three workers on the first request. Subsequent measured requests used three on main and two on the candidate. Commit [3bdc556](https://github.com/imraghavojha/lightstt/commit/3bdc55671a0bd86a9b59d570831a522721c0887a) changed only measurement isolation after 6401d23.

| App and helper | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Ten-minute idle CPU | 29.55 ms | 21.52 ms | −27.2% |
| CPU per minute of input | 46.75 s | 32.63 s | −30.2% |
| Idle footprint | 181.11 MiB | 177.35 MiB | −2.1% |
| Sampled concurrent peak | 182.41 MiB | 178.41 MiB | −2.2% |
| Cold stop to field p50 / p95 | 1,508 / 8,227 ms | 1,445 / 2,807 ms | −4.2% / −65.9% |
| Warm stop to field p50 / p95 | 1,199 / 1,946 ms | 1,313 / 1,789 ms | +9.6% / −8.1% |

**Missed targets.** A 90% idle cut required 2.96 ms over 600 seconds. Main already used about 0.00493% of one core. The candidate used 0.00359%. The app took 21.30 ms of the 21.52 ms total. Even eliminating all helper idle CPU would save only another 0.22 ms. Interrupt wakeups rose from 27 to 29 and package wakeups from 19 to 20. Earlier pairs showed −20.8% and +17.1% idle CPU changes. These results do not establish a repeatable percentage reduction at this scale.

The helper represented 97.0% of active CPU and 93.0% of idle footprint. The model load increment was 115.94 MiB. The median non-inference portion of a warm take dropped from 26.7 to 16.9 ms. The final warm median still rose by 114.5 ms as helper inference slowed. Warm p95 missed the 20% target of 1,557 ms. Eliminating the entire application overhead would still leave helper p95 at 1,764 ms. One 8.18 s main inference dominates the cold p95 improvement. Median launch to first display increased 0.9%. The earlier two warm medians improved 9.8% and 16.6%. The measurements do not rule out a warm regression. Active CPU fell in all three comparisons, by 25.9%, 51.0% and 30.2% respectively. I retained the two-worker warm policy on the tested three-core configuration. The one-worker experiment was materially slower.

## What ran

- [Linux checks](https://github.com/imraghavojha/lightstt/actions/runs/48945852894/job/150541389282) and a local Linux replay. 12,000 unique deterministic sequences, 93,400 starts, 33,105 stops, 13,094 simulated faults and 21,395 expected memory clipboard writes. Zero unexplained hangs, crashes, lost or duplicate writes, post-cancel writes or unintended resumes **in simulation**. Each run must finish within 90 seconds and prove recovery. Separate mutations broke the clipboard guard, duplicate-claim guard, release ownership, pause confirmation and resume ownership. All five were rejected for the intended reason. The suite also enumerates 147 combinations of source stage, destination and token validity.
- [Apple Silicon native checks](https://github.com/imraghavojha/lightstt/actions/runs/48945852894/job/150541389335) on macOS 26 with Xcode 26.6 and Swift 6.3.3 passed the release build, 78 XCTest cases, the portable suite, local inference and mocked cloud-provider checks. [Converter evidence](https://github.com/imraghavojha/lightstt/actions/runs/48941846824/job/150528478797) shows the real resampler produced 15,994 frames from one second of 44.1 or 48 kHz input before draining and 16,000 after. All 12 offline combinations of rate, channels and silence preserved the required frame count. The harness also uses actual failing child processes, blocked pipe writes, oversized and malformed replies, cancellation, file-backed silence, delayed history storage, deletion, restart and quit.
- [Original speech regression](https://github.com/imraghavojha/lightstt/actions/runs/48945852894/job/150541389407) **failed on both versions**. The default system voice yielded eight words instead of nine. The helpers returned byte-identical text. [Another run](https://github.com/imraghavojha/lightstt/actions/runs/48941679872/job/150527923034) got nine words with one substitution on both. The assertion remains mandatory and the workflow is red. [Fixture characterization](https://github.com/imraghavojha/lightstt/actions/runs/48940681677/job/150524625396) informed the fixed Daniel voice at 140 words per minute for both sides of the release comparison. No runtime speech padding or accuracy changes were made.
- [Interrupted comparison](https://github.com/imraghavojha/lightstt/actions/runs/48941679872/job/150527923060) at fdb0629 timed out waiting for the final frame on main's third cold launch. The logs did not identify whether the distributed start notification arrived. [A later comparison](https://github.com/imraghavojha/lightstt/actions/runs/48944905906/job/150538300777) with a dedicated pipe also stopped on main's third cold launch, with no further trace stages. Both attempts are excluded. A local reproduction confirmed a late write from a prior process on the same trace file could make new markers invisible to the observer. This mechanism is consistent with both failures but cannot be confirmed from those logs. The updated harness uses unique exclusive traces, waits for helper exit, records command receipt, checks each stage exactly once and independently checks distributed notifications after the idle interval.
- [Thread sweep](https://github.com/imraghavojha/lightstt/actions/runs/48940387752/job/150523655949) used the same model and a fixed 2.497 s synthetic recording for 16 calls. Three workers took 1,672 ms CPU and 962 ms elapsed at the median. Two took 1,278 ms CPU and 973 ms elapsed. One took 1,136 ms CPU and 1,365 ms elapsed. All outputs matched the reference exactly. The final change preserves main’s first-request selection. Only subsequent requests on three-core hosts where the prior selection was three workers now use two. No savings are inferred for higher core counts.

- [Decoder memory experiment](https://github.com/imraghavojha/lightstt/actions/runs/48943118767/job/150532571917) loaded the same weights in four processes with two workers. The footprint before creating inference state was about 83.9 MiB including runtime. Ten warm requests per policy gave median post-request footprints of 165.37 MiB retained and 119.83 MiB released (−27.5%). Recreating state raised median CPU from 1,070.89 to 1,464.10 ms (+36.7%), time from 910.81 to 1,269.15 ms (+39.3%) and pre-release footprint from 165.37 to 172.92 MiB (+4.6%). Output bytes matched. Keeping state avoids this cost on the next request.
- [AppKit controls](https://github.com/imraghavojha/lightstt/actions/runs/48943118767/job/150532571913) on a **different** hosted runner used 72.79 ms CPU with 404 interrupt and 139 package wakeups for an accessory app, and 109.19 ms with 411 and 141 wakeups for a status item and a hidden panel. These reference processes requested 600 seconds using a coalescible dispatch timer. The job finished after about 11 minutes. They include a timer wake and cannot be subtracted as a common baseline or treated as a hard minimum.

The final workflow ran Linux, native, original speech and the release pair. No XCTest skips were reported. Actions marked the four optional experiment jobs skipped on that push. They ran on the separate commits linked above. The verification report itself is a documentation-only commit.

## Scope and limits

See [the flow and measurement guide](CHECKS.md) for replay commands, state ownership and diagnostics. Release pairs used a three-core hosted Apple Silicon VM, an ad hoc build per revision, the same 2.922 s synthetic input and the same resident Whisper Tiny EN catalog model. Its SHA-256 is `921e4cf8686fdd993dcd081a5da5b6c365bfde1162e72b08d75ac75289920b1f`. The original helper file needed a byte-preserving rename for SwiftPM. The existing default model was unchanged.

The totals include the app and its one resident helper. The helper load increment includes weights and runtime memory and is already counted. Peak sums are upper bounds. The energy counter returned zero even during inference, so reported zero energy deltas mean **unavailable**. Percent changes against zero are undefined. The counter scale was 41.67 ns per tick and wakeups were integer counts. The sleeping control registered zero CPU ticks and zero wakeups. It cannot establish run-to-run scheduling noise.

Latency starts in the stop handler and ends at observed display and flush of the complete clipboard text in an external AppKit field. The non-inference component includes the observer and identical integrity checks. The 12 final cold samples use fresh processes with potentially warm filesystem caches. Each earlier run used four. Cold p95 is the observed maximum in each run. The warm samples are 20 interleaved takes per build. Small samples and shared-host variability limit claims about p95.

No physical microphone, USB or Bluetooth hotplug, live player, output volume, permission prompt, cross-Space movement, global shortcut or third-party AX paste was exercised on a personal desktop. No virtual microphone driver was installed. The offline converter, file fixture and simulated devices are separate evidence. A posted paste is recorded as submitted. It cannot prove that an arbitrary target accepted it.


## Final paired run

[Release measurements at 3bdc556 with app sources from 6401d23](https://github.com/imraghavojha/lightstt/actions/runs/48945852894/job/150541389026)

Idle interval 600.020 s. Sleeping control 0.00000 ms CPU, 0 interrupt wakeups, 0 package wakeups, 0 mJ (energy telemetry unavailable).


### Ten minutes idle

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 29.553 | 21.298 | -27.9% |
| CPU ms, helper | 0.000 | 0.224 | — |
| CPU ms, total | 29.553 | 21.521 | -27.2% |
| Interrupt wakeups, app | 27.000 | 25.000 | -7.4% |
| Interrupt wakeups, helper | 0.000 | 4.000 | — |
| Interrupt wakeups, total | 27.000 | 29.000 | +7.4% |
| Package wakeups, app | 19.000 | 18.000 | -5.3% |
| Package wakeups, helper | 0.000 | 2.000 | — |
| Package wakeups, total | 19.000 | 20.000 | +5.3% |
| Energy counter mJ, app | 0.000 | 0.000 | — |
| Energy counter mJ, helper | 0.000 | 0.000 | — |
| Energy counter mJ, total | 0.000 | 0.000 | — |

### Physical footprint in MiB

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Idle end, app | 13.330 | 12.377 | -7.2% |
| Idle end, helper | 167.783 | 164.971 | -1.7% |
| Idle end, sum | 181.113 | 177.348 | -2.1% |
| Lifetime peak, app | 14.299 | 13.205 | -7.6% |
| Lifetime peak, helper | 168.299 | 165.455 | -1.7% |
| Lifetime peak, upper bound | 182.598 | 178.660 | -2.2% |
| Concurrent peak sampled | 182.410 | 178.410 | -2.2% |
| Helper empty | 2.110 | 2.157 | +2.2% |
| Helper loaded | 118.580 | 118.096 | -0.4% |
| Helper after inference | 167.939 | 167.174 | -0.5% |
| Load increment | 116.469 | 115.938 | -0.5% |

### Active per minute of audio

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 1,282.554 | 986.804 | -23.1% |
| CPU ms, helper | 45,467.201 | 31,639.365 | -30.4% |
| CPU ms, total | 46,749.755 | 32,626.169 | -30.2% |
| Interrupt wakeups, app | 1,042.161 | 1,027.787 | -1.4% |
| Interrupt wakeups, helper | 107.810 | 104.730 | -2.9% |
| Interrupt wakeups, total | 1,149.971 | 1,132.516 | -1.5% |
| Package wakeups, app | 563.691 | 560.611 | -0.5% |
| Package wakeups, helper | 54.418 | 53.392 | -1.9% |
| Package wakeups, total | 618.109 | 614.002 | -0.7% |
| Energy counter mJ, app | 0.000 | 0.000 | — |
| Energy counter mJ, helper | 0.000 | 0.000 | — |
| Energy counter mJ, total | 0.000 | 0.000 | — |

### Cold timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Launch to ready | 333.752 | 327.621 | -1.8% | 633.674 | 456.765 | -27.9% |
| Helper inference | 1473.455 | 1420.840 | -3.6% | 8179.232 | 2781.181 | -66.0% |
| Service overhead | 6.835 | 4.236 | -38.0% | 11.189 | 8.206 | -26.7% |
| Other app and observer | 30.829 | 22.728 | -26.3% | 298.483 | 48.060 | -83.9% |
| Stop to field display | 1507.529 | 1444.615 | -4.2% | 8226.951 | 2807.010 | -65.9% |
| All outside inference | 37.583 | 25.946 | -31.0% | 309.672 | 52.644 | -83.0% |
| Launch to first field display | 8332.617 | 8405.302 | +0.9% | 15121.109 | 9928.438 | -34.3% |
| First take combined CPU ms | 2777.704 | 2722.691 | -2.0% | 9952.236 | 4384.891 | -55.9% |

### Warm timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Helper inference | 1172.895 | 1298.659 | +10.7% | 1920.082 | 1764.275 | -8.1% |
| Service overhead | 7.259 | 3.729 | -48.6% | 9.516 | 7.329 | -23.0% |
| Other app and observer | 20.037 | 13.225 | -34.0% | 30.663 | 28.666 | -6.5% |
| Stop to field display | 1198.610 | 1313.112 | +9.6% | 1946.251 | 1788.845 | -8.1% |
| All outside inference | 26.661 | 16.880 | -36.7% | 37.928 | 38.035 | +0.3% |

## Before restoring cold scheduling

[Release measurements at e98b0cb](https://github.com/imraghavojha/lightstt/actions/runs/48942634256/job/150530995113). Zero PCM or text mismatches in 48 timed takes and two subsequent distributed-notification controls. The warm baseline p95 included an 8.15 s inference. The improvement in that run is sensitive to this unusually slow baseline.

Idle interval 600.155 s. Sleeping control 0.00000 ms CPU, 0 interrupt wakeups, 0 package wakeups, 0 mJ (energy telemetry unavailable).


### Ten minutes idle

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 30.523 | 35.108 | +15.0% |
| CPU ms, helper | 0.000 | 0.622 | — |
| CPU ms, total | 30.523 | 35.730 | +17.1% |
| Interrupt wakeups, app | 27.000 | 26.000 | -3.7% |
| Interrupt wakeups, helper | 0.000 | 4.000 | — |
| Interrupt wakeups, total | 27.000 | 30.000 | +11.1% |
| Package wakeups, app | 16.000 | 18.000 | +12.5% |
| Package wakeups, helper | 0.000 | 4.000 | — |
| Package wakeups, total | 16.000 | 22.000 | +37.5% |
| Energy counter mJ, app | 0.000 | 0.000 | — |
| Energy counter mJ, helper | 0.000 | 0.000 | — |
| Energy counter mJ, total | 0.000 | 0.000 | — |

### Physical footprint in MiB

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Idle end, app | 13.346 | 12.658 | -5.2% |
| Idle end, helper | 167.752 | 164.877 | -1.7% |
| Idle end, sum | 181.098 | 177.535 | -2.0% |
| Lifetime peak, app | 14.392 | 13.471 | -6.4% |
| Lifetime peak, helper | 168.252 | 165.346 | -1.7% |
| Lifetime peak, upper bound | 182.644 | 178.816 | -2.1% |
| Concurrent peak sampled | 182.457 | 178.660 | -2.1% |
| Helper empty | 2.189 | 2.142 | -2.1% |
| Helper loaded | 118.580 | 118.142 | -0.4% |
| Helper after inference | 167.924 | 167.158 | -0.5% |
| Load increment | 116.391 | 116.001 | -0.3% |

### Active per minute of audio

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 1,686.879 | 1,453.032 | -13.9% |
| CPU ms, helper | 83,439.467 | 40,274.043 | -51.7% |
| CPU ms, total | 85,126.346 | 41,727.075 | -51.0% |
| Interrupt wakeups, app | 1,044.215 | 1,032.920 | -1.1% |
| Interrupt wakeups, helper | 163.255 | 111.917 | -31.4% |
| Interrupt wakeups, total | 1,207.470 | 1,144.837 | -5.2% |
| Package wakeups, app | 466.149 | 471.283 | +1.1% |
| Package wakeups, helper | 50.311 | 39.017 | -22.4% |
| Package wakeups, total | 516.460 | 510.300 | -1.2% |
| Energy counter mJ, app | 0.000 | 0.000 | — |
| Energy counter mJ, helper | 0.000 | 0.000 | — |
| Energy counter mJ, total | 0.000 | 0.000 | — |

### Cold timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Launch to ready | 365.497 | 331.641 | -9.3% | 649.810 | 757.096 | +16.5% |
| Helper inference | 911.344 | 1189.249 | +30.5% | 1617.268 | 1731.116 | +7.0% |
| Service overhead | 4.390 | 2.736 | -37.7% | 12.045 | 5.260 | -56.3% |
| Other app and observer | 63.519 | 19.519 | -69.3% | 3481.889 | 22.292 | -99.4% |
| Stop to field display | 978.976 | 1211.159 | +23.7% | 5111.202 | 1756.194 | -65.6% |
| All outside inference | 67.876 | 22.138 | -67.4% | 3493.934 | 25.079 | -99.3% |
| Launch to first field display | 9030.789 | 8842.440 | -2.1% | 12889.999 | 9745.806 | -24.4% |
| First take combined CPU ms | 2082.649 | 1922.687 | -7.7% | 3322.773 | 2166.828 | -34.8% |

### Warm timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Helper inference | 1945.647 | 1631.689 | -16.1% | 8154.016 | 2074.726 | -74.6% |
| Service overhead | 8.292 | 6.382 | -23.0% | 11.145 | 12.120 | +8.7% |
| Other app and observer | 32.438 | 24.063 | -25.8% | 46.365 | 37.036 | -20.1% |
| Stop to field display | 1988.784 | 1658.021 | -16.6% | 8194.861 | 2104.024 | -74.3% |
| All outside inference | 41.037 | 29.725 | -27.6% | 62.546 | 49.155 | -21.4% |

## Earlier paired run

[Release measurements at 1e4d68d](https://github.com/imraghavojha/lightstt/actions/runs/48940876141/job/150525273815). All 48 input and output checks passed. This run used distributed notifications throughout. It precedes the power cache, Core Audio enumeration changes, clipboard guard for copy-only delivery and native converter drain. Its absolute values and percentages remain separate from the final run.

Idle interval 600.019 s. Sleeping control 0.00000 ms CPU, 0 interrupt wakeups, 0 package wakeups, 0 mJ (energy telemetry unavailable).


### Ten minutes idle

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 39.196 | 30.675 | -21.7% |
| CPU ms, helper | 0.000 | 0.350 | — |
| CPU ms, total | 39.196 | 31.026 | -20.8% |
| Interrupt wakeups, app | 28.000 | 26.000 | -7.1% |
| Interrupt wakeups, helper | 0.000 | 4.000 | — |
| Interrupt wakeups, total | 28.000 | 30.000 | +7.1% |
| Package wakeups, app | 21.000 | 16.000 | -23.8% |
| Package wakeups, helper | 0.000 | 2.000 | — |
| Package wakeups, total | 21.000 | 18.000 | -14.3% |
| Energy counter mJ, app | 0.000 | 0.000 | — |
| Energy counter mJ, helper | 0.000 | 0.000 | — |
| Energy counter mJ, total | 0.000 | 0.000 | — |

### Physical footprint in MiB

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Idle end, app | 12.814 | 12.736 | -0.6% |
| Idle end, helper | 167.752 | 164.799 | -1.8% |
| Idle end, sum | 180.566 | 177.535 | -1.7% |
| Lifetime peak, app | 13.830 | 13.580 | -1.8% |
| Lifetime peak, helper | 168.252 | 165.268 | -1.8% |
| Lifetime peak, upper bound | 182.082 | 178.848 | -1.8% |
| Concurrent peak sampled | 181.926 | 178.676 | -1.8% |
| Helper empty | 2.142 | 2.220 | +3.6% |
| Helper loaded | 118.517 | 118.018 | -0.4% |
| Helper after inference | 167.815 | 167.049 | -0.5% |
| Load increment | 116.376 | 115.798 | -0.5% |

### Active per minute of audio

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 1,453.630 | 1,075.248 | -26.0% |
| CPU ms, helper | 37,962.392 | 28,115.489 | -25.9% |
| CPU ms, total | 39,416.022 | 29,190.737 | -25.9% |
| Interrupt wakeups, app | 1,173.587 | 1,028.813 | -12.3% |
| Interrupt wakeups, helper | 113.970 | 96.515 | -15.3% |
| Interrupt wakeups, total | 1,287.557 | 1,125.329 | -12.6% |
| Package wakeups, app | 711.545 | 517.487 | -27.3% |
| Package wakeups, helper | 56.472 | 54.418 | -3.6% |
| Package wakeups, total | 768.016 | 571.905 | -25.5% |
| Energy counter mJ, app | 0.000 | 0.000 | — |
| Energy counter mJ, helper | 0.000 | 0.000 | — |
| Energy counter mJ, total | 0.000 | 0.000 | — |

### Cold timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Launch to ready | 364.625 | 333.159 | -8.6% | 626.521 | 821.439 | +31.1% |
| Helper inference | 1107.882 | 1232.030 | +11.2% | 2266.472 | 1337.391 | -41.0% |
| Service overhead | 4.461 | 4.355 | -2.4% | 7.245 | 6.639 | -8.4% |
| Other app and observer | 34.317 | 24.696 | -28.0% | 99.592 | 27.510 | -72.4% |
| Stop to field display | 1132.083 | 1263.728 | +11.6% | 2373.309 | 1356.427 | -42.8% |
| All outside inference | 38.751 | 29.309 | -24.4% | 106.837 | 31.934 | -70.1% |
| First take combined CPU ms | 2198.182 | 1957.669 | -10.9% | 4303.160 | 2063.889 | -52.0% |

### Warm timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Helper inference | 1146.302 | 1043.524 | -9.0% | 1932.302 | 1619.686 | -16.2% |
| Service overhead | 7.410 | 4.272 | -42.3% | 12.583 | 10.034 | -20.3% |
| Other app and observer | 19.332 | 14.625 | -24.3% | 43.485 | 33.371 | -23.3% |
| Stop to field display | 1180.356 | 1064.571 | -9.8% | 1952.236 | 1661.540 | -14.9% |
| All outside inference | 27.849 | 20.107 | -27.8% | 54.562 | 41.854 | -23.3% |
