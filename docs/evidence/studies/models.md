# Model independence, helper and scheduling

[Study guide](../README.md) · [Source, job and measurement formats](../archive/README.md) · [Final verification](../../../VERIFICATION.md)

Read the decision first. Each expandable record links the exact revision to its workflow and individual jobs. Numbers in parentheses after results count retained measurement rows, including partial results. A successful negative control may demonstrate a defect. A failure in a reference, fixture or adverse control still appears as a failure.

## compact

`cloud/lightstt-compact-dec12` · last hosted branch tip [a511b118](https://github.com/imraghavojha/lightstt/commit/a511b118c5c1c081280bfd2fb7bf36347e794a8c)

**Separate allocation lifetime from model residency.** [150711410691](https://github.com/imraghavojha/lightstt/actions/runs/48999146178/job/150711410691) tested repeated inference and teardown over 576 shared-descriptor requests. Reordering six starts per model and adding extended speech in [150729178561](https://github.com/imraghavojha/lightstt/actions/runs/49004627330/job/150729178561) showed that turning off the helper's large allocation cache cut settled V3 footprint 58.9 → 21.1 MiB and Tiny 360.6 → 328.7 MiB. Across 120 calls per condition, CPU went 64.4 → 63.7 s for V3 and 262.8 → 259.5 s for Tiny. V3 still occupied about 1,396 MiB RSS. The broader allocator option worsened extended Tiny p95 20.4 → 25.8 s. Retain only the narrower helper hint, respecting prior settings.

Four resident workers put the VM under enough pressure for some requests to reread roughly a gigabyte. [150803484752](https://github.com/imraghavojha/lightstt/actions/runs/49027524208/job/150803484752) timed out. A single resident worker at a time in [150820234808](https://github.com/imraghavojha/lightstt/actions/runs/49032706689/job/150820234808) matched 768 results. For 176 warm V3 requests per condition, default / CPU / all / CPU plus GPU used 91.89 / 92.18 / 85.19 / 101.69 s of CPU with p95 795 / 891 / 663 / 1,007 ms. Allowing all units cost more CPU in three of eight epochs and increased median settled footprint 25.32 → 27.72 MiB. No Neural Engine, no reliable GPU energy. Keep the original compute policy.

<details>
<summary>4 revision(s) · 1 cancelled, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [1ce775ba](https://github.com/imraghavojha/lightstt/commit/1ce775ba802e154846500fb646f8d0580ab791ec) Measure helper memory, time, content and teardown through 576 real shared-FD requests `compact` | **[lab 48999146178 · success](https://github.com/imraghavojha/lightstt/actions/runs/48999146178)**<br>[heap-stability · success](https://github.com/imraghavojha/lightstt/actions/runs/48999146178/job/150711410691) (318) |
| [5eef848c](https://github.com/imraghavojha/lightstt/commit/5eef848c4b05242b71101c2deea72ad9c1d2f1c1) Rotate both cache policies and the control across six cold starts per engine and extended speech `compact` | **[lab 49004627330 · success](https://github.com/imraghavojha/lightstt/actions/runs/49004627330)**<br>[heap-stability · success](https://github.com/imraghavojha/lightstt/actions/runs/49004627330/job/150729178561) (284) |
| [7d89dbcf](https://github.com/imraghavojha/lightstt/commit/7d89dbcfae702729c57b4a0593a76b4d6dc709fe) Test the CPU and GPU policies available in the VM with the same model, weights, input and resident helper `compute-units` | **[lab 49027524208 · cancelled](https://github.com/imraghavojha/lightstt/actions/runs/49027524208)**<br>[hardware-comparison · cancelled](https://github.com/imraghavojha/lightstt/actions/runs/49027524208/job/150803484752) (112) |
| [a511b118](https://github.com/imraghavojha/lightstt/commit/a511b118c5c1c081280bfd2fb7bf36347e794a8c) Measure all four compute policies with one resident worker at a time after the 110-pair memory pressure timeout `compute-units` | **[lab 49032706689 · success](https://github.com/imraghavojha/lightstt/actions/runs/49032706689)**<br>[hardware-comparison · success](https://github.com/imraghavojha/lightstt/actions/runs/49032706689/job/150820234808) (219) |

</details>

## encoder

`cloud/lightstt-encoder-dec12` · last hosted branch tip [e79f7811](https://github.com/imraghavojha/lightstt/commit/e79f78114f5ac6029dbbbee923efcf2516969bc3)

**Rejected model-specific changes.** Could skipping work on padding preserve every valid V3 feature? In [150561502049](https://github.com/imraghavojha/lightstt/actions/runs/48952098481/job/150561502049) a short graph with identical source weights changed 28 of 63 cases across 1,133,057 compared values. Recompilation without the shape change was exact. Aligned lengths still drifted. Two trial graphs were rejected by the Core ML compiler for missing operands. Restoring the original reduction length in [150564516630](https://github.com/imraghavojha/lightstt/actions/runs/48953038717/job/150564516630) gave exact agreement on 1,853,440 values and cut the isolated stage median 312 → 136 ms. That was insufficient evidence for a full application switch.

A shared-weight conditional graph [150565636110](https://github.com/imraghavojha/lightstt/actions/runs/48953384096/job/150565636110) matched 5,282,816 values across 94 cases but took 173 → 1,192 ms with RSS 1,221 → 550 MiB. Moving the palette expansion into the branches gave 150 → 1,018 ms in [150566947615](https://github.com/imraghavojha/lightstt/actions/runs/48953795368/job/150566947615). A single graph with dynamic projection lengths gave 253 → 286 ms in [150568915265](https://github.com/imraghavojha/lightstt/actions/runs/48954415005/job/150568915265). The shipped package keeps its original model files, weights, shapes and execution units. Historical checks include cutoff lengths, recompile, alignment and precision controls.

<details>
<summary>6 revision(s) · 5 failure, 7 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [6325732f](https://github.com/imraghavojha/lightstt/commit/6325732fba987201eeefea51eed9bf96ebcc405b) Test skipping masked encoder frames against every valid feature with immutable v3 weights `feature-parity` | **[lab 48952098481 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48952098481)**<br>[features · failure · assertion trial.py:89](https://github.com/imraghavojha/lightstt/actions/runs/48952098481/job/150561502049) (8) |
| [30b26d81](https://github.com/imraghavojha/lightstt/commit/30b26d81026fe99a18178a253ddb5cd9c9250c81) Isolate precision drift with recompile, alignment, padded softmax and MLP-only controls `feature-parity` | **[lab 48952470810 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48952470810)**<br>[features (control) · success](https://github.com/imraghavojha/lightstt/actions/runs/48952470810/job/150562709822) (9)<br>[features (48) · failure · assertion trial.py:93](https://github.com/imraghavojha/lightstt/actions/runs/48952470810/job/150562710032) (9)<br>[features (60) · failure · assertion trial.py:93](https://github.com/imraghavojha/lightstt/actions/runs/48952470810/job/150562710096) (9)<br>[features (softmax) · failure · Core ML operand](https://github.com/imraghavojha/lightstt/actions/runs/48952470810/job/150562710098)<br>[features (projections) · failure · Core ML operand](https://github.com/imraghavojha/lightstt/actions/runs/48952470810/job/150562710105) |
| [97e8d406](https://github.com/imraghavojha/lightstt/commit/97e8d40652d25c019ebc3cec762b4708d4c38322) Preserve reduction lengths and specify required Core ML padding operands `feature-parity` | **[lab 48953038717 · success](https://github.com/imraghavojha/lightstt/actions/runs/48953038717)**<br>[features (softmax) · success](https://github.com/imraghavojha/lightstt/actions/runs/48953038717/job/150564516630) (9)<br>[features (projections) · success](https://github.com/imraghavojha/lightstt/actions/runs/48953038717/job/150564516808) (9)<br>[features (sum) · success](https://github.com/imraghavojha/lightstt/actions/runs/48953038717/job/150564516810) (9) |
| [9f826070](https://github.com/imraghavojha/lightstt/commit/9f8260708e1fd1a908c30f0d835a648a26867ad6) Test single-graph, shared-weight short and full V3 paths including boundary lengths `feature-parity` | **[lab 48953384096 · success](https://github.com/imraghavojha/lightstt/actions/runs/48953384096)**<br>[features (dispatch) · success](https://github.com/imraghavojha/lightstt/actions/runs/48953384096/job/150565636110) (11) |
| [125af25b](https://github.com/imraghavojha/lightstt/commit/125af25b2ba6c0ad647769ee1dba29fe143c40d5) Investigate Core ML per-call expansion of shared palettes in conditional encoders `feature-parity` | **[lab 48953795368 · success](https://github.com/imraghavojha/lightstt/actions/runs/48953795368)**<br>[features (branchweights) · success](https://github.com/imraghavojha/lightstt/actions/runs/48953795368/job/150566947615) (11) |
| [e79f7811](https://github.com/imraghavojha/lightstt/commit/e79f78114f5ac6029dbbbee923efcf2516969bc3) Measure bounded dynamic projection lengths with no branch or extra copy of weights `feature-parity` | **[lab 48954415005 · success](https://github.com/imraghavojha/lightstt/actions/runs/48954415005)**<br>[features (adaptive) · success](https://github.com/imraghavojha/lightstt/actions/runs/48954415005/job/150568915265) (11) |

</details>

## parallelism

`cloud/lightstt-parallelism-dec12` · last hosted branch tip [d1fc9824](https://github.com/imraghavojha/lightstt/commit/d1fc98241c44d3d8a1afd8ad837a209040c0b42b)

**Rejected numerical and process priority overrides.** Four epochs with four cold and 80 warm calls per arm and model gave 672 correct responses in [150709895576](https://github.com/imraghavojha/lightstt/actions/runs/48998679455/job/150709895576). Default, duplicate control, one and two numerical threads used 44.68 / 45.70 / 45.90 / 46.30 s warm V3 CPU and 121.81 / 131.58 / 125.97 / 122.03 s Tiny CPU. The host advertised CPU and GPU only. The first priority measurement was cancelled. [d1fc9824](https://github.com/imraghavojha/lightstt/commit/d1fc98241c44d3d8a1afd8ad837a209040c0b42b) used a private pipe so the worker's output redirection could no longer mask priority observations. [150818877902](https://github.com/imraghavojha/lightstt/actions/runs/49032289430/job/150818877902) read priorities 21 / 21 / 17 / 25, verified 672 more responses and measured V3 p95 593 / 572 / 542 / 572 ms versus Tiny 3,524 / 3,689 / 3,562 / 3,717 ms. V3 CPU still ranged from 34.99 to 35.69 s. There is no consistent cross-model win.

<details>
<summary>4 revision(s) · 1 cancelled, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [63f74c96](https://github.com/imraghavojha/lightstt/commit/63f74c968a5c0eed2e3d9558420afb2d0fd2b34b) Screen two numerical-library thread budgets against duplicate controls on V3 and Tiny `parallelism` | **[lab 48998679455 · success](https://github.com/imraghavojha/lightstt/actions/runs/48998679455)**<br>[numerical-threads · success](https://github.com/imraghavojha/lightstt/actions/runs/48998679455/job/150709895576) (220) |
| [2fc797c2](https://github.com/imraghavojha/lightstt/commit/2fc797c284a7e31d6802b57eebb524afd044bd69) Match the 3fee7e1 app and helper before varying execution priority | No separate hosted run |
| [306c0c10](https://github.com/imraghavojha/lightstt/commit/306c0c10c266ecfe477048b159aeb9dac338186b) Measure the actual execution priorities, CPU, wakeups and handling of 672 V3 and Tiny requests `scheduler` | **[lab 49032243337 · cancelled](https://github.com/imraghavojha/lightstt/actions/runs/49032243337)**<br>[engine-priority · cancelled](https://github.com/imraghavojha/lightstt/actions/runs/49032243337/job/150818726938) |
| [d1fc9824](https://github.com/imraghavojha/lightstt/commit/d1fc98241c44d3d8a1afd8ad837a209040c0b42b) Observe scheduler samples on a private pipe independent of the worker output redirect `scheduler` | **[lab 49032289430 · success](https://github.com/imraghavojha/lightstt/actions/runs/49032289430)**<br>[engine-priority · success](https://github.com/imraghavojha/lightstt/actions/runs/49032289430/job/150818877902) (252) |

</details>

## activity

`cloud/lightstt-activity-dec12` · last hosted branch tip [e3509be4](https://github.com/imraghavojha/lightstt/commit/e3509be47ea15807cbe647682a22ddef1aba0c2b)

**Rejected scheduling hints for application and engine.** [150652381934](https://github.com/imraghavojha/lightstt/actions/runs/48980624746/job/150652381934) tested five policies in one executable with 100 cold and 140 warm visible deliveries. In control, task, app, helper and combined order, cold p95 was 1,443 / 1,237 / 1,226 / 1,351 / 1,239 ms and warm p95 1,201 / 1,223 / 1,222 / 1,251 / 1,108 ms. The warm difference was within variation measured with two copies of the same app in [150646411026](https://github.com/imraghavojha/lightstt/actions/runs/48978799536/job/150646411026). Avoid extra scheduling assertions and their energy costs.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [e3509be4](https://github.com/imraghavojha/lightstt/commit/e3509be47ea15807cbe647682a22ddef1aba0c2b) Screen five bounded scheduling policies on one executable with 100 cold and 140 warm dictations `schedule` | **[lab 48980624746 · success](https://github.com/imraghavojha/lightstt/actions/runs/48980624746)**<br>[releases · success](https://github.com/imraghavojha/lightstt/actions/runs/48980624746/job/150652381934) (384) |

</details>

## heap

`cloud/lightstt-heap-dec12` · last hosted branch tip [9f2be819](https://github.com/imraghavojha/lightstt/commit/9f2be819a36f8c86ee8001dbefc3a53f6431ad8c)

**Retain only the child allocator hint.** Profiled separate app and child options at [150698753515](https://github.com/imraghavojha/lightstt/actions/runs/48995239347/job/150698753515), then isolated the large-block cache at [150719790187](https://github.com/imraghavojha/lightstt/actions/runs/49001717072/job/150719790187). The latter used 192 V3 deliveries across four arms with 20 cold and 28 warm requests each. The two unchanged controls had combined footprint 46.72 and 47.49 MiB. Disabling large-block caching in the helper gave 27.07 MiB. The large resident model mappings remained. The change is limited to child launch and does not override an explicit allocator configuration. Recheck on each OS generation because allocator hints are implementation details. See the separate parent studies before considering a broader change.

<details>
<summary>2 revision(s) · 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [c5ee34ed](https://github.com/imraghavojha/lightstt/commit/c5ee34ed75900e128effc9d44138ec5036344237) Profile per-process allocation policies in 192 V3 launches and deliveries `heap` | **[lab 48995239347 · success](https://github.com/imraghavojha/lightstt/actions/runs/48995239347)**<br>[heap · success](https://github.com/imraghavojha/lightstt/actions/runs/48995239347/job/150698753515) (310) |
| [9f2be819](https://github.com/imraghavojha/lightstt/commit/9f2be819a36f8c86ee8001dbefc3a53f6431ad8c) Isolate large-allocation caching from the broader worker memory policy with two unchanged controls `heap` | **[lab 49001717072 · success](https://github.com/imraghavojha/lightstt/actions/runs/49001717072)**<br>[heap · success](https://github.com/imraghavojha/lightstt/actions/runs/49001717072/job/150719790187) (310) |

</details>

## memory

`cloud/lightstt-memory-dec12` · last hosted branch tip [2421a4de](https://github.com/imraghavojha/lightstt/commit/2421a4de20b658b862b801b420b60acbebe9b9da)

**Measure overhead separately from model pages.** [150644322729](https://github.com/imraghavojha/lightstt/actions/runs/48978146485/job/150644322729) sampled 19 stages with two build policies. The app used roughly 1.87 MiB initially, 4.91 after AppKit, 5.13 after the controller, 8.1 after menu creation, 9.4 on launch and 31.7 after visiting Settings. Compiling for size did not buy a meaningful decrease. [150650237466](https://github.com/imraghavojha/lightstt/actions/runs/48979953966/job/150650237466) and [150654466743](https://github.com/imraghavojha/lightstt/actions/runs/48981269598/job/150654466743) isolated a functional Sound page after two visits. The empty window reached 13.57 MiB, SwiftUI 22.77, native controls 20.99 and a custom drawn page 17.96. Neither substitute demonstrated equivalent keyboard, assistive and visual behavior on every page. Retain SwiftUI there.

On the silent VM input, changing only meter motion in [150652976686](https://github.com/imraghavojha/lightstt/actions/runs/48980810084/job/150652976686) pushed overall CPU from roughly 616 to 1,000 ms per minute and main-thread work from about 140 to 430 ms. Sending only every fourth update had inconsistent effects. Use the separate measured meter improvements without suppressing samples. Finally [150655789645](https://github.com/imraghavojha/lightstt/actions/runs/48981684513/job/150655789645) measured 480 real inference calls. The V3 worker alone averaged about 1,349 MiB RSS after use, around 1,174 MiB of it externally backed, versus 52 MiB physical footprint. Tiny was about 183 MiB RSS and 174 MiB footprint. Count the task totals. Adding region aliases can double-count pages.

<details>
<summary>5 revision(s) · 5 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [ebf50691](https://github.com/imraghavojha/lightstt/commit/ebf50691b1fc9c78543c4973f1fe5c724e6fd034) Attribute dirty pages and allocations across 19 stages and two release optimization levels `regions` | **[lab 48978146485 · success](https://github.com/imraghavojha/lightstt/actions/runs/48978146485)**<br>[vm-regions · success](https://github.com/imraghavojha/lightstt/actions/runs/48978146485/job/150644322729) (242) |
| [53b22d46](https://github.com/imraghavojha/lightstt/commit/53b22d469a8a0bc99581775c002240bd5030953d) Compare a native Sound window slice and matched empty window with SwiftUI across two opens `sound-memory` | **[lab 48979953966 · success](https://github.com/imraghavojha/lightstt/actions/runs/48979953966)**<br>[sound-memory · success](https://github.com/imraghavojha/lightstt/actions/runs/48979953966/job/150650237466) (241) |
| [d390628c](https://github.com/imraghavojha/lightstt/commit/d390628ce18cd13af5b85b1c47a71a98477f1227) Separate callback and main CPU during live virtual input with a changing synthetic display and flat control `active-profile` | **[lab 48980810084 · success](https://github.com/imraghavojha/lightstt/actions/runs/48980810084)**<br>[active-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/48980810084/job/150652976686) (13) |
| [86495f60](https://github.com/imraghavojha/lightstt/commit/86495f600fa50af1ae027890b9618bf22a7e9288) Test low-allocation drawing with native focusable controls and the same Sound settings `sound-memory` | **[lab 48981269598 · success](https://github.com/imraghavojha/lightstt/actions/runs/48981269598)**<br>[sound-memory · success](https://github.com/imraghavojha/lightstt/actions/runs/48981269598/job/150654466743) (321) |
| [2421a4de](https://github.com/imraghavojha/lightstt/commit/2421a4de20b658b862b801b420b60acbebe9b9da) Attribute memory in two real engines over 480 complete calls, tracking dirty pages and file aliases `engine-memory` | **[lab 48981684513 · success](https://github.com/imraghavojha/lightstt/actions/runs/48981684513)**<br>[engine-memory · success](https://github.com/imraghavojha/lightstt/actions/runs/48981684513/job/150655789645) (124) |

</details>

## workers

`cloud/lightstt-workers-dec12` · last hosted branch tip [b0ea7c78](https://github.com/imraghavojha/lightstt/commit/b0ea7c788ef8948f2b3b74d9c006a7325349f0af)

**Own the real process and avoid a competing load.** [150657697706](https://github.com/imraghavojha/lightstt/actions/runs/48982284773/job/150657697706) exercised cancellation through the download and inference launchers. Converge on one child owner, reap each PID and escalate only a stalled retirement. For a Library retry during a speculative warm-up, two new deterministic tests at [e67c50a5](https://github.com/imraghavojha/lightstt/commit/e67c50a50fbd15b5242e169cb3086f0dee9a119d) initially gave four failures. Protect the matching loan through power and popup changes, and preserve live priority. The first hosted comparison failed preparing the reference. [150817075983](https://github.com/imraghavojha/lightstt/actions/runs/49031733695/job/150817075983) reran against a local copy of the exact earlier service in ABBA order. Four runs of 20 V3/Tiny retries checked IDs, bytes, recordings and teardown. Counted workers fell 62 → 22, CPU including retired workers 79.66 → 50.05 s, interrupt wakes 1,974 → 1,729 and package wakes 875 → 729. Completion p50/p95 fell 1,235/4,681 → 960/2,785 ms. Maximum footprint fell 285.01 → 171.54 MiB and RSS 1,355.81 → 1,314.08. Mean per-operation RSS peaks increased 859 → 936 MiB because more operations saw the resident model. Keep the shared warm-up and account for this tradeoff.

<details>
<summary>6 revision(s) · 1 failure, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [d399199e](https://github.com/imraghavojha/lightstt/commit/d399199edd777c7303c92eab3670ff1ab441026b) Reap cancelled downloads and inference helpers under one owner and force only unresponsive children `workers` | **[lab 48982284773 · success](https://github.com/imraghavojha/lightstt/actions/runs/48982284773)**<br>[downloaded-helper · success](https://github.com/imraghavojha/lightstt/actions/runs/48982284773/job/150657697706) |
| [c97ba85a](https://github.com/imraghavojha/lightstt/commit/c97ba85a67b6d9c57c711bc1b549239c860a25cc) Align the isolated worker study to 8e2d85b | No separate hosted run |
| [e67c50a5](https://github.com/imraghavojha/lightstt/commit/e67c50a50fbd15b5242e169cb3086f0dee9a119d) Check warmup and power changes concurrent with Library retries | No separate hosted run |
| [c115efb2](https://github.com/imraghavojha/lightstt/commit/c115efb278382285dbc9f9b9fd36e188cde6f7f3) Let idle Library retries join an identical pending load while reserving live dictation priority | No separate hosted run |
| [ae9b0baa](https://github.com/imraghavojha/lightstt/commit/ae9b0baa986507197eea0fa9dcae09a88276bd5f) Measure both real workers while retrying the same recording across 40 switches and 40 power notifications `retry-cost` | **[lab 49031333904 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49031333904)**<br>[retry-cost · failure](https://github.com/imraghavojha/lightstt/actions/runs/49031333904/job/150815794451) |
| [b0ea7c78](https://github.com/imraghavojha/lightstt/commit/b0ea7c788ef8948f2b3b74d9c006a7325349f0af) Use the identical pre-fix service from this experiment's own checkout `retry-cost` | **[lab 49031733695 · success](https://github.com/imraghavojha/lightstt/actions/runs/49031733695)**<br>[retry-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49031733695/job/150817075983) (88) |

</details>

## replies

`cloud/lightstt-replies-dec12` · last hosted branch tip [1dd4534d](https://github.com/imraghavojha/lightstt/commit/1dd4534d30725a3431a5cc296c5ac2cd3c5fea7c)

**Preserve explicit silence, reject absent results.** The old reply parser accepted two invalid responses in [150759477413](https://github.com/imraghavojha/lightstt/actions/runs/49013929991/job/150759477413). Queue-owned framing and required reply types reduced that to zero in [150760273996](https://github.com/imraghavojha/lightstt/actions/runs/49014179224/job/150760273996), while retaining both positive cases. The independent worker fixture also splits and coalesces frames and checks the next request after corruption. This boundary prevents a malformed response from deleting work as if recognition had succeeded with an empty string.

<details>
<summary>2 revision(s) · 1 failure, 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [e0a0984f](https://github.com/imraghavojha/lightstt/commit/e0a0984fd43b383d92dbedeacc28b9f2f91f228c) Reject a missing transcript without rejecting an explicit empty reply `reply-protocol` | **[lab 49013929991 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49013929991)**<br>[reply-protocol · failure](https://github.com/imraghavojha/lightstt/actions/runs/49013929991/job/150759477413) (1) |
| [1dd4534d](https://github.com/imraghavojha/lightstt/commit/1dd4534d30725a3431a5cc296c5ac2cd3c5fea7c) Own reply framing on the helper queue and reject absent or mistyped results `reply-protocol` | **[lab 49014179224 · success](https://github.com/imraghavojha/lightstt/actions/runs/49014179224)**<br>[reply-protocol · success](https://github.com/imraghavojha/lightstt/actions/runs/49014179224/job/150760273996) (1) |

</details>

## retire

`cloud/lightstt-retire-dec12` · last hosted branch tip [7174378e](https://github.com/imraghavojha/lightstt/commit/7174378eef21af276c3df26b795638f9b1282cc8)

**Propagate termination intent to children.** A dispatch queue inherited a blocked termination signal. The main-thread control returned zero while the blocked cases returned 8 and inherited ignore returned 9 in [150745373603](https://github.com/imraghavojha/lightstt/actions/runs/49009629133/job/150745373603). Both launchers now restore default child signal disposition and clear the relevant mask. [150746034616](https://github.com/imraghavojha/lightstt/actions/runs/49009834802/job/150746034616) passed all four parent contexts. [150746034409](https://github.com/imraghavojha/lightstt/actions/runs/49009834802/job/150746034409) then observed 89 workers, 40 exact switch deliveries and no surviving worker on quit. Count retired child CPU, including failed warm-ups, and distinguish a kill request from actual process exit.

<details>
<summary>2 revision(s) · 1 failure, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [d2ad9902](https://github.com/imraghavojha/lightstt/commit/d2ad9902dd9b19ec231238c6a1f4d5f012f7b981) Verify the real inference and download launchers under inherited TERM masks and handlers `child-signals` | **[lab 49009629133 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49009629133)**<br>[term-probe · failure · inherited signal mask](https://github.com/imraghavojha/lightstt/actions/runs/49009629133/job/150745373603) |
| [7174378e](https://github.com/imraghavojha/lightstt/commit/7174378eef21af276c3df26b795638f9b1282cc8) Reset inherited termination state in both launchers and include already-reaped workers in the switch CPU budget `child-signals` `rotations` | **[lab 49009834802 · success](https://github.com/imraghavojha/lightstt/actions/runs/49009834802)**<br>[model-rotations · success](https://github.com/imraghavojha/lightstt/actions/runs/49009834802/job/150746034409) (138)<br>[term-probe · success](https://github.com/imraghavojha/lightstt/actions/runs/49009834802/job/150746034616) |

</details>

## library

`cloud/lightstt-library-dec12` · last hosted branch tip [f71bc6d6](https://github.com/imraghavojha/lightstt/commit/f71bc6d6b8e60f83af1ab07b1bdb803f80820511)

**Validate installed assets on use.** A partial directory could look installed. Reject incomplete assets, associate cancellation with one transfer and check that progress from a retired transfer cannot take over. The first hosted run failed compilation. [150663290279](https://github.com/imraghavojha/lightstt/actions/runs/48984044485/job/150663290279) exercised repair, repeated installation and inference for V3 and TDT-CTC 110M in an empty runner. [150810812151](https://github.com/imraghavojha/lightstt/actions/runs/49029799816/job/150810812151) replaced files and the entire directory between checks. Opening the directory once per lookup and checking relative files reduced installed-case CPU 165 → 51 μs, imported 59 → 22 μs, partial 167 → 57 μs and blank directory 19 → 12 μs. Keep fresh checks instead of storing installation truth across changes.

<details>
<summary>3 revision(s) · 1 failure, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [883e7b05](https://github.com/imraghavojha/lightstt/commit/883e7b0590bc7416fb2761d1de1179e7e71d416d) Gate installation on usable assets and tie cancellation to one transfer `model-install` | **[lab 48983481491 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48983481491)**<br>[model-install · failure · compiler ModelLibrary.swift:304](https://github.com/imraghavojha/lightstt/actions/runs/48983481491/job/150661501391) |
| [c2e80105](https://github.com/imraghavojha/lightstt/commit/c2e80105e779dd8b9d4fb93fc9d7f8f4468a8f80) Make the progress callback capture and concurrency contract explicit `model-install` | **[lab 48984044485 · success](https://github.com/imraghavojha/lightstt/actions/runs/48984044485)**<br>[model-install · success](https://github.com/imraghavojha/lightstt/actions/runs/48984044485/job/150663290279) |
| [f71bc6d6](https://github.com/imraghavojha/lightstt/commit/f71bc6d6b8e60f83af1ab07b1bdb803f80820511) Measure fresh model validation under file and entire directory replacement `asset-probe` | **[lab 49029799816 · success](https://github.com/imraghavojha/lightstt/actions/runs/49029799816)**<br>[asset-probe · success](https://github.com/imraghavojha/lightstt/actions/runs/49029799816/job/150810812151) (108) |

</details>

## rotations

`cloud/lightstt-rotations-dec12` · last hosted branch tip [8d6b14ff](https://github.com/imraghavojha/lightstt/commit/8d6b14fff97a8d060978a0051441b6934bb376da)

**Establish the switch workload.** In [150735491564](https://github.com/imraghavojha/lightstt/actions/runs/49006580353/job/150735491564), 40 handoffs between installed V3 and Tiny used the real menu before, during and after recording and during delivery. Each receipt matched the expected model result, archived PCM and text. Counted 89 launches, up to three concurrent workers in a burst, zero at exit. These establish the need to limit redundant speculative replacement while keeping a take bound to its selection.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [8d6b14ff](https://github.com/imraghavojha/lightstt/commit/8d6b14fff97a8d060978a0051441b6934bb376da) Exercise forty paired model handoffs across the status menu, real helper writes, clipboard, history and shutdown `rotations` | **[lab 49006580353 · success](https://github.com/imraghavojha/lightstt/actions/runs/49006580353)**<br>[model-rotations · success](https://github.com/imraghavojha/lightstt/actions/runs/49006580353/job/150735491564) (98) |

</details>

## burst

`cloud/lightstt-burst-dec12` · last hosted branch tip [423333fb](https://github.com/imraghavojha/lightstt/commit/423333fb2a39fde26e903d47e9f3e1d259f53e56)

**Coalesce only speculative replacements.** The original service failed the focused repeated-idle-selection check. [150747217305](https://github.com/imraghavojha/lightstt/actions/runs/49010189971/job/150747217305) exercised the change, then [150755598517](https://github.com/imraghavojha/lightstt/actions/runs/49012721773/job/150755598517) ran four sets of 40 switches in inverse order on one host. Counted worker launches fell 177 → 119 and CPU including retired children 183.78 → 150.19 s. All 160 receipts, recordings and texts agreed. Overall p50/p95 through archival went 1,419/5,017 → 1,204/3,241 ms. Rapid-switch p95 alone rose 1,641 → 3,241 ms. Retain the narrow coalescing window for pending idle loads. Recording, active work and an ordinary model switch do not wait for that window.

<details>
<summary>2 revision(s) · 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [62cf336b](https://github.com/imraghavojha/lightstt/commit/62cf336bea2aecf5556ea6b0908669679ccc0c05) Coalesce repeated speculative replacements while permitting immediate recording, live work and ordinary switches `rotations` | **[lab 49010189971 · success](https://github.com/imraghavojha/lightstt/actions/runs/49010189971)**<br>[model-rotations · success](https://github.com/imraghavojha/lightstt/actions/runs/49010189971/job/150747217305) (138) |
| [423333fb](https://github.com/imraghavojha/lightstt/commit/423333fb2a39fde26e903d47e9f3e1d259f53e56) Compare the identical 40-switch workload in inverse pairs on one machine `rotations` | **[lab 49012721773 · success](https://github.com/imraghavojha/lightstt/actions/runs/49012721773)**<br>[model-rotations · success](https://github.com/imraghavojha/lightstt/actions/runs/49012721773/job/150755598517) (388) |

</details>

## transport

`cloud/lightstt-transport-dec12` · last hosted branch tip [0289900d](https://github.com/imraghavojha/lightstt/commit/0289900d9fab16de721bd924f201c53f1ba3c094)

**Reduce handoff cost while preserving bytes and cleanup.** [150578133791](https://github.com/imraghavojha/lightstt/actions/runs/48957286351/job/150578133791) tested clean mapping reclamation. V3 medians rose 215/211 → 285/300 ms with little RSS benefit. Rejected. The early shared-memory call needed a Darwin C bridge. An independent full-app failure [150579719434](https://github.com/imraghavojha/lightstt/actions/runs/48957781170/job/150579719434) identified a mismatch at the archived float readback even after the on-disk bytes matched. See the history work for the repair.

[150580974950](https://github.com/imraghavojha/lightstt/actions/runs/48958179996/job/150580974950) compared 3,540 transfers. Median handoff of 60 seconds of audio took about 3.37 ms via named file, 1.95 via pipe, 0.53 via persistent shared memory, 0.88 via one-shot shared memory and 1.01 via an unlinked descriptor. Persistent memory retained pages and one-shot shared memory added platform and lifecycle constraints. In [150583619792](https://github.com/imraghavojha/lightstt/actions/runs/48959015026/job/150583619792) three arms each completed 45 V3 deliveries. Named file, unlinked descriptor and framed pipe gave p50/p95 3.53/10.41, 1.65/6.09 and 1.41/5.00 ms. App interrupt wakes per input minute were 646, 607 and 723. Adopt the private unlinked descriptor with serialized reuse, truncation and exact-length checks.

<details>
<summary>8 revision(s) · 2 failure, 4 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [b3b67688](https://github.com/imraghavojha/lightstt/commit/b3b676882d190d2147e25c8a954d54cf5f53532f) Attribute own mapped pages, physical footprint and clean read-only cache behavior across engines `regions` | **[lab 48957286351 · success](https://github.com/imraghavojha/lightstt/actions/runs/48957286351)**<br>[region-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48957286351/job/150578133791) (59) |
| [24091cf1](https://github.com/imraghavojha/lightstt/commit/24091cf1225b288dc5fe2ade9d7d9e0c860917a4) Compare binary pipe, direct read, mapped file and shared memory at identical samples `pcm-cost` | **[lab 48957423969 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48957423969)**<br>[pcm-transfer · failure · compiler Transport.swift:113](https://github.com/imraghavojha/lightstt/actions/runs/48957423969/job/150578572443) |
| [11dcc14b](https://github.com/imraghavojha/lightstt/commit/11dcc14b1f5461e5c328c65bde18fd94195d9633) Report the exact source assertion in optimized interaction runs and compare both stored and decoded PCM | No separate hosted run |
| [e09180f7](https://github.com/imraghavojha/lightstt/commit/e09180f73965702cb087d66c90b4a6891bfad019) Locate first optimized stop-time validation fault strictly `interactions` | **[lab 48957781170 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48957781170)**<br>[interactions · failure · assertion exercise.py:82](https://github.com/imraghavojha/lightstt/actions/runs/48957781170/job/150579719434) (10) |
| [eb2900e6](https://github.com/imraghavojha/lightstt/commit/eb2900e6f3ad784acbde07d17e52de3de23035d2) Bridge the Darwin variadic shm_open call in the transfer comparison `pcm-cost` | **[lab 48957826684 · success](https://github.com/imraghavojha/lightstt/actions/runs/48957826684)**<br>[pcm-transfer · success](https://github.com/imraghavojha/lightstt/actions/runs/48957826684/job/150579864934) (21) |
| [46680dfe](https://github.com/imraghavojha/lightstt/commit/46680dfebb31d854b364b242bb8c62662ce4cf2f) Test one-use anonymous shared pages and an inherited truncated descriptor `pcm-cost` | **[lab 48958179996 · success](https://github.com/imraghavojha/lightstt/actions/runs/48958179996)**<br>[pcm-transfer · success](https://github.com/imraghavojha/lightstt/actions/runs/48958179996/job/150580974950) (31) |
| [f0bd0f16](https://github.com/imraghavojha/lightstt/commit/f0bd0f16e1cb7f05b465bd59c057d2b6eed2a1ef) Carry clipboard and history fixes into the isolated PCM comparison | No separate hosted run |
| [0289900d](https://github.com/imraghavojha/lightstt/commit/0289900d9fab16de721bd924f201c53f1ba3c094) Measure real apps with unlinked transfer or a framed pipe and verify each received buffer `transfer-pair` | **[lab 48959015026 · success](https://github.com/imraghavojha/lightstt/actions/runs/48959015026)**<br>[releases · success](https://github.com/imraghavojha/lightstt/actions/runs/48959015026/job/150583619792) (148) |

</details>
