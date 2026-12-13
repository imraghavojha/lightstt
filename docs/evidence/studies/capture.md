# Audio integrity and capture cost

[Study guide](../README.md) · [Source, job and measurement formats](../archive/README.md) · [Final verification](../../../VERIFICATION.md)

Read the decision first. Each expandable record links the exact revision to its workflow and individual jobs. Numbers in parentheses after results count retained measurement rows, including partial results. A successful negative control may demonstrate a defect. A failure in a reference, fixture or adverse control still appears as a failure.

## audio

`cloud/lightstt-audio-dec12` · last hosted branch tip [e6da52eb](https://github.com/imraghavojha/lightstt/commit/e6da52eb699adbb0482d429e5ec282e3d94dd068)

**Separate driver work from the capture pipeline.** In [150623136607](https://github.com/imraghavojha/lightstt/actions/runs/48971490727/job/150623136607) a minimal input-only Objective-C probe on silent stereo 48 kHz measured 48–61 ms CPU/min with a direct callback, 107–116 with AUHAL. Dispatch raised those to 106–110 and 137–170. [150627583739](https://github.com/imraghavojha/lightstt/actions/runs/48972901086/job/150627583739) incorrectly required a callback before starting. Check registration separately, then check the actual first packet. In the complete app [150630327803](https://github.com/imraghavojha/lightstt/actions/runs/48973767559/job/150630327803) eight alternating one-minute takes fell from 590 to 489 ms/min, with *more* wakes. That justified testing a restricted direct path with a general fallback. It proved no audible speech pickup.

**Avoid copying a growing recording.** After the isolated Swift array test, [150629797522](https://github.com/imraghavojha/lightstt/actions/runs/48973603568/job/150629797522) generated up to 3,600 seconds plus 200 repeats, hashing conversion, history metadata and WAV bytes. Default, 300 and 4,096 seconds of initial capacity gave 614.07, 504.56 and 229.71 MiB peak at an hour, CPU 1,657, 1,600 and 1,577 ms. Upfront capacity added about 3% CPU on repeats. [150630984385](https://github.com/imraghavojha/lightstt/actions/runs/48973970839/job/150630984385) confirmed 355 MiB even for a 2,048 s reserve. Waiting and allocator pressure relief did not reliably release pages. The candidate reserves virtual space on demand, with growth and allocation failure covered separately, without capping dictation at that reserve.

<details>
<summary>6 revision(s) · 1 failure, 5 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [0b50e9c7](https://github.com/imraghavojha/lightstt/commit/0b50e9c7cb7df47fa2e4afa7fa7c827e3393df1c) Compare input-only HAL, direct IOProc and dispatch costs on the same verified virtual device `driver-cost` | **[lab 48971490727 · success](https://github.com/imraghavojha/lightstt/actions/runs/48971490727)**<br>[driver-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48971490727/job/150623136607) (21) |
| [b4f4b544](https://github.com/imraghavojha/lightstt/commit/b4f4b5445e7d9184682ca21261dc764af752c7f4) Measure Swift capture growth, peak and retained memory up to an hour and 1000 repeated takes `array-cost` | **[lab 48972767996 · success](https://github.com/imraghavojha/lightstt/actions/runs/48972767996)**<br>[array-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48972767996/job/150627149213) (61) |
| [6a982429](https://github.com/imraghavojha/lightstt/commit/6a98242967acd13084640e941605992a435886b0) Compare verified direct callbacks with the complete HAL app on silent virtual stereo `direct` | **[lab 48972901086 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48972901086)**<br>[direct · failure · assertion live-cost.py:61](https://github.com/imraghavojha/lightstt/actions/runs/48972901086/job/150627583739) (3) |
| [37f62217](https://github.com/imraghavojha/lightstt/commit/37f6221713e06ace0354e66174a1aaa8ee346365) Compare release memory and CPU with unchanged resampler and archive bytes through one hour `capacity` | **[lab 48973603568 · success](https://github.com/imraghavojha/lightstt/actions/runs/48973603568)**<br>[capacity · success](https://github.com/imraghavojha/lightstt/actions/runs/48973603568/job/150629797522) (37) |
| [605f042a](https://github.com/imraghavojha/lightstt/commit/605f042a773a30d5d6d031110ad4c68b4dc1c8a9) Check callback device after the first packet and preflight the registered object separately `direct` | **[lab 48973767559 · success](https://github.com/imraghavojha/lightstt/actions/runs/48973767559)**<br>[direct · success](https://github.com/imraghavojha/lightstt/actions/runs/48973767559/job/150630327803) (17) |
| [e6da52eb](https://github.com/imraghavojha/lightstt/commit/e6da52eb699adbb0482d429e5ec282e3d94dd068) Separate transient buffer capacity, delayed release and allocator pressure costs `capacity` | **[lab 48973970839 · success](https://github.com/imraghavojha/lightstt/actions/runs/48973970839)**<br>[capacity · success](https://github.com/imraghavojha/lightstt/actions/runs/48973970839/job/150630984385) (31) |

</details>

## converter

`cloud/lightstt-converter-dec12` · last hosted branch tip [3a80695f](https://github.com/imraghavojha/lightstt/commit/3a80695fee5b7b2c6505de083bb8e1c46dbe269e)

**Measure copies against exact audio.** Direct AudioConverter failed 140 of 630 tests on multichannel nonzero input. Explicit layouts repaired 2,340 cases per variant and lowered component CPU from 3.94 to 3.07 s. Live cost fell only from 634 to 615 ms/min and package wakes rose from 242 to 286. Unaligned planar reads then matched 3,744 cases per variant at 12.87 to 9.74 s. [150656603036](https://github.com/imraghavojha/lightstt/actions/runs/48981940707/job/150656603036) averaged 664 to 647 ms/min for capture but 819 to 826 ms including the surrounding work. Reject both replacements.

**Check input lifetime even when the frame count agrees.** The polarity marker probe in [150883707866](https://github.com/imraghavojha/lightstt/actions/runs/49052214530/job/150883707866) found 18/784 failures, all with 4,800-frame packets. [150884696005](https://github.com/imraghavojha/lightstt/actions/runs/49052523886/job/150884696005) found 72/1,232 failures across 4,800 and 7,680 frames. Reusing storage changed up to 3,858 samples per 32,000, deliberate immediate overwrite changed up to 7,302. Immutable packets passed. A full converter output buffer did not return all borrowed input. Both a bounded drain and retaining excess samples passed 1,232 cases. The three-arm run [150887097960](https://github.com/imraghavojha/lightstt/actions/runs/49053271332/job/150887097960) was red because the old path failed 624/2,688 against an immutable reference. Each fix failed zero. Keep the drain in [d6153594](https://github.com/imraghavojha/lightstt/commit/d61535944baecd7b5cd26626ab71e447c63a0c88) to avoid a second buffer and fail closed on converter errors. [150889867805](https://github.com/imraghavojha/lightstt/actions/runs/49054121133/job/150889867805) requires independently detecting the old corruption *and* exact candidate output, boundaries and levels. This is a converter regression independent of driver continuity.

<details>
<summary>11 revision(s) · 4 failure, 6 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [42970cad](https://github.com/imraghavojha/lightstt/commit/42970cad3d628a09528279e8fb2679de92a0919c) Compare lower-level conversion with every original frame and per-packet meter across 630 cases `convert` | **[lab 48976005353 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48976005353)**<br>[converters · failure](https://github.com/imraghavojha/lightstt/actions/runs/48976005353/job/150637496471) (116) |
| [d5dacfe2](https://github.com/imraghavojha/lightstt/commit/d5dacfe2bea07c881ff65a3d5990e8d40361151d) Require successful layout installation and compare 2340 exact conversions per mode plus virtual input CPU `convert-layout` `convert-live` | **[lab 48976533364 · success](https://github.com/imraghavojha/lightstt/actions/runs/48976533364)**<br>[live-conversion · success](https://github.com/imraghavojha/lightstt/actions/runs/48976533364/job/150639175757) (17)<br>[accurate-conversion · success](https://github.com/imraghavojha/lightstt/actions/runs/48976533364/job/150639176091) (158) |
| [6d67138e](https://github.com/imraghavojha/lightstt/commit/6d67138e77a18aede03b62d58fd77e0ec8cda82a) Verify resampling directly from unaligned packet offsets across 3744 combinations `planar` | **[lab 48981373567 · success](https://github.com/imraghavojha/lightstt/actions/runs/48981373567)**<br>[planar · success](https://github.com/imraghavojha/lightstt/actions/runs/48981373567/job/150654804679) (158) |
| [0895c98e](https://github.com/imraghavojha/lightstt/commit/0895c98eed253a24b4cbe7c5c5d4e8bf806a6170) Compare full planar packet reads with aligned scratch copies and verify every live VM output sample `live-planar` | **[lab 48981940707 · success](https://github.com/imraghavojha/lightstt/actions/runs/48981940707)**<br>[live-planar · success](https://github.com/imraghavojha/lightstt/actions/runs/48981940707/job/150656603036) (17) |
| [0d38cd30](https://github.com/imraghavojha/lightstt/commit/0d38cd30987817b2c2293d417344ca9794a51959) Align converter study with integrated routing and storage code | No separate hosted run |
| [4e23ef4e](https://github.com/imraghavojha/lightstt/commit/4e23ef4e172d9821bb0f08be27f9e0118884d537) Observe delay, duration and all marker positions across irregular packet schedules and silence `audio-drain` | **[lab 49052214530 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49052214530)**<br>[audio-drain · failure](https://github.com/imraghavojha/lightstt/actions/runs/49052214530/job/150883707866) (33) |
| [f5f4bd8a](https://github.com/imraghavojha/lightstt/commit/f5f4bd8a2464c55d268c3a9e208de3126f4e9576) Distinguish immutable converter input from immediately reused and poisoned packets `audio-drain` | **[lab 49052523886 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49052523886)**<br>[audio-drain · failure](https://github.com/imraghavojha/lightstt/actions/runs/49052523886/job/150884696005) (159) |
| [d6153594](https://github.com/imraghavojha/lightstt/commit/d61535944baecd7b5cd26626ab71e447c63a0c88) Require an explicit return of each borrowed input packet and drain all available converter output `audio-drain` | **[lab 49052672944 · success](https://github.com/imraghavojha/lightstt/actions/runs/49052672944)**<br>[audio-drain · success](https://github.com/imraghavojha/lightstt/actions/runs/49052672944/job/150885179664) (15) |
| [64f3ef11](https://github.com/imraghavojha/lightstt/commit/64f3ef11d8a87f69401254a093fc20f20f151b9e) Keep excess input stable until the next converter pull and compare with fully immutable production reference `audio-drain` | **[lab 49052865459 · success](https://github.com/imraghavojha/lightstt/actions/runs/49052865459)**<br>[audio-drain · success](https://github.com/imraghavojha/lightstt/actions/runs/49052865459/job/150885787833) (15) |
| [917ccaa2](https://github.com/imraghavojha/lightstt/commit/917ccaa203695faae6eef5dae722688c566e3752) Require converters to ignore immediately overwritten 4800 and 7680 frame packets in native app tests | No separate hosted run |
| [3a80695f](https://github.com/imraghavojha/lightstt/commit/3a80695fee5b7b2c6505de083bb8e1c46dbe269e) Measure CPU and verify all sample bits, frame boundaries and level values against the immutable stream `audio-drain` | **[lab 49053271332 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49053271332)**<br>[audio-drain · failure](https://github.com/imraghavojha/lightstt/actions/runs/49053271332/job/150887097960) (265) |

</details>

## bulk

`cloud/lightstt-bulk-dec12` · last hosted branch tip [7eb9f3e5](https://github.com/imraghavojha/lightstt/commit/7eb9f3e56232fcec56a7d7223be88689ff55f836)

**Try fewer calls.** [150743069705](https://github.com/imraghavojha/lightstt/actions/runs/49008921453/job/150743069705) compared grouped conversion to individual hardware callbacks. Although all 968 final lengths agreed, 269 cases changed the intermediate lengths, seven differed in sample bits and one in meter output. Reject coalescing at the converter. Batching work on the queue must retain every packet boundary.

<details>
<summary>1 revision(s) · 1 failure</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [7eb9f3e5](https://github.com/imraghavojha/lightstt/commit/7eb9f3e56232fcec56a7d7223be88689ff55f836) Require bitwise PCM parity and synchronous meter boundaries across 968 resampling trials `bulk` | **[lab 49008921453 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49008921453)**<br>[bulk-resampling · failure](https://github.com/imraghavojha/lightstt/actions/runs/49008921453/job/150743069705) (243) |

</details>

## zero

`cloud/lightstt-zero-dec12` · last hosted branch tip [830a3063](https://github.com/imraghavojha/lightstt/commit/830a3063303623ba560648da51cb8f3b15be2a56) · local tip [`f16df366` local](../archive/local-trees.json)

**Avoid touching known zero pages.** [150758204552](https://github.com/imraghavojha/lightstt/actions/runs/49013536341/job/150758204552) lowered footprint through Stop for a generated hour of silence from 221.3 to 1.5 MiB and CPU from 74 to 16 ms. Reading every byte afterward made cumulative CPU 99 vs 97 ms. [150770835117](https://github.com/imraghavojha/lightstt/actions/runs/49017450406/job/150770835117) alternated zero regions and signal, 221.31 to 111.55 MiB. For signal every 25 packets, cumulative CPU increased from 40.09 to 47.74 ms. Keep only the exact positive-zero fast path on fresh pages. It neither edits signed zeroes nor removes silence.

**Keep one converter lifetime per stream.** After a failed extraction, [150787097757](https://github.com/imraghavojha/lightstt/actions/runs/49022456216/job/150787097757) checked all 2,340 cases. Across 28 accelerated minutes the sum of median CPU across six orders fell from 820.75 to 812.84 ms with lazy setup and 781.15 with a reused input block. [150781485885](https://github.com/imraghavojha/lightstt/actions/runs/49020732661/job/150781485885) measured live CPU 431 to 425 ms/min, IRQ wakes 435 to 440, package wakes 217 to 284. The empty-stream control [150786552257](https://github.com/imraghavojha/lightstt/actions/runs/49022291646/job/150786552257) accepted 15/15 late packets. Moving seal before the emptiness check rejected all 15.

**Reduce scratch space.** Reuse the consumed packet prefix and use overlapping-safe moves. [150791756568](https://github.com/imraghavojha/lightstt/actions/runs/49023901709/job/150791756568) improved 44/48 classes, 3.209 to 2.977 ms per accelerated minute. [150794015733](https://github.com/imraghavojha/lightstt/actions/runs/49024589090/job/150794015733) saw a small 464 to 460 ms/min live reduction, 11.49 to 11.40 MiB footprint, and a wake increase. [150794016048](https://github.com/imraghavojha/lightstt/actions/runs/49024589090/job/150794016048) matched all 120 captured inputs to replay and detected bit changes, yet logged a 548-frame clock gap at 44.1 kHz with damaged signal. Preserve the strict continuity failure. Neither local memory parity nor bounded moves prove the source delivered a continuous stream.

<details>
<summary>14 revision(s) · 3 failure, 13 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [15f7559e](https://github.com/imraghavojha/lightstt/commit/15f7559ee19c375831fd2c612001fec4a9e833fc) Measure exact digital silence and the cost of reading a long silent prefix at Stop | No separate hosted run |
| [af6360dd](https://github.com/imraghavojha/lightstt/commit/af6360dd8dd2a701c257c657e9109dc1cbb10fb6) Recheck the first real sample at seal to avoid a silent-prefix scan on the UI thread `silence-cost` `live-cost` | **[lab 49013536341 · success](https://github.com/imraghavojha/lightstt/actions/runs/49013536341)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49013536341/job/150758204307) (17)<br>[positive-zeros · success](https://github.com/imraghavojha/lightstt/actions/runs/49013536341/job/150758204552) (74) |
| [d7c6b2bf](https://github.com/imraghavojha/lightstt/commit/d7c6b2bfb02ed03e1197f314382d9c334f98377e) Measure sparse gaps between real sample blocks through capture and the last byte read `silence-cost` | **[lab 49017094760 · success](https://github.com/imraghavojha/lightstt/actions/runs/49017094760)**<br>[positive-zeros · success](https://github.com/imraghavojha/lightstt/actions/runs/49017094760/job/150769676751) (146) |
| [6f90a648](https://github.com/imraghavojha/lightstt/commit/6f90a64895e77548064a03d84c7a24265f9afe4a) Sample retained sparse audio after a full byte check across twelve reversed pairs `silence-cost` | **[lab 49017450406 · success](https://github.com/imraghavojha/lightstt/actions/runs/49017450406)**<br>[positive-zeros · success](https://github.com/imraghavojha/lightstt/actions/runs/49017450406/job/150770835117) (434) |
| [78bcdccc](https://github.com/imraghavojha/lightstt/commit/78bcdccc1c7480127cb018ff958e68aa12673e2e) Measure stream creation and avoid constructing an unused mono converter on 16 kHz routes `canonical` | **[lab 49018498864 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49018498864)**<br>[canonical · failure · sed error](https://github.com/imraghavojha/lightstt/actions/runs/49018498864/job/150774226408) |
| [a5689f5c](https://github.com/imraghavojha/lightstt/commit/a5689f5cbc982d8b3d17ad7c8ba2f53a77d85605) Generate the reference stream with a portable class extraction `canonical` | **[lab 49019342791 · success](https://github.com/imraghavojha/lightstt/actions/runs/49019342791)**<br>[canonical · success](https://github.com/imraghavojha/lightstt/actions/runs/49019342791/job/150776977574) (239) |
| [ee201384](https://github.com/imraghavojha/lightstt/commit/ee2013847396c996f510f99f5da561e139ff4e78) Compare three converter lifetimes with full sample parity and rotated one-minute packet costs `canonical` | **[lab 49019889660 · success](https://github.com/imraghavojha/lightstt/actions/runs/49019889660)**<br>[canonical · success](https://github.com/imraghavojha/lightstt/actions/runs/49019889660/job/150778727485) (743) |
| [972f8e98](https://github.com/imraghavojha/lightstt/commit/972f8e987272a3cb3ea3a22671afd1e31dbf0d0a) Measure a reused AVAudioConverter input closure with alternating reference streams `canonical` | **[lab 49020451272 · success](https://github.com/imraghavojha/lightstt/actions/runs/49020451272)**<br>[canonical · success](https://github.com/imraghavojha/lightstt/actions/runs/49020451272/job/150780574995) (743) |
| [cfef3168](https://github.com/imraghavojha/lightstt/commit/cfef3168643402e18afcc99b06b16fbad7aca3c7) Check full silent hosted capture and multiple changing input profiles with bounded converter scratch `live-cost` `profile` | **[lab 49020732661 · success](https://github.com/imraghavojha/lightstt/actions/runs/49020732661)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49020732661/job/150781485885) (17)<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/49020732661/job/150781486376) (73) |
| [307b60cc](https://github.com/imraghavojha/lightstt/commit/307b60cca490724af4894608369634322cc92a0c) Prove that finishing an empty take closes the stream against late HAL callbacks `canonical` | **[lab 49022291646 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49022291646)**<br>[canonical · failure](https://github.com/imraghavojha/lightstt/actions/runs/49022291646/job/150786552257) (240) |
| [17a68f4d](https://github.com/imraghavojha/lightstt/commit/17a68f4da5fc3e875589f33dffa2ae29d4dc5b9f) Close capture even when Stop beats packet one and retire converter resources at drain `canonical` | **[lab 49022456216 · success](https://github.com/imraghavojha/lightstt/actions/runs/49022456216)**<br>[canonical · success](https://github.com/imraghavojha/lightstt/actions/runs/49022456216/job/150787097757) (744) |
| [d47761dd](https://github.com/imraghavojha/lightstt/commit/d47761ddbdc5c92dad6c4d3058a001176993bbf4) Use the consumed packet prefix instead of allocating and copying through a second scratch buffer `packed` | **[lab 49023901709 · success](https://github.com/imraghavojha/lightstt/actions/runs/49023901709)**<br>[packets · success](https://github.com/imraghavojha/lightstt/actions/runs/49023901709/job/150791756568) (111) |
| [830a3063](https://github.com/imraghavojha/lightstt/commit/830a3063303623ba560648da51cb8f3b15be2a56) Check in-place packet movement against physical callback sizes, raw source and silent whole-app CPU `profile` `raw-continuity` `live-cost` | **[lab 49024589090 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49024589090)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49024589090/job/150794015733) (17)<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/49024589090/job/150794015922) (73)<br>[raw-continuity · failure · assertion check.py:321](https://github.com/imraghavojha/lightstt/actions/runs/49024589090/job/150794016048) (324) |
| [`f16df366` local](../archive/local-trees.json) Check plane bit patterns, overlapping copies, slot reuse and failed render tails | No separate hosted run |

</details>

## dual

`cloud/lightstt-dual-dec12` · last hosted branch tip [46bd1e69](https://github.com/imraghavojha/lightstt/commit/46bd1e69b2505ef913ad05bf7127c3f10d461215)

**Use the cheaper callback only when its layout and active route are verifiable.** Test rejection of unsupported formats, forced startup failure, a concurrent consumer, stereo deinterleaving and return to AUHAL. [150697993496](https://github.com/imraghavojha/lightstt/actions/runs/48995005782/job/150697993496) failed the 44.1 kHz fallback tone with 55,296 source and 20,062 converted frames. [150702033169](https://github.com/imraghavojha/lightstt/actions/runs/48996248204/job/150702033169) failed a direct 48 kHz tone with 51,712 and 17,237 frames. Both showed timestamp jumps. At the second revision, profiles, eight speech receipts, block equivalence and eight half-minute block captures passed. The latter showed four gaps across old and new arms. Retain the restricted direct path, the fallback and separate checks for identity, counts and changes in time. Follow-up source comparisons below test whether the code changed samples it actually received.

<details>
<summary>2 revision(s) · 2 failure, 7 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [c48e5627](https://github.com/imraghavojha/lightstt/commit/c48e5627d40d94d442ca1c1ab3e733b15cf63ddf) Probe direct input on simple hardware layouts, verify fallback, buffer boundaries and native timing `fallback` `hal` `stall` `live-cost` | **[lab 48995005782 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48995005782)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48995005782/job/150697992730) (180)<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/48995005782/job/150697993090) (10)<br>[direct-fallback · failure · assertion check.py:195](https://github.com/imraghavojha/lightstt/actions/runs/48995005782/job/150697993496) (83)<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48995005782/job/150697993523) (17) |
| [46bd1e69](https://github.com/imraghavojha/lightstt/commit/46bd1e69b2505ef913ad05bf7127c3f10d461215) Prove fallback opens with a separate consumer and measure device callback and converter independently `fallback` `profile` `virtual-speech` `blocks` | **[lab 48996248204 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48996248204)**<br>[direct-fallback · failure · assertion check.py:197](https://github.com/imraghavojha/lightstt/actions/runs/48996248204/job/150702033169) (42)<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/48996248204/job/150702033377) (73)<br>[block-equivalence · success](https://github.com/imraghavojha/lightstt/actions/runs/48996248204/job/150702033393) (63)<br>[virtual-speech · success](https://github.com/imraghavojha/lightstt/actions/runs/48996248204/job/150702033536) (20)<br>[block-capture · success](https://github.com/imraghavojha/lightstt/actions/runs/48996248204/job/150702033702) (43) |

</details>

## callback

`cloud/lightstt-callback-dec12` · last hosted branch tip [31a140fe](https://github.com/imraghavojha/lightstt/commit/31a140fed6e5650056546ad4263c7b1e9b850aa3)

**Bind the direct connection to the registered input stream.** The first probe omitted fields of the imported usage structure and did not compile. With one allocated stream, [150691765226](https://github.com/imraghavojha/lightstt/actions/runs/48993043973/job/150691765226) and [150691765406](https://github.com/imraghavojha/lightstt/actions/runs/48993043973/job/150691765406) passed 40 and 36 signals. Mean start fell from 44.45 to 27.30 ms and active CPU from 417 to 367 ms in the shutdown trial. Stop fell from 63.23 to 4.43 ms against a control also lacking the early seal, so do not attribute that whole change to registration.

**Challenge the block cost again on the integrated app.** The initial comparison was cancelled before usable results. With matching shutdown [150880507961](https://github.com/imraghavojha/lightstt/actions/runs/49051219865/job/150880507961) compared four silent minutes per arm. Replacing the block with a C function increased CPU from 421 to 441 ms/min, IRQ wakes from 403 to 441 and package wakes from 270 to 335. Keep the block, which also simplifies lifetime if detach fails.

<details>
<summary>5 revision(s) · 1 cancelled, 2 failure, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [4564021a](https://github.com/imraghavojha/lightstt/commit/4564021ae9f072e3b34aa63478478c3701e47323) Probe input-only AudioDevice IOProc stream usage and float delivery across six virtual devices `shutdown` `virtual-signals` | **[lab 48992180254 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48992180254)**<br>[shutdown · failure · compiler HALInput.swift:76](https://github.com/imraghavojha/lightstt/actions/runs/48992180254/job/150689042556)<br>[virtual-fixture · failure · compiler HALInput.swift:76](https://github.com/imraghavojha/lightstt/actions/runs/48992180254/job/150689042944) |
| [8614d3bc](https://github.com/imraghavojha/lightstt/commit/8614d3bcec79ebc5cd4bc2f0afd65daf352239e2) Query a single input stream with a preallocated usage slot `shutdown` `virtual-signals` | **[lab 48993043973 · success](https://github.com/imraghavojha/lightstt/actions/runs/48993043973)**<br>[virtual-fixture · success](https://github.com/imraghavojha/lightstt/actions/runs/48993043973/job/150691765226) (41)<br>[shutdown · success](https://github.com/imraghavojha/lightstt/actions/runs/48993043973/job/150691765406) (110) |
| [e2ae2ca9](https://github.com/imraghavojha/lightstt/commit/e2ae2ca9f62adecce864ddde28a4a8161abf7f58) Align IOProc comparison with verified and sealed capture | No separate hosted run |
| [400fa7aa](https://github.com/imraghavojha/lightstt/commit/400fa7aabd878d822a21263dd94cd8a72d2b290f) Compare C vs block registration through eight minutes of verified direct input-only capture `io-client` | **[lab 49051175304 · cancelled](https://github.com/imraghavojha/lightstt/actions/runs/49051175304)**<br>[live-cost · cancelled](https://github.com/imraghavojha/lightstt/actions/runs/49051175304/job/150880364162) |
| [31a140fe](https://github.com/imraghavojha/lightstt/commit/31a140fed6e5650056546ad4263c7b1e9b850aa3) Match app shutdown in both registration variants `io-client` | **[lab 49051219865 · success](https://github.com/imraghavojha/lightstt/actions/runs/49051219865)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49051219865/job/150880507961) (17) |

</details>

## iofloor

`cloud/lightstt-iofloor-dec12` · last hosted branch tip [672e571d](https://github.com/imraghavojha/lightstt/commit/672e571db9af24dd49fe4506ab7162fb6df3a432)

**Ask how much of live CPU and discontinuity comes from outside the app.** [150717978808](https://github.com/imraghavojha/lightstt/actions/runs/49001158844/job/150717978808) ran ten 40 s trials, three minimal C, three complete app and four paired. A client without conversion, copies, UI or logging used 61–85 ms CPU/min compared with 558–647 in the app. Even the control jumped 844 frames. Two app jumps totaling 1,668 agreed with its own host time but did not coincide with that control jump. [150728179994](https://github.com/imraghavojha/lightstt/actions/runs/49004322117/job/150728179994) found one 4,320-frame event common to both within 0.083 ms. These results establish a VM contribution, not the cause of every gap.

Testing C registration on this earlier build lowered mean CPU from 559 to 538 ms/min but increased wakes and [150728179732](https://github.com/imraghavojha/lightstt/actions/runs/49004322117/job/150728179732) passed only 119/120 strict signatures. A later recheck on the complete app reversed the CPU change. Reject the replacement.

<details>
<summary>2 revision(s) · 1 failure, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [63585a50](https://github.com/imraghavojha/lightstt/commit/63585a501658397f9e92934aaa82331add63a40c) Separate the minimum cost of HAL callback delivery from app work and compare two independent hardware clocks `io-floor` | **[lab 49001158844 · success](https://github.com/imraghavojha/lightstt/actions/runs/49001158844)**<br>[io-floor · success](https://github.com/imraghavojha/lightstt/actions/runs/49001158844/job/150717978808) (44) |
| [672e571d](https://github.com/imraghavojha/lightstt/commit/672e571db9af24dd49fe4506ab7162fb6df3a432) Measure the native function callback and instrument simultaneous clock discontinuities `live-cost` `io-floor` `fallback` | **[lab 49004322117 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49004322117)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/49004322117/job/150728179473) (17)<br>[direct-fallback · failure · assertion check.py:227](https://github.com/imraghavojha/lightstt/actions/runs/49004322117/job/150728179732) (204)<br>[io-floor · success](https://github.com/imraghavojha/lightstt/actions/runs/49004322117/job/150728179994) (45) |

</details>

## seal

`cloud/lightstt-seal-dec12` · last hosted branch tip [56296c91](https://github.com/imraghavojha/lightstt/commit/56296c91e8ceff84ca566055799ffd717b76ccc5)

**Remove blocking driver shutdown from the visible stop path.** Seal the stream, sample the selected active unit and take ownership of the queued work before teardown. The first attempt failed one trial signature and the cancellation profile. Add rendered-frame and signal counts, await completions with a running main event loop and measure gaps. [150691239285](https://github.com/imraghavojha/lightstt/actions/runs/48992878967/job/150691239285) found 31/36 device matches on main yet zero frames. Both working AUHAL arms delivered 36/36 signatures without clock gaps, and p95 stop fell from 175.7 to 1.09 ms. [150691239522](https://github.com/imraghavojha/lightstt/actions/runs/48992878967/job/150691239522) verified eight virtual speech cases and two cancels. Keep the split. A route readback alone does not establish that any samples arrived.

<details>
<summary>3 revision(s) · 2 failure, 5 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [dcf834da](https://github.com/imraghavojha/lightstt/commit/dcf834dae96d948ba975803c3e6c35947c7f09e8) Sample the selected Audio Unit before stopping it and time all six generated signals `shutdown` `profile` `stall` | **[lab 48990627338 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48990627338)**<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/48990627338/job/150684085517) (10)<br>[shutdown · failure · assertion run.py:89](https://github.com/imraghavojha/lightstt/actions/runs/48990627338/job/150684085726) (110)<br>[virtual-profile · failure · assertion check.py:156](https://github.com/imraghavojha/lightstt/actions/runs/48990627338/job/150684085826) (53) |
| [7aff3346](https://github.com/imraghavojha/lightstt/commit/7aff33469b2a308cf07ac6360df67682675c0ba5) Expose signal and rendered frame counts on interrupted and canceled virtual takes `profile` `virtual-signals` | **[lab 48992006592 · success](https://github.com/imraghavojha/lightstt/actions/runs/48992006592)**<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/48992006592/job/150688486871) (67)<br>[virtual-fixture · success](https://github.com/imraghavojha/lightstt/actions/runs/48992006592/job/150688487200) (41) |
| [56296c91](https://github.com/imraghavojha/lightstt/commit/56296c91e8ceff84ca566055799ffd717b76ccc5) Keep the event loop running, report clock gaps and failed frequency windows `shutdown` `virtual-speech` | **[lab 48992878967 · success](https://github.com/imraghavojha/lightstt/actions/runs/48992878967)**<br>[shutdown · success](https://github.com/imraghavojha/lightstt/actions/runs/48992878967/job/150691239285) (110)<br>[virtual-speech · success](https://github.com/imraghavojha/lightstt/actions/runs/48992878967/job/150691239522) (20) |

</details>

## liveprofile

`cloud/lightstt-liveprofile-dec12` · last hosted branch tip [091b69c3](https://github.com/imraghavojha/lightstt/commit/091b69c30c863076b764ab2eac2cd1a25f9666fc)

**Attribute capture CPU to threads.** [150748153911](https://github.com/imraghavojha/lightstt/actions/runs/49010480793/job/150748153911) tested four minute-long virtual 16 kHz speech takes with 888,231 exact frames and four silent stereo 48 kHz takes. Speech averaged 538.7 ms CPU/min, 284.6 on main, 93.7 in render, 160.4 elsewhere including a 79.0 ms conversion lane. Silence used 429.2, 50.4, 191.5 and 187.2 with 119.3 on that lane. A changing meter and foreground work deserve attention on speech. Do not extrapolate the silent profile to ordinary dictation or add a nested lane to the totals.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [091b69c3](https://github.com/imraghavojha/lightstt/commit/091b69c30c863076b764ab2eac2cd1a25f9666fc) Measure actual callback, consumer and foreground CPU with exact speech and silent microphone receipts `profile-capture` | **[lab 49010480793 · success](https://github.com/imraghavojha/lightstt/actions/runs/49010480793)**<br>[profile-capture · success](https://github.com/imraghavojha/lightstt/actions/runs/49010480793/job/150748153911) (9) |

</details>

## rules

`cloud/lightstt-rules-dec12` · last hosted branch tip [3ee021b4](https://github.com/imraghavojha/lightstt/commit/3ee021b46f66c9d76adcb7fa1b8423e2f41e8c4c)

**Enforce ownership at build time and at runtime.** [150771946957](https://github.com/imraghavojha/lightstt/actions/runs/49017796964/job/150771946957) exercised a SwiftSyntax check for callback calls and private record fields with six deliberate violations. [7fae537c](https://github.com/imraghavojha/lightstt/commit/7fae537c4186178ee39eadbda1a3858aec0d70e6) makes a retained driver reply relinquish its drain recipient even on stall, duplicate reply or cancellation. [150779228419](https://github.com/imraghavojha/lightstt/actions/runs/49020039698/job/150779228419) pairs standalone leak detection, including a deliberately retained cycle, with the runtime tests under the thread sanitizer. Keep these focused guards. Source parsing alone cannot prove prompt release.

**Stream exact optional edits.** In [150783582943](https://github.com/imraghavojha/lightstt/actions/runs/49021381782/job/150783582943) a second process compared PCM for trim and normalization. At 3,600 seconds with normalization, writer peak fell from 441.21 to 221.61 MiB, reader peak stayed at 221.34 MiB and writer CPU fell from 200.72 to 194.50 ms. Trim alone at one minute increased CPU from 1.27 to 1.66 ms. Interleaving independent reductions without changing summation order in [150788524177](https://github.com/imraghavojha/lightstt/actions/runs/49022904921/job/150788524177) cut combined time at 900 s from 22.55 to 7.67 ms, waveform 15.18 to 3.92, normalization 18.17 to 8.01. Three-second normalization rose from 0.072 to 0.075 ms. Retain the bounded conversion and verify exact arithmetic across platforms.

<details>
<summary>5 revision(s) · 4 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [7dcc2c11](https://github.com/imraghavojha/lightstt/commit/7dcc2c11c968fc5083b0b93a6c2ef625c7805119) Parse Swift callback call sites and private report fields with injected faults `source-rules` | **[lab 49017796964 · success](https://github.com/imraghavojha/lightstt/actions/runs/49017796964)**<br>[source-rules · success](https://github.com/imraghavojha/lightstt/actions/runs/49017796964/job/150771946957) (1) |
| [7fae537c](https://github.com/imraghavojha/lightstt/commit/7fae537c4186178ee39eadbda1a3858aec0d70e6) Release the drain recipient even when a driver retains, repeats or stalls its reply | No separate hosted run |
| [0db5563f](https://github.com/imraghavojha/lightstt/commit/0db5563f5148d07a4a0fa47de7ddac07848c0fa0) Run unsuppressed standalone Linux leak detection, a reference-cycle control and full runtime thread checks `memory-checks` | **[lab 49020039698 · success](https://github.com/imraghavojha/lightstt/actions/runs/49020039698)**<br>[sanitizer · success](https://github.com/imraghavojha/lightstt/actions/runs/49020039698/job/150779228419) |
| [4bfefda4](https://github.com/imraghavojha/lightstt/commit/4bfefda431df41c64f5a0524a3556f8984d6287a) Stream optional audio edits through a bounded exchange buffer and check fidelity in a second process `filters` | **[lab 49021381782 · success](https://github.com/imraghavojha/lightstt/actions/runs/49021381782)**<br>[filtered-output · success](https://github.com/imraghavojha/lightstt/actions/runs/49021381782/job/150783582943) (65) |
| [3ee021b4](https://github.com/imraghavojha/lightstt/commit/3ee021b46f66c9d76adcb7fa1b8423e2f41e8c4c) Interleave independent reductions without changing Float addition order for any audio window `ordered-powers` | **[lab 49022904921 · success](https://github.com/imraghavojha/lightstt/actions/runs/49022904921)**<br>[processing · success](https://github.com/imraghavojha/lightstt/actions/runs/49022904921/job/150788524177) (77) |

</details>

## handoff

`cloud/lightstt-handoff-dec12` · last hosted branch tip [33c97ef3](https://github.com/imraghavojha/lightstt/commit/33c97ef3872ebd56fc44965f33b45a0a634739fe)

**Tolerate a connected device still publishing its input.** [150686422443](https://github.com/imraghavojha/lightstt/actions/runs/48991357734/job/150686422443) lost all four starts when the pin stayed present but the stream took 670–850 ms. Wait only for that same pending route, expire it and invalidate old attempts. [150688449540](https://github.com/imraghavojha/lightstt/actions/runs/48991994211/job/150688449540) completed four of four starts in roughly 920–1,020 ms plus two cancels, six profile swaps and four interruptions with recovery. [150688449226](https://github.com/imraghavojha/lightstt/actions/runs/48991994211/job/150688449226) passed the full HAL trial. A virtual profile change approximates part of a headset transition, without exercising Bluetooth pairing or a physical radio.

<details>
<summary>3 revision(s) · 1 failure, 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [69394453](https://github.com/imraghavojha/lightstt/commit/693944531d1d34a809f8cfe906bcf964ce51577d) Require a still-attached pinned microphone to finish publishing its stream during Start `profile` | **[lab 48991357734 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48991357734)**<br>[virtual-profile · failure · assertion check.py:156](https://github.com/imraghavojha/lightstt/actions/runs/48991357734/job/150686422443) (61) |
| [63ba2864](https://github.com/imraghavojha/lightstt/commit/63ba2864f8ccf3e3798eb8dfae6540b56316e19f) Follow a pending pinned input stream until readiness or bounded expiry, retiring old retries | No separate hosted run |
| [33c97ef3](https://github.com/imraghavojha/lightstt/commit/33c97ef3872ebd56fc44965f33b45a0a634739fe) Keep numeric callback, signal and panel evidence for every interruption and cancel `profile` `hal` | **[lab 48991994211 · success](https://github.com/imraghavojha/lightstt/actions/runs/48991994211)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48991994211/job/150688449226) (180)<br>[virtual-profile · success](https://github.com/imraghavojha/lightstt/actions/runs/48991994211/job/150688449540) (73) |

</details>

## timeline

`cloud/lightstt-timeline-dec12` · last hosted branch tip [569066be](https://github.com/imraghavojha/lightstt/commit/569066be03edd5487a5eab851d71654416fc4fdc)

**Account for stops and discontinuities on both paths.** [150714225417](https://github.com/imraghavojha/lightstt/actions/runs/49000013570/job/150714225417) passed 119/120 tone cases, including 40 after forced startup rejection. The failed 44.1 kHz fallback showed a clock jump. [150714225808](https://github.com/imraghavojha/lightstt/actions/runs/49000013570/job/150714225808) exercised 720 real virtual-input takes across about 65 minutes with one V3 helper. It observed 576 exact inferred deliveries, 144 cancels and no clock faults on delivered takes. Warm stop-to-display p50/p95 were 410/1,217 ms, inference 387/1,150 and outside inference 21/69. The single cold stop took 5,644 ms. App footprint rose from 12.63 to 14.31 MiB as history filled. Later long runs did find gaps. Preserve both outcomes.

<details>
<summary>2 revision(s) · 1 failure, 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [7112e24f](https://github.com/imraghavojha/lightstt/commit/7112e24f2df0fb7705a29128bbda10b1e815b69f) Exercise the two capture paths across real shortcut, fault and rollover tests | No separate hosted run |
| [569066be](https://github.com/imraghavojha/lightstt/commit/569066be03edd5487a5eab851d71654416fc4fdc) Correlate input-driver delivery counts, timestamp discontinuities and the first differing frame on failure `virtual-soak` `fallback` | **[lab 49000013570 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49000013570)**<br>[direct-fallback · failure · assertion check.py:227](https://github.com/imraghavojha/lightstt/actions/runs/49000013570/job/150714225417) (204)<br>[virtual-soak · success](https://github.com/imraghavojha/lightstt/actions/runs/49000013570/job/150714225808) (1442) |

</details>

## stamp

`cloud/lightstt-stamp-dec12` · local working branch · local tip [`a774877c` local](../archive/local-trees.json)

**Separate a sample counter jump from time actually elapsed.** Compare host and sample clocks and export only duration bands. This local revision fed [7b46a52c](https://github.com/imraghavojha/lightstt/commit/7b46a52c8fe87bc4ad0ee25cd93fc652140620e7) and its runtime and native checks. Hardware can omit time while every callback that arrived was handled correctly. A clock gap remains an incident even when the delivered frame counts agree.

<details>
<summary>1 revision(s) · no independent hosted run</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [`a774877c` local](../archive/local-trees.json) Corroborate sample-clock gaps with hardware host time and export only duration bands | No separate hosted run |

</details>

## quarantine

`cloud/lightstt-quarantine-dec12` · local working branch · local tip [`f62eacba` local](../archive/local-trees.json)

**Make a timed-out writer terminal.** A Linux reproducer with a 3 ms drain deadline showed a late render publishing after Stop and accepting another packet. Retire that writer and leave the failed take terminal. The local `q-red` and `q-green` runs bracket the fix. All 59 runtime checks passed afterward. [98edc1b7](https://github.com/imraghavojha/lightstt/commit/98edc1b73d348d87b726a910f1a6180ef8445c7b) carried the change to [150682978280](https://github.com/imraghavojha/lightstt/actions/runs/48990278389/job/150682978280) and [150682978577](https://github.com/imraghavojha/lightstt/actions/runs/48990278389/job/150682978577).

<details>
<summary>1 revision(s) · no independent hosted run</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [`f62eacba` local](../archive/local-trees.json) Quarantine a stalled render after Stop and keep the timeout terminal | No separate hosted run |

</details>

## peer

`cloud/lightstt-peer-dec12` · local working branch · local tip [98edc1b7](https://github.com/imraghavojha/lightstt/commit/98edc1b73d348d87b726a910f1a6180ef8445c7b)

**No independent treatment.** This worktree points at the already tested capture-timeout fix [98edc1b7](https://github.com/imraghavojha/lightstt/commit/98edc1b73d348d87b726a910f1a6180ef8445c7b). There is no additional patch, trial, or performance credit to assign here.

This tip names a tree already listed with its originating experiment. See the commit link above.

## routing

`cloud/lightstt-routing-dec12` · last hosted branch tip [016dfacf](https://github.com/imraghavojha/lightstt/commit/016dfacf85d847ab043123492a37c227197e1c53)

**Verify identity again at Stop.** [150651483295](https://github.com/imraghavojha/lightstt/actions/runs/48980345127/job/150651483295) changed the UID after listener registration but before its callback. The app reported silence. Recheck on the serial capture queue even when a listener is registered. [150653476210](https://github.com/imraghavojha/lightstt/actions/runs/48980963500/job/150653476210) covered 144 virtual cases, six aggregate destructions, four observer refusals and three late-change races. Stalls were tested separately.

**Stop retaining one listener per take.** Even a successful removal call left bridged Swift closures alive. [150847474633](https://github.com/imraghavojha/lightstt/actions/runs/49041108339/job/150847474633) and [150847474687](https://github.com/imraghavojha/lightstt/actions/runs/49041108339/job/150847474687) tested optimized and debug clients on macOS 26 and 15. The native owner submitted the identical copied block, queue, property and device both times. Each OS released all 2,000 tokens and retained 1,000/1,000 when deliberately omitting unsubscribe. Across 1,000 inventory reads, 1,000 direct, 1,000 forced AUHAL and 1,000 app captures [150832616494](https://github.com/imraghavojha/lightstt/actions/runs/49036533484/job/150832616494) to [150846898140](https://github.com/imraghavojha/lightstt/actions/runs/49040930229/job/150846898140) reduced final physical footprint 26.10 to 15.81 MiB, peak 26.24 to 15.97 and RSS 59.00 to 48.19. Those runs used separate hosts and no model. [150858859498](https://github.com/imraghavojha/lightstt/actions/runs/49044614504/job/150858859498) then measured 12.64 MiB at 1,000 cycles, 12.67 at 6,000 and 12.55 after 30 s. The leaks tool still reported 288 blocks, 14,400 bytes. Do not claim zero leaks.

**Test both selectors.** [150857743703](https://github.com/imraghavojha/lightstt/actions/runs/49044276181/job/150857743703) and [150857743969](https://github.com/imraghavojha/lightstt/actions/runs/49044276181/job/150857743969) drove Settings and the in-recording menu through eight choices and 24 actual route checks per job. These silent and signal runs both passed, including cancellation. Later clock failures still matter for audio integrity.

<details>
<summary>10 revision(s) · 1 failure, 13 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [e65742de](https://github.com/imraghavojha/lightstt/commit/e65742de5af0ecf236ea714bfee145bfe7668663) Race a device change against Stop after successful HAL listener registration `hal` | **[lab 48980345127 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48980345127)**<br>[live-audio · failure · assertion routes.py:56](https://github.com/imraghavojha/lightstt/actions/runs/48980345127/job/150651483295) (176) |
| [e48fb9c8](https://github.com/imraghavojha/lightstt/commit/e48fb9c814b491834916cf822c7608554939880c) Check final route identity even while a registered notification is pending `hal` `stall` | **[lab 48980963500 · success](https://github.com/imraghavojha/lightstt/actions/runs/48980963500)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48980963500/job/150653476210) (180)<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/48980963500/job/150653476594) (10) |
| [8260dd7f](https://github.com/imraghavojha/lightstt/commit/8260dd7ffd15190196f67371e5bb17c7336c5574) Start listener lifetime probes from pinned microphone and clipboard checks | No separate hosted run |
| [49c1f57d](https://github.com/imraghavojha/lightstt/commit/49c1f57d24ecb0efd8c4a23dd59803f33808a887) Measure real listener release through native and Swift callback representations after 10000 registrations `listeners` | **[lab 49040094448 · success](https://github.com/imraghavojha/lightstt/actions/runs/49040094448)**<br>[listener-probe · success](https://github.com/imraghavojha/lightstt/actions/runs/49040094448/job/150844167684) (20) |
| [013a5fa2](https://github.com/imraghavojha/lightstt/commit/013a5fa200bc9115e9c4a72dc6f3a0336e639d22) Bind HAL registration and removal to the identical native block and count every drained capture `hal-growth` `hal` | **[lab 49040930229 · success](https://github.com/imraghavojha/lightstt/actions/runs/49040930229)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/49040930229/job/150846897519) (180)<br>[hal-growth · success](https://github.com/imraghavojha/lightstt/actions/runs/49040930229/job/150846898140) (89) |
| [ecda1503](https://github.com/imraghavojha/lightstt/commit/ecda150381bb49fcf41cc2150fd885ed83f5aefb) Check native listener ownership on both macOS releases and inject a missing unsubscribe `listeners` | **[lab 49041108339 · success](https://github.com/imraghavojha/lightstt/actions/runs/49041108339)**<br>[listener-probe (macos-26) · success](https://github.com/imraghavojha/lightstt/actions/runs/49041108339/job/150847474633) (24)<br>[listener-probe (macos-15) · success](https://github.com/imraghavojha/lightstt/actions/runs/49041108339/job/150847474687) (24) |
| [814aa512](https://github.com/imraghavojha/lightstt/commit/814aa512ea88c4312ab415772c06a5682d2e2be1) Require release of 200 pinned and following subscriptions, then exercise disconnects and rejected observers `hal` `stall` `levels` | **[lab 49041730920 · success](https://github.com/imraghavojha/lightstt/actions/runs/49041730920)**<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/49041730920/job/150849503919) (181)<br>[capture-stress · success](https://github.com/imraghavojha/lightstt/actions/runs/49041730920/job/150849504222) (10)<br>[virtual-levels · success](https://github.com/imraghavojha/lightstt/actions/runs/49041730920/job/150849504432) (51) |
| [3f0e7f8f](https://github.com/imraghavojha/lightstt/commit/3f0e7f8f9fe45c17ae37b24cd9f68c799139a440) Prepare the combined input and restoration candidate for simultaneous UI and signal checks | No separate hosted run |
| [894fbfa5](https://github.com/imraghavojha/lightstt/commit/894fbfa540e7579383eb25bce321a0bb2e661657) Drive Settings and menu through eight choices, verify 24 actual routes and independent virtual signal signatures `picker` `picker-signals` | **[lab 49044276181 · success](https://github.com/imraghavojha/lightstt/actions/runs/49044276181)**<br>[settings-picker · success](https://github.com/imraghavojha/lightstt/actions/runs/49044276181/job/150857743703) (318)<br>[picker-signals · success](https://github.com/imraghavojha/lightstt/actions/runs/49044276181/job/150857743969) (342) |
| [016dfacf](https://github.com/imraghavojha/lightstt/commit/016dfacf85d847ab043123492a37c227197e1c53) Track retained blocks on each backend and over 6,000 additional app captures including quiet time `repeat-capture` | **[lab 49044614504 · success](https://github.com/imraghavojha/lightstt/actions/runs/49044614504)**<br>[repeated-capture · success](https://github.com/imraghavojha/lightstt/actions/runs/49044614504/job/150858859498) (172) |

</details>

## rawcheck

`cloud/lightstt-rawcheck-dec12` · last hosted branch tip [1b8f9427](https://github.com/imraghavojha/lightstt/commit/1b8f9427464f58deabc285704119fb08f581964c)

**Compare delivered raw PCM to an independent replay.** [150741110300](https://github.com/imraghavojha/lightstt/actions/runs/49008321776/job/150741110300) checked 8,199 callbacks and 4,197,888 frames over 120 cases. All matched and all 120 one-bit defects were detected. A 560-frame jump coincided with a waveform break. The driver witness initially failed to build after shutdown ownership changed. [150880505925](https://github.com/imraghavojha/lightstt/actions/runs/49051218710/job/150880505925) reran both witnesses, again matching 120/120 and rejecting 120/120 corruptions. Two tones still failed. Driver jumps of 180 and 184 frames coincided with capture jumps of 692 and 696, an additional 512 frames each on the fallback paths. Treat this as an unresolved discontinuity before or at callback delivery and keep the independent failure.

<details>
<summary>4 revision(s) · 2 failure, 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [51fc9dab](https://github.com/imraghavojha/lightstt/commit/51fc9dab1df9cf4a5fb54058bf7ecd3038d83b73) Compare every captured sample against a sealed raw input replay and locate tone discontinuities at the source `raw-continuity` | **[lab 49008321776 · success](https://github.com/imraghavojha/lightstt/actions/runs/49008321776)**<br>[raw-continuity · success](https://github.com/imraghavojha/lightstt/actions/runs/49008321776/job/150741110300) (323) |
| [bd43231c](https://github.com/imraghavojha/lightstt/commit/bd43231c0f807af28833d4caf3e1bb2ff9bec3ad) Align raw capture trial with the shared input owner | No separate hosted run |
| [061d4a2f](https://github.com/imraghavojha/lightstt/commit/061d4a2f97333646ac24cf2e72e3143845eac138) Correlate every timestamp break in virtual microphone trials with the server request before tone generation `raw-continuity` | **[lab 49050879726 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49050879726)**<br>[raw-continuity · failure · compiler AppController.swift:460](https://github.com/imraghavojha/lightstt/actions/runs/49050879726/job/150879408364) |
| [1b8f9427](https://github.com/imraghavojha/lightstt/commit/1b8f9427464f58deabc285704119fb08f581964c) Check driver-side jumps with corrected shutdown ownership `raw-continuity` | **[lab 49051218710 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49051218710)**<br>[raw-continuity · failure · assertion check.py:120](https://github.com/imraghavojha/lightstt/actions/runs/49051218710/job/150880505925) (445) |

</details>

## sustained

`cloud/lightstt-sustained-dec12` · last hosted branch tip [a3978699](https://github.com/imraghavojha/lightstt/commit/a39786991d793c4d31a138be622cd3ae82178b6a)

**Verify a full minute, including leading and trailing silence.** [150739907275](https://github.com/imraghavojha/lightstt/actions/runs/49007952067/job/150739907275) matched 888,231 generated frames in four candidate takes. All four main attempts trapped at the fixture check. Adding counters in [150745662837](https://github.com/imraghavojha/lightstt/actions/runs/49009717730/job/150745662837) showed no main tap frames and two candidate failures out of four without a raw oracle. These fixture signals do not establish an uninstrumented app crash. [150751840665](https://github.com/imraghavojha/lightstt/actions/runs/49011562539/job/150751840665) then captured the original, the actual input callback and the sealed PCM over twelve minutes, six direct and six AUHAL. All matched without gaps. Later packets beyond seal were counted separately. Keep the longer source audit alongside the failing main comparison.

<details>
<summary>3 revision(s) · 2 failure, 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [d860bf03](https://github.com/imraghavojha/lightstt/commit/d860bf03cd498d764c870a73f423b6d3bf6a2b7c) Compare eight minute-long HAL speech sessions against main and verify every generated frame `sustained-input` | **[lab 49007952067 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49007952067)**<br>[sustained-input · failure · assertion live-cost.py:117](https://github.com/imraghavojha/lightstt/actions/runs/49007952067/job/150739907275) (17) |
| [cb66ed8f](https://github.com/imraghavojha/lightstt/commit/cb66ed8f46de63f0f470a91a78fb5c7ca69ee5f5) Record the frame counter and numeric assertion location even when a monitored build aborts `sustained-input` | **[lab 49009717730 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49009717730)**<br>[sustained-input · failure · assertion live-cost.py:128](https://github.com/imraghavojha/lightstt/actions/runs/49009717730/job/150745662837) (25) |
| [a3978699](https://github.com/imraghavojha/lightstt/commit/a39786991d793c4d31a138be622cd3ae82178b6a) Require the original utterance, raw 16 kHz callbacks and sealed PCM all to match over twelve one-minute recordings `source-audit` | **[lab 49011562539 · success](https://github.com/imraghavojha/lightstt/actions/runs/49011562539)**<br>[source-audit · success](https://github.com/imraghavojha/lightstt/actions/runs/49011562539/job/150751840665) (49) |

</details>
