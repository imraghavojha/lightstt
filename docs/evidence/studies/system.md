# App footprint and execution

[Study guide](../README.md) · [Source, job and measurement formats](../archive/README.md) · [Final verification](../../../VERIFICATION.md)

Read the decision first. Each expandable record links the exact revision to its workflow and individual jobs. Numbers in parentheses after results count retained measurement rows, including partial results. A successful negative control may demonstrate a defect. A failure in a reference, fixture or adverse control still appears as a failure.

## native

`cloud/lightstt-native-dec12` · last hosted branch tip [39e9d53c](https://github.com/imraghavojha/lightstt/commit/39e9d53cc30577032ebfefb4a753ef32b243e971)

**Find a realistic native floor.** [150561998949](https://github.com/imraghavojha/lightstt/actions/runs/48952252090/job/150561998949) compared small accessory hosts. Status / post-panel footprint in MiB was 9.017 / 9.955 for Swift, 9.033 / 10.017 for Objective-C and 9.064 / 9.971 for Rust, all with AppKit. SwiftUI hosting reached 11.299 MiB after the panel. Even the incomplete Swift shell used 37.33 → 39.50 MiB RSS. Retain native Swift and use AppKit where presentation lifetime matters. Nothing here justifies a language rewrite. Two idle studies produced different absolute costs. [150572216695](https://github.com/imraghavojha/lightstt/actions/runs/48955440489/job/150572216695) recorded 15–46 ms CPU over 600 s for a bare accessory and 36–42 ms with a status symbol. With 16 concurrent idle processes [150604550628](https://github.com/imraghavojha/lightstt/actions/runs/48965599218/job/150604550628) reported zero for a Foundation control, 49–127 ms for AppKit alone and 96–192 ms with a status item. These illustrate variability, not a universal hardware limit.

The first menu probe missed attributed titles. After selecting by displayed label and entering termination via the run loop, [150564673134](https://github.com/imraghavojha/lightstt/actions/runs/48953087151/job/150564673134) showed that destroying the HUD increased median redisplay 3.72 → 9.55 ms without a useful memory saving. Pressure relief in [150566292236](https://github.com/imraghavojha/lightstt/actions/runs/48953594188/job/150566292236) saved about 0.25 MiB. [150582302964](https://github.com/imraghavojha/lightstt/actions/runs/48958597992/job/150582302964) and [150588993093](https://github.com/imraghavojha/lightstt/actions/runs/48960691531/job/150588993093) compared lazy resources, vector glyphs, layer strategies and cadence. A working animated variant cost 114 → 99 ms per 100 updates, used 12.59 → 11.35 MiB after UI and drew the first popup in 29.33 → 14.11 ms. Reject a cheaper motionless control. Across 200 startup trials [150591560907](https://github.com/imraghavojha/lightstt/actions/runs/48961509436/job/150591560907) found that postponing device inventory left 40/40 opens unready.

The output-activity query in [150569548168](https://github.com/imraghavojha/lightstt/actions/runs/48954612091/job/150569548168) took about 1.19 ms elapsed and 0.42 ms CPU after initialization versus 64.9 and 46.1 for a script. This dry check does not prove pause. The converter studies first exposed an unhandled callback size, then [150594650153](https://github.com/imraghavojha/lightstt/actions/runs/48962483245/job/150594650153) completed 860 comparisons. The earlier path lost 14,078 frames across 150/172 clips. Native device readback in [150596212950](https://github.com/imraghavojha/lightstt/actions/runs/48962972909/job/150596212950) succeeded before eight of twelve starts failed format negotiation. Isolated AUHAL [150596631987](https://github.com/imraghavojha/lightstt/actions/runs/48963102550/job/150596631987) opened 12/12. See the capture and route studies for the adopted fix.

[150592369112](https://github.com/imraghavojha/lightstt/actions/runs/48961765665/job/150592369112) observed all 14 native pastes in three other processes while the app could only confirm 11. [150600450859](https://github.com/imraghavojha/lightstt/actions/runs/48964299702/job/150600450859) checked delayed readback. Hotkey fixtures initially omitted SwiftPM tests, misencoded function flags and used a capturing C callback. [150599177992](https://github.com/imraghavojha/lightstt/actions/runs/48963897485/job/150599177992) finally exercised 45 starts across 12 real full-screen transitions with active-Space and occlusion checks. Exclusive registration required a second instance, verified in 36 controls in [150599628940](https://github.com/imraghavojha/lightstt/actions/runs/48964042583/job/150599628940). Keep these native interactions where the simulator cannot observe the result.

<details>
<summary>24 revision(s) · 10 failure, 16 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [7a418412](https://github.com/imraghavojha/lightstt/commit/7a41841288907980e92ba9c10bf955f9af302700) Measure the same native accessory from Objective-C, Rust and Swift with an additional SwiftUI control `runtimes` | **[lab 48952252090 · success](https://github.com/imraghavojha/lightstt/actions/runs/48952252090)**<br>[runtimes · success](https://github.com/imraghavojha/lightstt/actions/runs/48952252090/job/150561998949) (21) |
| [83c69bd1](https://github.com/imraghavojha/lightstt/commit/83c69bd140f54bc47124871f5d371460e0da3073) Exercise native menu, Settings, shortcut callbacks and popup memory retention in release `ui-cost` | **[lab 48952603118 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48952603118)**<br>[app · failure · assertion screen.py:36](https://github.com/imraghavojha/lightstt/actions/runs/48952603118/job/150563113022) (5) |
| [6d087dff](https://github.com/imraghavojha/lightstt/commit/6d087dff81b0a7c6f1cdfb85da0a76081097e11e) Exercise attributed menu entries by displayed label and schedule termination from the run loop `ui-cost` | **[lab 48953087151 · success](https://github.com/imraghavojha/lightstt/actions/runs/48953087151)**<br>[app · success](https://github.com/imraghavojha/lightstt/actions/runs/48953087151/job/150564673134) (201) |
| [f5f5fccd](https://github.com/imraghavojha/lightstt/commit/f5f5fccd11899b14d15947f591136ea1ac41957c) Separate live allocations from allocator slack and first SwiftUI view costs `ui-cost` | **[lab 48953594188 · success](https://github.com/imraghavojha/lightstt/actions/runs/48953594188)**<br>[app · success](https://github.com/imraghavojha/lightstt/actions/runs/48953594188/job/150566292236) (175) |
| [d1725af2](https://github.com/imraghavojha/lightstt/commit/d1725af22009a5fba21bc56626b23f497b0c7c48) Measure public Core Audio output activity against the script fallback, with no playback `activity-cost` | **[lab 48954612091 · success](https://github.com/imraghavojha/lightstt/actions/runs/48954612091)**<br>[audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48954612091/job/150569548168) (4) |
| [f237e90a](https://github.com/imraghavojha/lightstt/commit/f237e90aa48eb84bbbd60c7d384ec9a070631f2e) Measure the ten-minute idle floor of accessory, status and layered AppKit controls `idle-floor` | **[lab 48955440489 · success](https://github.com/imraghavojha/lightstt/actions/runs/48955440489)**<br>[controls · success](https://github.com/imraghavojha/lightstt/actions/runs/48955440489/job/150572216695) (33) |
| [61c53817](https://github.com/imraghavojha/lightstt/commit/61c53817c21ba33e64f4bbea9fb47d5ebbbdd83f) Compare lazy HUD resources, equivalent vector glyphs and meter property writes `meter-cost` | **[lab 48958597992 · success](https://github.com/imraghavojha/lightstt/actions/runs/48958597992)**<br>[meter · success](https://github.com/imraghavojha/lightstt/actions/runs/48958597992/job/150582302964) (85) |
| [af7c6aa5](https://github.com/imraghavojha/lightstt/commit/af7c6aa5b1f54afdd34fa0b21c563ca3cbb3fb0a) Attribute meter wakeups with isolated host, vector, replication and cadence controls `meter-cost` | **[lab 48960691531 · success](https://github.com/imraghavojha/lightstt/actions/runs/48960691531)**<br>[meter · success](https://github.com/imraghavojha/lightstt/actions/runs/48960691531/job/150588993093) (127) |
| [2a911caf](https://github.com/imraghavojha/lightstt/commit/2a911caf1933e8895da8bf36a744461aa0a9ee19) Profile fresh launches, first popup and device readiness with empty and full libraries `boot-cost` | **[lab 48961509436 · success](https://github.com/imraghavojha/lightstt/actions/runs/48961509436)**<br>[boot · success](https://github.com/imraghavojha/lightstt/actions/runs/48961509436/job/150591560907) (60) |
| [b0fb2309](https://github.com/imraghavojha/lightstt/commit/b0fb230901cad3855ac12ca3cb813f2659d70a02) Verify native paste key events through three separate frontmost fixture apps `live-paste` | **[lab 48961765665 · success](https://github.com/imraghavojha/lightstt/actions/runs/48961765665)**<br>[live-delivery · success](https://github.com/imraghavojha/lightstt/actions/runs/48961765665/job/150592369112) (26) |
| [88d187ad](https://github.com/imraghavojha/lightstt/commit/88d187ad1c36abfbf15c60954713d585ef68c9c9) Check 860 native converter trials including silence, endpoint loss and vector meter cost `stream-cost` | **[lab 48962046590 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962046590)**<br>[streams · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48962046590/job/150593267988) (1) |
| [e2ec44d1](https://github.com/imraghavojha/lightstt/commit/e2ec44d1b15361b94931e89a82665a6d2af5b2a5) Exercise real registered hotkeys, stale releases and panel occlusion across full-screen Spaces `spaces` | **[lab 48962277167 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962277167)**<br>[spaces · failure · incomplete checkout](https://github.com/imraghavojha/lightstt/actions/runs/48962277167/job/150593991211) |
| [e20d0db2](https://github.com/imraghavojha/lightstt/commit/e20d0db20f6e6719d01941810d3d43187d203e84) Preserve converter assertion locations even with optimized Swift traps `stream-cost` | **[lab 48962357301 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962357301)**<br>[streams · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48962357301/job/150594243606) (3) |
| [d07b2eea](https://github.com/imraghavojha/lightstt/commit/d07b2eeac35130f82fa4481bdb7e33271f826db9) Respect large input callbacks and stage all SwiftPM test targets `stream-cost` `spaces` | **[lab 48962483245 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962483245)**<br>[spaces · failure · assertion spaces.py:54](https://github.com/imraghavojha/lightstt/actions/runs/48962483245/job/150594649853) (3)<br>[streams · success](https://github.com/imraghavojha/lightstt/actions/runs/48962483245/job/150594650153) (34) |
| [8ad702ee](https://github.com/imraghavojha/lightstt/commit/8ad702ee6c8a7ec6839a4344e0c244e282c38466) Measure real Core Audio input switching and sample arrival on the preauthorized hosted VM `hal` | **[lab 48962611322 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962611322)**<br>[live-audio · failure · assertion routes.py:43](https://github.com/imraghavojha/lightstt/actions/runs/48962611322/job/150595045728) (16) |
| [311f1664](https://github.com/imraghavojha/lightstt/commit/311f16644436591d1c13a503cfaa91be24c0ae96) Distinguish lost key delivery, activation and Space transitions with independent controls `spaces` | **[lab 48962802742 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962802742)**<br>[spaces · failure · assertion spaces.py:75](https://github.com/imraghavojha/lightstt/actions/runs/48962802742/job/150595659438) (53) |
| [001bd1b1](https://github.com/imraghavojha/lightstt/commit/001bd1b179c92da8660020509d74b842bdcfc35b) Separate Core Audio selection status from readback, tap format, engine and stream interruption `hal` | **[lab 48962972909 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48962972909)**<br>[live-audio · failure · assertion routes.py:62](https://github.com/imraghavojha/lightstt/actions/runs/48962972909/job/150596212950) (104) |
| [dbc31bf7](https://github.com/imraghavojha/lightstt/commit/dbc31bf7afeb1be4f12e0b2cf94175682fc30316) Benchmark isolated input-only AUHAL across both real virtual input devices `auhal` | **[lab 48963102550 · success](https://github.com/imraghavojha/lightstt/actions/runs/48963102550)**<br>[auhal · success](https://github.com/imraghavojha/lightstt/actions/runs/48963102550/job/150596631987) (13) |
| [ab49f505](https://github.com/imraghavojha/lightstt/commit/ab49f5052d1a0f4bde0dbc58d9f013a37649c4e4) Measure Carbon hotkey press and release receipts for function keys, flags and ownership `key-study` | **[lab 48963483083 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48963483083)**<br>[key-controls · failure · compiler Functions.swift:29](https://github.com/imraghavojha/lightstt/actions/runs/48963483083/job/150597867491) |
| [4c113a65](https://github.com/imraghavojha/lightstt/commit/4c113a65919f08962c1248b9f5fd48aa587190b4) Make the synthetic Carbon event handler noncapturing `key-study` | **[lab 48963593373 · success](https://github.com/imraghavojha/lightstt/actions/runs/48963593373)**<br>[key-controls · success](https://github.com/imraghavojha/lightstt/actions/runs/48963593373/job/150598202846) (17) |
| [69a02be8](https://github.com/imraghavojha/lightstt/commit/69a02be837a19d9d65f3dd31f126a9b31f8c69f4) Encode hardware function flags and require all registration controls `spaces` `key-study` | **[lab 48963897485 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48963897485)**<br>[spaces · success](https://github.com/imraghavojha/lightstt/actions/runs/48963897485/job/150599177992) (69)<br>[key-controls · failure](https://github.com/imraghavojha/lightstt/actions/runs/48963897485/job/150599178285) (17) |
| [a11707db](https://github.com/imraghavojha/lightstt/commit/a11707dbf09a48f29aba04627812f1e31488a91b) Isolate exclusive registration in a second application instance `key-study` | **[lab 48964042583 · success](https://github.com/imraghavojha/lightstt/actions/runs/48964042583)**<br>[key-controls · success](https://github.com/imraghavojha/lightstt/actions/runs/48964042583/job/150599628940) (36) |
| [09c1b873](https://github.com/imraghavojha/lightstt/commit/09c1b8736c13805ecc0d06815b963f5bff4f577c) Diagnose delayed vs unavailable paste observations on controlled receiver fields `live-paste` | **[lab 48964299702 · success](https://github.com/imraghavojha/lightstt/actions/runs/48964299702)**<br>[live-delivery · success](https://github.com/imraghavojha/lightstt/actions/runs/48964299702/job/150600450859) (40) |
| [39e9d53c](https://github.com/imraghavojha/lightstt/commit/39e9d53cc30577032ebfefb4a753ef32b243e971) Attribute 600-second idle costs to the run loop, status item and window `idle-system` | **[lab 48965599218 · success](https://github.com/imraghavojha/lightstt/actions/runs/48965599218)**<br>[system-idle · success](https://github.com/imraghavojha/lightstt/actions/runs/48965599218/job/150604550628) (36) |

</details>

## parent

`cloud/lightstt-parent-dec12` · last hosted branch tip [d599f312](https://github.com/imraghavojha/lightstt/commit/d599f312df58d318b59cce98fe10610c62652f28)

**Reject applying the child allocator policy to the parent.** [150749774873](https://github.com/imraghavojha/lightstt/actions/runs/49010941240/job/150749774873) used one fixed child policy, two unchanged parent controls and two parent options over 280 exact V3 insertions. At 28 cold and 42 warm requests per arm the two controls measured 11.53 / 11.35 MiB of app footprint versus 10.03 with space-efficient allocation. RSS stayed near 41 MiB. App CPU per input minute was 872 / 914 → 950 ms. Warm p95 outside inference was 37.36 / 43.64 → 41.51 ms. This offers no dependable responsiveness gain and adds an undocumented setting.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [d599f312](https://github.com/imraghavojha/lightstt/commit/d599f312df58d318b59cce98fe10610c62652f28) Check app-only allocator settings on 280 real V3 insertions with invariant child policy and two controls `app-allocator` | **[lab 49010941240 · success](https://github.com/imraghavojha/lightstt/actions/runs/49010941240)**<br>[app-allocator · success](https://github.com/imraghavojha/lightstt/actions/runs/49010941240/job/150749774873) (436) |

</details>

## launchservices

`cloud/lightstt-launchservices-dec12` · last hosted branch tip [546c3cbe](https://github.com/imraghavojha/lightstt/commit/546c3cbe710c18849415617ba57598228b7e6898)

**Check whether startup savings survive a complete app session.** [150703424980](https://github.com/imraghavojha/lightstt/actions/runs/48996673722/job/150703424980) opened the signed bundle 24 times. [150735925484](https://github.com/imraghavojha/lightstt/actions/runs/49006716298/job/150735925484) and [150810317917](https://github.com/imraghavojha/lightstt/actions/runs/49029643495/job/150810317917) each used 50 launches, 300 cancels and 250 Settings visits with two unchanged controls. The latter reported 10.78 / 10.71 MiB after six cancels, 7.81 with space-efficient allocation, 10.73 with thread caching disabled and 7.90 with both. Corresponding footprints after Settings were 32.35 / 32.37, 22.91, 32.48 and 22.87 MiB.

The Launch Services delivery run [150816549640](https://github.com/imraghavojha/lightstt/actions/runs/49031563502/job/150816549640) failed. In [150822337353](https://github.com/imraghavojha/lightstt/actions/runs/49033358542/job/150822337353) both Accessibility and event-post preflights were false for that launch path and true in the directly launched runner processes. The matched direct comparison showed app footprint 11.46 → 8.41 MiB but CPU 918 → 970 ms per input minute and warm p95 outside inference 28.98 → 35.87 ms. [150834593416](https://github.com/imraghavojha/lightstt/actions/runs/49037144200/job/150834593416) covered 64 more launches. No privacy grants were changed.

The final narrower parent-cache controls [150874533814](https://github.com/imraghavojha/lightstt/actions/runs/49049397166/job/150874533814) and [150874533822](https://github.com/imraghavojha/lightstt/actions/runs/49049397166/job/150874533822) preserved all receipt checks. App footprint after 600 s went 11.61 → 11.36 and 11.44 → 11.39 MiB across the two orders. Combined footprint changed by +0.125 and −0.594 MiB, combined sampled peak by +1.406 and +1.000 MiB. Cold p95 1,208 → 1,387 ms and warm p95 1,126 → 1,174 ms. The uncertainty includes no change. Reject the extra parent policy.

<details>
<summary>9 revision(s) · 1 failure, 7 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [7cb55f64](https://github.com/imraghavojha/lightstt/commit/7cb55f64b2ee1d483b651340da5c428fbe6761b1) Test private bundle allocator hint through Launch Services and signed menu, recording and Settings cycles `launch-services` | **[lab 48996673722 · success](https://github.com/imraghavojha/lightstt/actions/runs/48996673722)**<br>[launch-services · success](https://github.com/imraghavojha/lightstt/actions/runs/48996673722/job/150703424980) (338) |
| [11498d04](https://github.com/imraghavojha/lightstt/commit/11498d04189957e16b7d0af02b0b7424bd3f26c1) Compare cache policies across 50 Launch Services launches, 300 cancels and 250 Settings visits with two controls `launch-services` | **[lab 49006716298 · success](https://github.com/imraghavojha/lightstt/actions/runs/49006716298)**<br>[launch-services · success](https://github.com/imraghavojha/lightstt/actions/runs/49006716298/job/150735925484) (702) |
| [90d3d401](https://github.com/imraghavojha/lightstt/commit/90d3d40149f782921919cc226546d0a9705c8164) Isolate thread caching from large allocation and pressure policies in 50 signed launches `launch-services` | **[lab 49029643495 · success](https://github.com/imraghavojha/lightstt/actions/runs/49029643495)**<br>[launch-services · success](https://github.com/imraghavojha/lightstt/actions/runs/49029643495/job/150810317917) (702) |
| [b49eeadc](https://github.com/imraghavojha/lightstt/commit/b49eeadcbc2ab7c558c89c865577dacd5acf4778) Use the combined release and all receipt checks as both launch controls | No separate hosted run |
| [d1c5852e](https://github.com/imraghavojha/lightstt/commit/d1c5852e404e10801b680d8bd507f0f9bee7245a) Measure the complete AX workload with 48 real Launch Services app starts and verify the allocation policy in both processes `launch-pair` | **[lab 49031563502 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49031563502)**<br>[launch-pair · failure · assertion receiver.py:21](https://github.com/imraghavojha/lightstt/actions/runs/49031563502/job/150816549640) (26) |
| [246820fc](https://github.com/imraghavojha/lightstt/commit/246820fc1182f53628f464e44cafa85c99eed319) Read back Accessibility and event access for both launch paths and run the same signed builds directly with matched parent allocation `direct-pair` | **[lab 49033358542 · success](https://github.com/imraghavojha/lightstt/actions/runs/49033358542)**<br>[direct-pair · success](https://github.com/imraghavojha/lightstt/actions/runs/49033358542/job/150822337353) (307) |
| [75c5c680](https://github.com/imraghavojha/lightstt/commit/75c5c680a847375e1a7e4b260346d230e3a77071) Measure startup and foreground cost of narrower parent allocator choices in 64 signed app launches `launch-services` | **[lab 49037144200 · success](https://github.com/imraghavojha/lightstt/actions/runs/49037144200)**<br>[launch-services · success](https://github.com/imraghavojha/lightstt/actions/runs/49037144200/job/150834593416) (898) |
| [b88b0042](https://github.com/imraghavojha/lightstt/commit/b88b0042bcca83f8f570a3448f749fb73e257d92) Align native launch probe and V3 comparison with 994d1a7 | No separate hosted run |
| [546c3cbe](https://github.com/imraghavojha/lightstt/commit/546c3cbe710c18849415617ba57598228b7e6898) Measure the narrower cache setting across signed launches and the matched two-pass V3 delivery workload `launch-services` `parent-cache` | **[lab 49049397166 · success](https://github.com/imraghavojha/lightstt/actions/runs/49049397166)**<br>[launch-services · success](https://github.com/imraghavojha/lightstt/actions/runs/49049397166/job/150874533814) (450)<br>[parent-cache · success](https://github.com/imraghavojha/lightstt/actions/runs/49049397166/job/150874533822) (608) |

</details>

## startup

`cloud/lightstt-startup-dec12` · last hosted branch tip [2ce758a5](https://github.com/imraghavojha/lightstt/commit/2ce758a5eaf62ebda16b3270beac89308d8a9372)

**Isolate object lifetimes during startup.** [150673744372](https://github.com/imraghavojha/lightstt/actions/runs/48987338907/job/150673744372) compared five lifetime policies in 30 signed launches, each followed by six real silent VirtualMac inputs and cancellations. An extra launch pool saved about 0.1 MiB on average. Its small effect did not warrant additional lifetime branches. Keep capture, warm-up and startup independently observable. Silent VM input exercises opening and frame receipt without testing speech.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [2ce758a5](https://github.com/imraghavojha/lightstt/commit/2ce758a5eaf62ebda16b3270beac89308d8a9372) Compare five object lifetime policies across real silent VirtualMac recordings `startup` | **[lab 48987338907 · success](https://github.com/imraghavojha/lightstt/actions/runs/48987338907)**<br>[cold-start · success](https://github.com/imraghavojha/lightstt/actions/runs/48987338907/job/150673744372) (422) |

</details>

## footprint

`cloud/lightstt-footprint-dec12` · last hosted branch tip [a1a0f5ca](https://github.com/imraghavojha/lightstt/commit/a1a0f5ca153fc451f58ac70820f7aed3ddae315f)

**Screen allocation policies on real app startup.** [150687228229](https://github.com/imraghavojha/lightstt/actions/runs/48991605441/job/150687228229) compared launch pools and memory policy across 192 cancels and Settings visits. A launch pool saved roughly 0.11 MiB after six cancels. [150692444559](https://github.com/imraghavojha/lightstt/actions/runs/48993257071/job/150692444559) tested six policies, 432 opens and 72 Settings launches. Space-efficient allocation reduced footprint after six cancels from 12.24 to 9.22 MiB and after Configuration from 28.17 to 21.50. RSS barely moved. Nano changes were ineffective, and CPU results disagreed. Subsequent matched dictation and Launch Services tests rejected a production parent setting.

<details>
<summary>2 revision(s) · 2 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [f9987a11](https://github.com/imraghavojha/lightstt/commit/f9987a116ac1adb76645f6c05dd3f18d2535fe48) Measure libmalloc space efficiency and launch pool tradeoffs across 192 microphone cancels and Settings visits `allocator` | **[lab 48991605441 · success](https://github.com/imraghavojha/lightstt/actions/runs/48991605441)**<br>[allocator · success](https://github.com/imraghavojha/lightstt/actions/runs/48991605441/job/150687228229) (514) |
| [a1a0f5ca](https://github.com/imraghavojha/lightstt/commit/a1a0f5ca153fc451f58ac70820f7aed3ddae315f) Compare six allocation policies across 432 live opens and 72 Settings launches `allocator` | **[lab 48993257071 · success](https://github.com/imraghavojha/lightstt/actions/runs/48993257071)**<br>[allocator · success](https://github.com/imraghavojha/lightstt/actions/runs/48993257071/job/150692444559) (1154) |

</details>

## cost

`cloud/lightstt-cost-dec12` · last hosted branch tip [c9707efc](https://github.com/imraghavojha/lightstt/commit/c9707efc82e39353a235163f1c99224b5a3dd0ef)

**Locate remaining active work.** [150669153615](https://github.com/imraghavojha/lightstt/actions/runs/48985896641/job/150669153615) added per-stage process counters to two comparable releases across 62 visible takes. Mean warm app CPU dropped 104.09 → 78.45 ms. The recording interval used 51.16 → 40.13 ms, about half the residual app work. Mean stop-to-display was 745.98 → 674.48 ms, including 705.47 → 643.75 ms of inference. This justifies attention to rendering and capture, and explains why even large reductions there cannot halve the stop-to-text endpoint by themselves. The counters add work, so use final paired windows for acceptance.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [c9707efc](https://github.com/imraghavojha/lightstt/commit/c9707efc82e39353a235163f1c99224b5a3dd0ef) Measure integrated app CPU at call boundaries on two matched release builds `app-cost` | **[lab 48985896641 · success](https://github.com/imraghavojha/lightstt/actions/runs/48985896641)**<br>[application-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48985896641/job/150669153615) (95) |

</details>

## after

`cloud/lightstt-after-dec12` · last hosted branch tip [3e146313](https://github.com/imraghavojha/lightstt/commit/3e146313c53220cab1b86ff2c41fad3bbfeb2c6d)

**Check for deferred cost.** [150696296979](https://github.com/imraghavojha/lightstt/actions/runs/48994466304/job/150696296979) followed the first visible frame through exact clipboard, Accessibility and archive outcomes over 42 cycles. The first three seconds after presentation used 16.005 → 5.193 ms of app CPU. Much of this work concerned paste observation and clipboard cleanup. Keep independent confirmation and measure both the interval immediately after the last delivery and the later quiet period.

<details>
<summary>1 revision(s) · 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [3e146313](https://github.com/imraghavojha/lightstt/commit/3e146313c53220cab1b86ff2c41fad3bbfeb2c6d) Bound cleanup costs from the first visible frame through exact clipboard, AX and archive checks `after` | **[lab 48994466304 · success](https://github.com/imraghavojha/lightstt/actions/runs/48994466304)**<br>[application-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48994466304/job/150696296979) (69) |

</details>

## build

`cloud/lightstt-build-dec12` · local working branch · local tip [`c835aaf2` local](../archive/local-trees.json)

**Lower the cost of deterministic mutation checks.** Swift's ordinary debug driver repeatedly launched a compiler for individual files. An isolated whole-module debug frontend compiled a test build in about 6.6 s on Linux. Batch mode hit a missing object during linking. An earlier trial also hit a stale scenario assertion. Retain whole-module debug compilation for individual mutations. A build failure, timeout or unrelated trap never counts as detecting a seeded defect. The local patch is equivalent to [58b58ee2](https://github.com/imraghavojha/lightstt/commit/58b58ee2d6c814f0a58f929b31c8d7b35c94030b).

<details>
<summary>1 revision(s) · no independent hosted run</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [`c835aaf2` local](../archive/local-trees.json) Compile each isolated Swift fault in one debug frontend invocation | No separate hosted run |

</details>

## paired

`cloud/lightstt-paired-dec12` · local working branch · local tip [`801e3369` local](../archive/local-trees.json)

**Make invalid comparisons fail closed.** The original reports could combine plausible rows without proving they shared a revision or fixture. This local branch added a source and workload manifest, reversed the order with the same binaries, tested damaged inputs and displayed missed targets. See the equivalent implementation in [4a99b1cb](https://github.com/imraghavojha/lightstt/commit/4a99b1cb661f57450d3a4e40d5e01e446225ac4c). Receipt counts, content, stage ordering, clock calibration and both process roles are required. In the current workflow the main comparisons also exit unsuccessfully for a numerical miss. This changes evidence quality, with no production speed claim.

<details>
<summary>1 revision(s) · no independent hosted run</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [`801e3369` local](../archive/local-trees.json) Bind resource measurements to exact revisions and signals, test both launch orders and expose unmet goals | No separate hosted run |

</details>

## metrics

`cloud/lightstt-metrics-dec12` · last hosted branch tip [2d01c36a](https://github.com/imraghavojha/lightstt/commit/2d01c36ae4a822833c9199db1af89b72bbeafa6f) · local tip [`b0ac4ff7` local](../archive/local-trees.json)

**Move the endpoint to a foreground receiver.** [150628318338](https://github.com/imraghavojha/lightstt/actions/runs/48973132642/job/150628318338) and [150640911296](https://github.com/imraghavojha/lightstt/actions/runs/48977069065/job/150640911296) each used 24 cold, 50 warm and one post-idle V3 delivery per version. Both launch orders checked exact displayed content. Together warm p50/p95 went 398/1,086 → 354/937 ms. Cold went 523/1,139 → 507/1,575 ms, a serious but uncertain tail regression. [150646411026](https://github.com/imraghavojha/lightstt/actions/runs/48978799536/job/150646411026) tested the harness against two copies of the same release. Even these differed by +14.8% warm p95 and −8.7% cold p95. Individually timed post-delivery CPU was 7.930 and 7.237 ms versus 1.237 and 0.324 ms during common settled idle. Preserve per-arm and common windows, repeated orders, raw rows and resampling intervals. Later manifests supersede the early panel timestamp.

<details>
<summary>4 revision(s) · 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [13451f16](https://github.com/imraghavojha/lightstt/commit/13451f16f490b415f5e286e09840d0131efd6535) Time real Command-V to exact visible native text with 24 cold, 50 warm and one post-idle take per release `v3-visible` | **[lab 48973132642 · success](https://github.com/imraghavojha/lightstt/actions/runs/48973132642)**<br>[releases · success](https://github.com/imraghavojha/lightstt/actions/runs/48973132642/job/150628318338) (283) |
| [42a534c9](https://github.com/imraghavojha/lightstt/commit/42a534c9da620ffcab0a78930c4cde7c8fbbc9ed) Reverse app launch order for the external endpoint and preserve the original watchdog reproducer `v3-flip` | **[lab 48977069065 · success](https://github.com/imraghavojha/lightstt/actions/runs/48977069065)**<br>[releases · success](https://github.com/imraghavojha/lightstt/actions/runs/48977069065/job/150640911296) (283) |
| [2d01c36a](https://github.com/imraghavojha/lightstt/commit/2d01c36ae4a822833c9199db1af89b72bbeafa6f) Start a second ten-minute clock at each external delivery and calibrate the benchmark against itself `v3-equal` | **[lab 48978799536 · success](https://github.com/imraghavojha/lightstt/actions/runs/48978799536)**<br>[releases · success](https://github.com/imraghavojha/lightstt/actions/runs/48978799536/job/150646411026) (301) |
| [`b0ac4ff7` local](../archive/local-trees.json) Audit every matched trial and publish role-specific numerical tables with resampling ranges | No separate hosted run |

</details>
