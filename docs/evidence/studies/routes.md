# Microphone selection and endurance

[Study guide](../README.md) · [Source, job and measurement formats](../archive/README.md) · [Final verification](../../../VERIFICATION.md)

Read the decision first. Each expandable record links the exact revision to its workflow and individual jobs. Numbers in parentheses after results count retained measurement rows, including partial results. A successful negative control may demonstrate a defect. A failure in a reference, fixture or adverse control still appears as a failure.

## input

`cloud/lightstt-input-dec12` · last hosted branch tip [dde39f88](https://github.com/imraghavojha/lightstt/commit/dde39f88068e8890eec3306b8e6310da312bf517) · local tip [`066f4510` local](../archive/local-trees.json)

**Start from a verifiable route and prove each handoff.** An input-only Audio Unit replaced the unreliable pin-plus-engine tap. Early paired attempts did not complete a measurement. Driving Stop externally under normal App Nap produced a regression in [150602829546](https://github.com/imraghavojha/lightstt/actions/runs/48965057895/job/150602829546), 672 to 795 ms/min for silent input. [150610647742](https://github.com/imraghavojha/lightstt/actions/runs/48967534599/job/150610647742) logged all 2,401 callbacks converted yet detected a broken capture, a saturated 24-slot queue and separate timestamp jumps. Slowing feedback was not a solution.

**Batch work without changing packet interpretation.** Initial probes had layout and fixture failures. Explicit layouts in [150614831311](https://github.com/imraghavojha/lightstt/actions/runs/48968855874/job/150614831311) exposed 73 different samples in a 96 kHz stereo trial despite identical lengths. Storing separate native boundaries inside blocks fixed conversion. Moving sealed work off the foreground queue in [150618588491](https://github.com/imraghavojha/lightstt/actions/runs/48970060584/job/150618588491) brought active CPU from 695 to 676 ms/min, physical footprint from 23.52 to 18.17 MiB and RSS from 60.09 to 51.40. Interrupt wakes rose from 417 to 437. A missing test target initially stopped stall testing. Closing the gate before focus lookup then cut Cancel from 1,801 to 1 ms under a held converter in [150620601167](https://github.com/imraghavojha/lightstt/actions/runs/48970697003/job/150620601167). Both units independently read stopped. [150620976244](https://github.com/imraghavojha/lightstt/actions/runs/48970817535/job/150620976244) exercised 144 switches and six disconnects, including reversed aggregate orders, with recovery in 341–370 ms. Keep the bounded asynchronous drain, separate fault types and exact unit readbacks.

<details>
<summary>19 revision(s) · 10 failure, 15 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [a9b8ba51](https://github.com/imraghavojha/lightstt/commit/a9b8ba51580884daa38217de072d37108e207148) Capture through a verified input-only HAL unit with a bounded render queue `hal` | **[lab 48963973300 · success](https://github.com/imraghavojha/lightstt/actions/runs/48963973300)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48963973300/job/150599409433) (15) |
| [f1e8d833](https://github.com/imraghavojha/lightstt/commit/f1e8d83374233c747a91c1259b7df12ace4ac251) Measure four one-minute live recording sessions including teardown and route validation `live-cost` | **[lab 48964222375 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48964222375)**<br>[live-cost · failure · assertion live-cost.py:56](https://github.com/imraghavojha/lightstt/actions/runs/48964222375/job/150600202270) (1) |
| [1f41bd90](https://github.com/imraghavojha/lightstt/commit/1f41bd9041d21403c36c9ccbb66054ac0fb0d3bf) Stress 144 actual live switches and unplug four private virtual inputs during recording `hal` | **[lab 48964404629 · success](https://github.com/imraghavojha/lightstt/actions/runs/48964404629)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48964404629/job/150600775649) (156) |
| [3fc5e433](https://github.com/imraghavojha/lightstt/commit/3fc5e4339ddcf1bc78b9bfe99152ae846e0d4a34) Measure both exact pinned and resolved sole active default inputs in paired releases `live-cost` | **[lab 48964607723 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48964607723)**<br>[live-cost · failure · assertion live-cost.py:72](https://github.com/imraghavojha/lightstt/actions/runs/48964607723/job/150601411975) (1) |
| [d7283fc4](https://github.com/imraghavojha/lightstt/commit/d7283fc49866f67cbc4e0afa00f99587a7bdeb9f) Drive the one-minute stop from the external wall clock under normal App Nap policy `live-cost` | **[lab 48965057895 · success](https://github.com/imraghavojha/lightstt/actions/runs/48965057895)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48965057895/job/150602829546) (17) |
| [8c3a7d80](https://github.com/imraghavojha/lightstt/commit/8c3a7d8002b12fcadd58510348c6179ee7e2c14c) Measure callback and resampling CPU with timestamp continuity and isolated UI controls `capture-profile` | **[lab 48966584320 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48966584320)**<br>[live-breakdown · failure · profile-live.py:85](https://github.com/imraghavojha/lightstt/actions/runs/48966584320/job/150607628664) (7) |
| [d0ca1a90](https://github.com/imraghavojha/lightstt/commit/d0ca1a90ca0128ed09741e46c2c4b386a17833b2) Retain frame and fault counters through every failed control `capture-profile` | **[lab 48967534599 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48967534599)**<br>[live-breakdown · failure · profile-live.py:122](https://github.com/imraghavojha/lightstt/actions/runs/48967534599/job/150610647742) (40) |
| [5e4ac13a](https://github.com/imraghavojha/lightstt/commit/5e4ac13a680410d89deb51d936556d62c7dfa945) Pack render callbacks in-place and verify consumer stalls, timestamps and PCM across formats `blocks` | **[lab 48968619585 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968619585)**<br>[block-equivalence · failure · signal 5](https://github.com/imraghavojha/lightstt/actions/runs/48968619585/job/150614060031)<br>[block-capture · failure · profile-blocks.py:130](https://github.com/imraghavojha/lightstt/actions/runs/48968619585/job/150614060307) (39) |
| [980ebd26](https://github.com/imraghavojha/lightstt/commit/980ebd26b4b0ce79e4b7a5e4fdc8c0313e911227) Classify unsupported formats separately from changed sample sequences `compare-blocks` | **[lab 48968706331 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968706331)**<br>[block-equivalence · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968706331/job/150614340903) (3) |
| [0a9a3c71](https://github.com/imraghavojha/lightstt/commit/0a9a3c71e989d44fc749e0ea16da42dd46a0a21d) Exercise explicit multi-channel layouts and characterize default format support `compare-blocks` | **[lab 48968855874 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968855874)**<br>[block-equivalence · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968855874/job/150614831311) (64) |
| [de9f5f7f](https://github.com/imraghavojha/lightstt/commit/de9f5f7f8ee93762ad96408c5abfee1ce627a94e) Preserve native conversion boundaries inside packed buffers `blocks` | **[lab 48969021083 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48969021083)**<br>[block-equivalence · success](https://github.com/imraghavojha/lightstt/actions/runs/48969021083/job/150615321814) (63)<br>[block-capture · failure · assertion profile-blocks.py:112](https://github.com/imraghavojha/lightstt/actions/runs/48969021083/job/150615321965) (39) |
| [cb23077e](https://github.com/imraghavojha/lightstt/commit/cb23077ea864dd3a3a8e238523524542ac2656a3) Finish sealed microphone work off the UI thread and reject superseded drains `blocks` `hal` `live-cost` | **[lab 48970060584 · success](https://github.com/imraghavojha/lightstt/actions/runs/48970060584)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48970060584/job/150618588198) (156)<br>[block-capture · success](https://github.com/imraghavojha/lightstt/actions/runs/48970060584/job/150618588416) (41)<br>[block-equivalence · success](https://github.com/imraghavojha/lightstt/actions/runs/48970060584/job/150618588433) (63)<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48970060584/job/150618588491) (17) |
| [f75c1933](https://github.com/imraghavojha/lightstt/commit/f75c193380f7572068b5c2a9b41afb1de6c5d137) Require prompt UI cancellation and independent restart during held and overloaded capture `stall` | **[lab 48970184042 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48970184042)**<br>[capture-stress · failure · incomplete checkout](https://github.com/imraghavojha/lightstt/actions/runs/48970184042/job/150618986995) |
| [547154ed](https://github.com/imraghavojha/lightstt/commit/547154edff8e9693f7c1107cb0b0f614adf19dab) Stage the full package test target graph for both stall probes `stall` | **[lab 48970385134 · success](https://github.com/imraghavojha/lightstt/actions/runs/48970385134)**<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/48970385134/job/150619605231) (10) |
| [`09b467be` local](../archive/local-trees.json) Close the input gate before focus lookup and observe the unit stop independently of conversion `stall` `hal` | No separate hosted run |
| [903b21d3](https://github.com/imraghavojha/lightstt/commit/903b21d3e2cd8c7a2cf2fa26717ffb854dcc92aa) Close the input gate before focus lookup and observe the unit stop independently of conversion `stall` `hal` | **[lab 48970697003 · success](https://github.com/imraghavojha/lightstt/actions/runs/48970697003)**<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/48970697003/job/150620601167) (10)<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48970697003/job/150620601347) (156) |
| [`066f4510` local](../archive/local-trees.json) Correlate live frames to each new unit and test both two-source aggregate orders `hal` | No separate hosted run |
| [e37f95b6](https://github.com/imraghavojha/lightstt/commit/e37f95b6ff79d5a875de05fb7de3f7f434ff3ecd) Correlate live frames to each new unit and test both two-source aggregate orders `hal` | **[lab 48970817535 · success](https://github.com/imraghavojha/lightstt/actions/runs/48970817535)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48970817535/job/150620976244) (166) |
| [dde39f88](https://github.com/imraghavojha/lightstt/commit/dde39f88068e8890eec3306b8e6310da312bf517) Distinguish HAL timestamp changes, render faults, overrun, timeout and observed shutdown `blocks` `stall` | **[lab 48971244531 · success](https://github.com/imraghavojha/lightstt/actions/runs/48971244531)**<br>[block-capture · success](https://github.com/imraghavojha/lightstt/actions/runs/48971244531/job/150622337061) (42)<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/48971244531/job/150622337185) (10)<br>[block-equivalence · success](https://github.com/imraghavojha/lightstt/actions/runs/48971244531/job/150622337193) (63) |

</details>

## virtual

`cloud/lightstt-virtual-dec12` · last hosted branch tip [6131bb03](https://github.com/imraghavojha/lightstt/commit/6131bb03f43e0a51f45684a79e27ad153d3a8065)

**Use a real virtual input, in addition to injected files.** First fix discovery of the disposable input-only driver. [150665232618](https://github.com/imraghavojha/lightstt/actions/runs/48984654421/job/150665232618) changed among five devices with duplicate labels and different signals 40 times. All signatures arrived within one converted frame and all 40 corrupt controls were rejected. The first packaged speech trial failed. Using complete shortcut chords and enabling push-to-talk in [150670809345](https://github.com/imraghavojha/lightstt/actions/runs/48986412535/job/150670809345) produced eight visible V3 receipts and two cancels through a sixth input. Each speech packet and outer silence was checked against the generator. No speakers, physical mic or headset were involved.

<details>
<summary>5 revision(s) · 2 failure, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [369da38f](https://github.com/imraghavojha/lightstt/commit/369da38f7e24dfb969381862e59c177f426899a8) Build disposable input-only HAL fixtures for distinct signal tests `virtual-signals` | **[lab 48984295251 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48984295251)**<br>[virtual-fixture · failure · HAL registration](https://github.com/imraghavojha/lightstt/actions/runs/48984295251/job/150664093008) |
| [24fa4bcf](https://github.com/imraghavojha/lightstt/commit/24fa4bcfebc64e9ebe1245d683dccee639aca995) Have Core Audio discover the new fixture and check the sample oracle against injected faults `virtual-signals` | **[lab 48984471661 · success](https://github.com/imraghavojha/lightstt/actions/runs/48984471661)**<br>[virtual-fixture · success](https://github.com/imraghavojha/lightstt/actions/runs/48984471661/job/150664650772) |
| [13a2fb2c](https://github.com/imraghavojha/lightstt/commit/13a2fb2c237e7aebe28c859b2c8a3a8c8a4c41d8) Verify captured frequency and frame conservation after 40 real HAL input switches `virtual-signals` | **[lab 48984654421 · success](https://github.com/imraghavojha/lightstt/actions/runs/48984654421)**<br>[virtual-fixture · success](https://github.com/imraghavojha/lightstt/actions/runs/48984654421/job/150665232618) (41) |
| [c5606066](https://github.com/imraghavojha/lightstt/commit/c5606066640ad126b17a2387a8b4209e036ceb0d) Drive the unmodified release through virtual speech, real shortcuts and an external visible receipt `virtual-speech` | **[lab 48985412752 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48985412752)**<br>[virtual-speech · failure · assertion receiver.py:21](https://github.com/imraghavojha/lightstt/actions/runs/48985412752/job/150667619315) (2) |
| [6131bb03](https://github.com/imraghavojha/lightstt/commit/6131bb03f43e0a51f45684a79e27ad153d3a8065) Exercise full shortcut chords, verify release at the session and enable push to talk `virtual-speech` | **[lab 48986412535 · success](https://github.com/imraghavojha/lightstt/actions/runs/48986412535)**<br>[virtual-speech · success](https://github.com/imraghavojha/lightstt/actions/runs/48986412535/job/150670809345) (20) |

</details>

## pinprobe

`cloud/lightstt-pinprobe-dec12` · last hosted branch tip [b9a4d85b](https://github.com/imraghavojha/lightstt/commit/b9a4d85bf1344de233a649527c924c21419c0b81)

**Isolate the pin failure from inference.** Test five distinct virtual inputs twice per build. [150752450379](https://github.com/imraghavojha/lightstt/actions/runs/49011750238/job/150752450379) correctly read 10/10 requested identities on main but observed zero tap frames in 10/10. The test assertion after cancellation fired. The candidate independently observed the signal and frame arrival in all ten. The paired test stays red for the failed baseline. It demonstrates the difference between routing and sample health.

<details>
<summary>1 revision(s) · 1 failure</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [b9a4d85b](https://github.com/imraghavojha/lightstt/commit/b9a4d85bf1344de233a649527c924c21419c0b81) Measure callbacks on each of five actual virtual pins in both main and the candidate `pin-probe` | **[lab 49011750238 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49011750238)**<br>[pins · failure · assertion live-cost.py:201](https://github.com/imraghavojha/lightstt/actions/runs/49011750238/job/150752450379) (21) |

</details>

## onset

`cloud/lightstt-onset-dec12` · last hosted branch tip [09c82b96](https://github.com/imraghavojha/lightstt/commit/09c82b96221ec54d67cbeb525d53d52f66358d36)

**Treat phase publication as a reentrancy boundary.** Four tests reproduced eight failures when an observer synchronously cancelled or replaced a take. Revalidate generation and deadline after publication. Extract `LiveCapture` to pair a microphone, interruption, media and sealed output with their take. The `publish-stage-old` and `publish-stage-fixed` records bracket the correction. Linux then passed 111 runtime cases. At first the native Quit path still referenced the retired ducking method, so three hosted jobs failed to build. [09c82b96](https://github.com/imraghavojha/lightstt/commit/09c82b96221ec54d67cbeb525d53d52f66358d36) routed both active and idle Quit through the owner. Interactions, HAL and picker signals all passed. Keep the shared production owner and synchronous replacement tests.

<details>
<summary>4 revision(s) · 3 failure, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [507297fc](https://github.com/imraghavojha/lightstt/commit/507297fce598a335b709bbc06d34f4e1ffe68f16) Revalidate take and deadline after synchronous phase observers before authorizing follow-up work | No separate hosted run |
| [38867aa1](https://github.com/imraghavojha/lightstt/commit/38867aa1fa287ac7750501420e82f6ff9675becf) Pair the verified microphone, its media owner and its sealed audio across synchronous restarts in production and stress tests | No separate hosted run |
| [0b2267fa](https://github.com/imraghavojha/lightstt/commit/0b2267fa287338a8cb98a00ad54a35bc19adca3e) Check production capture handoffs through real HAL, controls, shortcuts and clipboard recovery `hal` `interactions` `picker-signals` | **[lab 49050517094 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49050517094)**<br>[interactions · failure · compiler AppController.swift:458](https://github.com/imraghavojha/lightstt/actions/runs/49050517094/job/150878238772)<br>[live-audio · failure · compiler AppController.swift:458](https://github.com/imraghavojha/lightstt/actions/runs/49050517094/job/150878239162)<br>[picker-signals · failure · compiler AppController.swift:458](https://github.com/imraghavojha/lightstt/actions/runs/49050517094/job/150878239526) |
| [09c82b96](https://github.com/imraghavojha/lightstt/commit/09c82b96221ec54d67cbeb525d53d52f66358d36) Send both active and idle Quit through the shared live capture owner `hal` `interactions` `picker-signals` | **[lab 49051204991 · success](https://github.com/imraghavojha/lightstt/actions/runs/49051204991)**<br>[interactions · success](https://github.com/imraghavojha/lightstt/actions/runs/49051204991/job/150880459762) (64)<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/49051204991/job/150880460053) (181)<br>[picker-signals · success](https://github.com/imraghavojha/lightstt/actions/runs/49051204991/job/150880460165) (342) |

</details>

## voice

`cloud/lightstt-voice-dec12` · last hosted branch tip [4c72c784](https://github.com/imraghavojha/lightstt/commit/4c72c7845897968bca88f83d6522792dbe606efc)

**Check the complete packages through global shortcuts.** In [150677597688](https://github.com/imraghavojha/lightstt/actions/runs/48988560149/job/150677597688) the first main take timed out in all four launches after Stop, with no inference, receipt or history entry. The candidate produced 32 visible receipts and eight clean cancels in four launches, with the generated PCM and archive checked separately. Main has no latency distribution for this path. The pin probe isolates a matching failure to receive samples. Never credit these timeouts as a speed improvement.

<details>
<summary>1 revision(s) · 1 failure</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [4c72c784](https://github.com/imraghavojha/lightstt/commit/4c72c7845897968bca88f83d6522792dbe606efc) Compare the packaged main and candidate on the same signal source through global shortcuts `virtual-speech` | **[lab 48988560149 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48988560149)**<br>[virtual-speech · failure · assertion receiver.py:21](https://github.com/imraghavojha/lightstt/actions/runs/48988560149/job/150677597688) (168) |

</details>

## linked

`cloud/lightstt-linked-dec12` · last hosted branch tip [35c9a42d](https://github.com/imraghavojha/lightstt/commit/35c9a42dcf05a931d3dfb2597c67d0d764bba9f9)

**Treat linked channels as mutable during the operation.** A simulated change between channels made the old mute, boost and restore paths overwrite the second channel. A failed setter could claim ownership. Recheck each channel before writing and require successful status plus readback. The `linked-before` and `linked-green` runs cover the interleaving. Player descriptors passed but the test-only virtual input setter initially failed to compile. Preserve its device restriction and return status. [150760024205](https://github.com/imraghavojha/lightstt/actions/runs/49014099675/job/150760024205) then passed 36 adjustments.

<details>
<summary>2 revision(s) · 1 failure, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [36bc5a33](https://github.com/imraghavojha/lightstt/commit/36bc5a339dbdc80423d22dce3a887107120def7d) Check each channel again before changing its level and never claim a rejected volume write `levels` `player-port` | **[lab 49012080727 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49012080727)**<br>[virtual-levels · failure · assertion check.py:24](https://github.com/imraghavojha/lightstt/actions/runs/49012080727/job/150753519314)<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49012080727/job/150753519426) (50) |
| [35c9a42d](https://github.com/imraghavojha/lightstt/commit/35c9a42dcf05a931d3dfb2597c67d0d764bba9f9) Retain the virtual input write guard on the new status-returning setter `levels` | **[lab 49014099675 · success](https://github.com/imraghavojha/lightstt/actions/runs/49014099675)**<br>[virtual-levels · success](https://github.com/imraghavojha/lightstt/actions/runs/49014099675/job/150760024205) (50) |

</details>

## levels

`cloud/lightstt-levels-dec12` · last hosted branch tip [ac3f41f5](https://github.com/imraghavojha/lightstt/commit/ac3f41f5a2494df935f3359d4a376a194419c1c0) · local tip [`361aefed` local](../archive/local-trees.json)

**Observe mixer ownership on a silent disposable control.** [150694250590](https://github.com/imraghavojha/lightstt/actions/runs/48993827747/job/150694250590) exercised 36 real HAL adjustments including quantization, boosts, mute and manual changes on a nondefault synthetic input. [150698308815](https://github.com/imraghavojha/lightstt/actions/runs/48995102489/job/150698308815) added 12 app cases including six rapid restarts and cancellations. [150830409817](https://github.com/imraghavojha/lightstt/actions/runs/49035855316/job/150830409817) recorded 36 adjustments with zero errors and 18 independent silent captures. Keep rejection of partial layouts and incomplete readback, including the deliberately broken portable checks. These tests avoid changing actual system output levels. Actual music and physical volume controls remain separate gaps.

<details>
<summary>5 revision(s) · 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [4efc87f4](https://github.com/imraghavojha/lightstt/commit/4efc87f4e000aec54052922332948ba2258c25b4) Measure real HAL volume ownership on a private, silent, nondefault input `levels` | **[lab 48993827747 · success](https://github.com/imraghavojha/lightstt/actions/runs/48993827747)**<br>[virtual-levels · success](https://github.com/imraghavojha/lightstt/actions/runs/48993827747/job/150694250590) (37) |
| [f9110e47](https://github.com/imraghavojha/lightstt/commit/f9110e47fb4d39ee83ad80d39586d44751e3a017) Observe mute ownership through rapid captures, cancellation and next-take route changes `levels` | **[lab 48995102489 · success](https://github.com/imraghavojha/lightstt/actions/runs/48995102489)**<br>[virtual-levels · success](https://github.com/imraghavojha/lightstt/actions/runs/48995102489/job/150698308815) (49) |
| [56554e8a](https://github.com/imraghavojha/lightstt/commit/56554e8accc67b8b29bcd37ea1d98f7bf370d93b) Refresh silent mixer study with queued player controls | No separate hosted run |
| [ac3f41f5](https://github.com/imraghavojha/lightstt/commit/ac3f41f5a2494df935f3359d4a376a194419c1c0) Bind mixer changes to the verified input and prove every channel is quiet `levels` | **[lab 49035855316 · success](https://github.com/imraghavojha/lightstt/actions/runs/49035855316)**<br>[virtual-levels · success](https://github.com/imraghavojha/lightstt/actions/runs/49035855316/job/150830409817) (51) |
| [`361aefed` local](../archive/local-trees.json) Break completeness and readback in isolated portable mixer controls | No separate hosted run |

</details>

## profile

`cloud/lightstt-profile-dec12` · last hosted branch tip [e1290571](https://github.com/imraghavojha/lightstt/commit/e12905713da40601d6f3b2dcb730dcd3c783a4bf)

**Reproduce a connected device changing profile.** [150672289534](https://github.com/imraghavojha/lightstt/actions/runs/48986881754/job/150672289534) exposed stale choices while a virtual headset remained paired. Direct UID resolution over 4,800 calls reduced lookup CPU from about 9.43 to 1.68 µs. Subscribe to availability, label and streams through one inventory. The early fixture had compilation and stalled-state failures, and its internal alive flag did not reproduce public HAL availability. Separate the setter, HAL readback and menu event loop. Actually withdraw and republish the virtual input. [150680107320](https://github.com/imraghavojha/lightstt/actions/runs/48989367974/job/150680107320) observed six inventory changes with matching selectors. Four interrupted captures saved all surviving PCM with no paste, followed by successful alternative and restored pins. Keep the explicit intervention in the test driver and verify it from outside the driver.

<details>
<summary>5 revision(s) · 4 failure, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [d9e1ae2b](https://github.com/imraghavojha/lightstt/commit/d9e1ae2b1e7598d9b6f91de516c425e52802eeba) Reproduce input-only profile, availability and label changes while a synthetic device stays paired `profile` | **[lab 48986881754 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48986881754)**<br>[virtual-profile · failure · assertion check.py:103](https://github.com/imraghavojha/lightstt/actions/runs/48986881754/job/150672289534) (32) |
| [c45f51fc](https://github.com/imraghavojha/lightstt/commit/c45f51fc4d60b7dab31cdc09255aa02e69af89dc) Watch input streams, availability and label changes from a single device list and resolve pins directly `profile` `hal` | **[lab 48987498210 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48987498210)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48987498210/job/150674249078) (180)<br>[virtual-profile · failure · timeout subprocess.py:1434](https://github.com/imraghavojha/lightstt/actions/runs/48987498210/job/150674249337) |
| [39fd3313](https://github.com/imraghavojha/lightstt/commit/39fd331376afc669a37aaca18b1b38384113e16a) Keep bounded stage and sanitized stack evidence if a Core Audio profile transition stalls `profile` | **[lab 48988192122 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48988192122)**<br>[virtual-profile · failure · assertion check.py:132](https://github.com/imraghavojha/lightstt/actions/runs/48988192122/job/150676437899) (44) |
| [52f5a9c8](https://github.com/imraghavojha/lightstt/commit/52f5a9c83c7aba026d2a119167fadb01968f6229) Separate the driver control setter, HAL readback and menu event loop during full profile changes `profile` | **[lab 48988845926 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48988845926)**<br>[virtual-profile · failure · assertion check.py:139](https://github.com/imraghavojha/lightstt/actions/runs/48988845926/job/150678462641) (52) |
| [e1290571](https://github.com/imraghavojha/lightstt/commit/e12905713da40601d6f3b2dcb730dcd3c783a4bf) Publish real loss and return in the test driver and require exact interrupted audio recovery across headset switches `profile` | **[lab 48989367974 · success](https://github.com/imraghavojha/lightstt/actions/runs/48989367974)**<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/48989367974/job/150680107320) (55) |

</details>

## rate

`cloud/lightstt-rate-dec12` · last hosted branch tip [a6e9d9e9](https://github.com/imraghavojha/lightstt/commit/a6e9d9e9d51d03fa482c1748a3da7b7c995a7170)

**A stable UID does not imply a stable rate.** After fixing the fixture import, [150715276840](https://github.com/imraghavojha/lightstt/actions/runs/49000333180/job/150715276840) changed 44.1 to 48 kHz while notifications were held. All eight recordings reached transcription in error. Checking only the negotiated unit format still accepted stale AUHAL information. A first nominal-clock check used the wrong scope and failed compilation. Read the actual device clock using object scope before shutdown. [150726462156](https://github.com/imraghavojha/lightstt/actions/runs/49003790745/job/150726462156) classified 8/8 direct and fallback cases as interrupted, preserved PCM exactly and recovered for all eight subsequent attempts.

<details>
<summary>5 revision(s) · 5 failure, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [a4d44dcb](https://github.com/imraghavojha/lightstt/commit/a4d44dcbda679b1131a8898f54e4fb91dd6ee11a) Reproduce a real Core Audio sample rate change racing Stop with the same two-channel device `rate` | **[lab 48999649446 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48999649446)**<br>[virtual-rate · failure · compiler NativeCaptureBridge.swift:7](https://github.com/imraghavojha/lightstt/actions/runs/48999649446/job/150713053789) |
| [e61af5e2](https://github.com/imraghavojha/lightstt/commit/e61af5e23a30876619a14b585be729b4933a72ba) Include Foundation with the hosted rate-change test hook `rate` | **[lab 49000333180 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49000333180)**<br>[virtual-rate · failure · assertion check.py:239](https://github.com/imraghavojha/lightstt/actions/runs/49000333180/job/150715276840) (12) |
| [791c6888](https://github.com/imraghavojha/lightstt/commit/791c6888cb088810cbde1d4f373caad526437882) Verify the negotiated format at Stop while the input is still running `rate` `profile` | **[lab 49001321122 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49001321122)**<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/49001321122/job/150718508489) (73)<br>[virtual-rate · failure · assertion check.py:239](https://github.com/imraghavojha/lightstt/actions/runs/49001321122/job/150718508685) (11) |
| [cb0e1fa3](https://github.com/imraghavojha/lightstt/commit/cb0e1fa33bf224af8b6d86ebdce05665595b789b) Verify negotiated input rate against the device clock while AUHAL still reports the old format `rate` `hal` | **[lab 49003276842 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49003276842)**<br>[live-audio · failure · compiler HALInput.swift:174](https://github.com/imraghavojha/lightstt/actions/runs/49003276842/job/150724817662)<br>[virtual-rate · failure · compiler HALInput.swift:174](https://github.com/imraghavojha/lightstt/actions/runs/49003276842/job/150724818037) |
| [a6e9d9e9](https://github.com/imraghavojha/lightstt/commit/a6e9d9e9d51d03fa482c1748a3da7b7c995a7170) Use the Core Audio object scope for the nominal clock read `rate` `hal` | **[lab 49003790745 · success](https://github.com/imraghavojha/lightstt/actions/runs/49003790745)**<br>[virtual-rate · success](https://github.com/imraghavojha/lightstt/actions/runs/49003790745/job/150726462156) (10)<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/49003790745/job/150726462382) (180) |

</details>

## ui

`cloud/lightstt-ui-dec12` · last hosted branch tip [f971e492](https://github.com/imraghavojha/lightstt/commit/f971e492134f7038fb2f008570ec8cb1412f9ea7)

**Drive both menus as the user sees them.** Initial Accessibility probes failed to find or open the expected element and distinguish an unrelated prompt. [150641235709](https://github.com/imraghavojha/lightstt/actions/runs/48977169184/job/150641235709) and [150644171309](https://github.com/imraghavojha/lightstt/actions/runs/48978097492/job/150644171309) then reproduced stale selection after a live route change and cancellation. Share the defaults suite, observe the preference in the header and use a native inline picker with a real selection mark. Two more probes failed on the fourth opening. Require the old menu to finish tracking, the idle header to be visible and the window to be active. [150651307657](https://github.com/imraghavojha/lightstt/actions/runs/48980289575/job/150651307657) passed 36 interactions. Keep independent checks of mark, text, incoming silence and actual capture device. A click alone cannot establish any of them.

<details>
<summary>9 revision(s) · 7 failure, 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [3a5d0157](https://github.com/imraghavojha/lightstt/commit/3a5d0157447601a9d53cc7a0145adfafeba4ac0f) Press the actual Settings picker via Accessibility and check route and sample status independently `picker` | **[lab 48976359370 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48976359370)**<br>[settings-picker · failure · assertion control.py:37](https://github.com/imraghavojha/lightstt/actions/runs/48976359370/job/150638624753) |
| [30106e49](https://github.com/imraghavojha/lightstt/commit/30106e492034c4fc8ad572ed0f44b66d81f65fd7) Match microphone parent by its title prefix with attributed selection detail `settings-picker` | **[lab 48976878210 · skipped](https://github.com/imraghavojha/lightstt/actions/runs/48976878210)** |
| [ef059ed4](https://github.com/imraghavojha/lightstt/commit/ef059ed4e209edd00de55007466db3edefe7d9ad) Exercise native menu detail parsing `picker` | **[lab 48976885891 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48976885891)**<br>[settings-picker · failure · assertion control.py:61](https://github.com/imraghavojha/lightstt/actions/runs/48976885891/job/150640303762) (1) |
| [dce2c23c](https://github.com/imraghavojha/lightstt/commit/dce2c23c8396cacf5851c1439bcd452bba11a8bd) Distinguish launch evidence from interactive prompts `picker` | **[lab 48977169184 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48977169184)**<br>[settings-picker · failure · assertion control.py:42](https://github.com/imraghavojha/lightstt/actions/runs/48977169184/job/150641235709) (26) |
| [93433cc1](https://github.com/imraghavojha/lightstt/commit/93433cc1298d15bfd76b5d863a597229cb40ce6d) Observe selection and ordering around the Settings refresh after cancel `picker` | **[lab 48978097492 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48978097492)**<br>[settings-picker · failure · assertion control.py:42](https://github.com/imraghavojha/lightstt/actions/runs/48978097492/job/150644171309) (29) |
| [85a6594b](https://github.com/imraghavojha/lightstt/commit/85a6594ba4717694f6a76aa478602c386ca0c85d) Use one preference store and real menu selection marks in the Settings microphone picker `picker` | **[lab 48978523270 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48978523270)**<br>[settings-picker · failure · assertion control.py:42](https://github.com/imraghavojha/lightstt/actions/runs/48978523270/job/150645531406) (7) |
| [eb77b8ad](https://github.com/imraghavojha/lightstt/commit/eb77b8adb57ae4822b40be8edeb45c296751dea8) Assert both AX separators, all three enabled microphone choices and one checked selection `picker` | **[lab 48978854878 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48978854878)**<br>[settings-picker · failure · assertion control.py:42](https://github.com/imraghavojha/lightstt/actions/runs/48978854878/job/150646589828) (35) |
| [b5db28c4](https://github.com/imraghavojha/lightstt/commit/b5db28c4c3bb6ee5a907988b10dbdd500273b146) Require AX confirmation of the idle header after every cancellation before pressing the next menu `picker` | **[lab 48979688610 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48979688610)**<br>[settings-picker · failure · assertion control.py:60](https://github.com/imraghavojha/lightstt/actions/runs/48979688610/job/150649366159) (35) |
| [f971e492](https://github.com/imraghavojha/lightstt/commit/f971e492134f7038fb2f008570ec8cb1412f9ea7) Observe actual menu lifecycle and require closure on the previous option `picker` | **[lab 48980289575 · success](https://github.com/imraghavojha/lightstt/actions/runs/48980289575)**<br>[settings-picker · success](https://github.com/imraghavojha/lightstt/actions/runs/48980289575/job/150651307657) (159) |

</details>

## arrival

`cloud/lightstt-arrival-dec12` · last hosted branch tip [31715d1c](https://github.com/imraghavojha/lightstt/commit/31715d1c90f604b55bbac0982892aab41131fd23) · local tip [`78a5d3c6` local](../archive/local-trees.json)

**Decouple sample health from drawing.** Continue counting arriving packets and held-shortcut progress when the meter has settled. Stop publishing unchanged silence to the view and fence observers by take even if callbacks synchronously switch routes. [150730777002](https://github.com/imraghavojha/lightstt/actions/runs/49005118889/job/150730777002) compared four live silent minutes per arm. Active CPU fell 451.1 to 356.7 ms/min and whole-window CPU 489.1 to 389.8. IRQ wakes rose 427 to 428, package wakes 336 to 365 and physical footprint 15.04 to 15.24 MiB. HAL, fullscreen and virtual speech checks passed. This optimization mainly helps quiet input.

<details>
<summary>2 revision(s) · 4 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [31715d1c](https://github.com/imraghavojha/lightstt/commit/31715d1c90f604b55bbac0982892aab41131fd23) Separate audio arrival from meter publication and suppress repeated silence once bars settle `live-cost` `spaces` `hal` `virtual-speech` | **[lab 49005118889 · success](https://github.com/imraghavojha/lightstt/actions/runs/49005118889)**<br>[virtual-speech · success](https://github.com/imraghavojha/lightstt/actions/runs/49005118889/job/150730776692) (22)<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/49005118889/job/150730776865) (180)<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49005118889/job/150730777002) (17)<br>[fullscreen · success](https://github.com/imraghavojha/lightstt/actions/runs/49005118889/job/150730777063) (79) |
| [`78a5d3c6` local](../archive/local-trees.json) Fence reentrant meter observers when a route is replaced during signal delivery | No separate hosted run |

</details>

## endurance

`cloud/lightstt-endurance-dec12` · last hosted branch tip [a5ac0e64](https://github.com/imraghavojha/lightstt/commit/a5ac0e649902d25452f93857d56cd3309c08f6ba)

**Extend the run after a clean 720-take trial.** [150748938272](https://github.com/imraghavojha/lightstt/actions/runs/49010701505/job/150748938272) stopped at interaction 188 of a planned 1,500. Samples 9,408 through 9,919 differed, a 32 ms interval at 16 kHz. The driver saw 61,952 frames, the sealed stream 61,440 and both recorded timing evidence. Counting callbacks cannot by itself locate this failure. Later tests kept observing all 1,500 attempts after discrepancies while retaining a failing exit.

<details>
<summary>1 revision(s) · 1 failure</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [a5ac0e64](https://github.com/imraghavojha/lightstt/commit/a5ac0e649902d25452f93857d56cd3309c08f6ba) Track 1500 global shortcuts, exact microphone deliveries, bounded history and descriptor counts over two hours `virtual-endurance` | **[lab 49010701505 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49010701505)**<br>[virtual-endurance · failure · assertion speech.py:160](https://github.com/imraghavojha/lightstt/actions/runs/49010701505/job/150748938272) (397) |

</details>

## soak

`cloud/lightstt-soak-dec12` · last hosted branch tip [2e5f427a](https://github.com/imraghavojha/lightstt/commit/2e5f427a4b044b59aaa0e8d61d34bbf5523c9a97)

**Keep a resident V3 helper while repeating global shortcuts, verifying the archive and rotating history.** [150693998091](https://github.com/imraghavojha/lightstt/actions/runs/48993745510/job/150693998091) completed 470 exact visible deliveries and 118 cancels, then hit a mismatch on interaction 589 of 720. The app was still alive and history reached 471 entries. This run did not identify which side of the callback lost audio. Follow-up experiments compare emitted, received and archived PCM independently. Do not pool this incomplete trial with the later complete 720 attempts.

<details>
<summary>2 revision(s) · 1 failure</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [b0ba00f0](https://github.com/imraghavojha/lightstt/commit/b0ba00f03e9fda061a1eb680c8e3e0cb586817c8) Exercise 720 packaged releases of the shortcut with one resident worker and exact Library rotation | No separate hosted run |
| [2e5f427a](https://github.com/imraghavojha/lightstt/commit/2e5f427a4b044b59aaa0e8d61d34bbf5523c9a97) Time per-stage growth through 576 deliveries and 144 cancellations with pre-stop route readback `virtual-soak` | **[lab 48993745510 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48993745510)**<br>[virtual-soak · failure · assertion speech.py:120](https://github.com/imraghavojha/lightstt/actions/runs/48993745510/job/150693998091) (1120) |

</details>

## evidence

`cloud/lightstt-evidence-dec12` · last hosted branch tip [b009a541](https://github.com/imraghavojha/lightstt/commit/b009a54193d5bed77eb240feae8002707415715e)

**Retain the failing signal and distinguish the side of the callback.** In [150764792328](https://github.com/imraghavojha/lightstt/actions/runs/49015580790/job/150764792328) eight of 1,200 recorded utterances differed from the generator despite 148,903 packets matching from callback onward. App footprint climbed 18.02 to 19.02 MiB from interaction 700 to 1,500 after history was full. [150815051978](https://github.com/imraghavojha/lightstt/actions/runs/49031106043/job/150815051978) alternated direct and AUHAL for 600 accepted takes each plus 300 cancels. All 148,842 observed packets matched through seal. Six utterances had earlier gaps, five of 512 frames and one of 1,024. Four involved the Audio Unit and two the direct path.

**Retest after ownership fixes.** [150862630392](https://github.com/imraghavojha/lightstt/actions/runs/49045751204/job/150862630392) showed three changed utterances in 1,200, at interactions 407, 670 and 849. Each lost 512 frames with discontinuities in the app and driver clocks. There were 300 cancellations. App footprint from 700 to 1,500 moved 13.46 to 13.52 MiB versus 14.11 to 15.60 in [150817708522](https://github.com/imraghavojha/lightstt/actions/runs/49031929390/job/150817708522). A steady count of 288 leaked blocks totaling 14,400 bytes still warrants caution. Neither a correct receipt nor replay from the capture boundary proves the original source survived. These are red runs on separate VMs, with no estimate of the physical-device rate.

<details>
<summary>5 revision(s) · 3 failure</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [ea21a7de](https://github.com/imraghavojha/lightstt/commit/ea21a7de6aca264436811ba89a42d7f7905c74fc) Trace the exact render boundary across 1,500 virtual interactions and retain every failure `packet-endurance` | **[lab 49015580790 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49015580790)**<br>[packet-endurance · failure · assertion speech.py:354](https://github.com/imraghavojha/lightstt/actions/runs/49015580790/job/150764792328) (3322) |
| [025c5797](https://github.com/imraghavojha/lightstt/commit/025c579759792020535d6f6876f32c6adaf1cad9) Align the raw packet controls to 8e2d85b | No separate hosted run |
| [04ef997f](https://github.com/imraghavojha/lightstt/commit/04ef997f45176ef324c38784516b9004daf83813) Compare direct and Audio Unit capture over 1500 shortcuts with work, idle gap and Library evidence `packet-pair` | **[lab 49031106043 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49031106043)**<br>[packet-endurance · failure · assertion speech.py:382](https://github.com/imraghavojha/lightstt/actions/runs/49031106043/job/150815051978) (3326) |
| [9f1f0df2](https://github.com/imraghavojha/lightstt/commit/9f1f0df228120e623c667be7c01aea45c7eeca0c) Check sustained capture on release 73b0594 after HAL lifetime and player changes | No separate hosted run |
| [b009a541](https://github.com/imraghavojha/lightstt/commit/b009a54193d5bed77eb240feae8002707415715e) Compare backend callback gaps and sample the release heap through 1,500 virtual interactions `session-growth` | **[lab 49045751204 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49045751204)**<br>[session-growth · failure · assertion speech.py:389](https://github.com/imraghavojha/lightstt/actions/runs/49045751204/job/150862630392) (3178) |

</details>
