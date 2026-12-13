# Windows, shortcuts and repeated capture

[Handoff](../../VERIFICATION.md) · [Earlier UI work](studies/windows.md) · [Automated checks by flow](../../CHECKS.md)

## Reopening Settings

The [reentry check](../../Tests/Hosted/SettingsLifetime.swift) hides the app and requests Settings through the menu, sometimes immediately, sometimes after 140 ms. After each request the same window must become active and key, with the correct frame and first responder. The driver then clicks a different tab. The “lag” counter records a transient inconsistency where the key-window reference is already set before the window itself becomes key. It counts observations, not milliseconds. Each of two appearances must complete 64 rounds.

| Job | Revision | macOS | First rounds / lag | Second rounds / lag |
| --- | ---: | ---: | ---: | ---: |
| [150907702143](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702143) · success | c74c77011845 | 15 | 64 / 9 | 64 / 5 |
| [150907702188](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702188) · success | c74c77011845 | 26 | 64 / 3 | 64 / 0 |
| [150934654390](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654390) · success | a867d0340da7 | 15 | 64 / 4 | 64 / 1 |
| [150934654396](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654396) · success | a867d0340da7 | 26 | 64 / 2 | 64 / 3 |
| [150986052757](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052757) · success | db44d0ec6a4c | 15 | 64 / 7 | 64 / 3 |
| [150986052738](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052738) · success | db44d0ec6a4c | 26 | 64 / 5 | 64 / 2 |

## Strict retirement and activation

The [lifetime fixture](../../scripts/settings/control.py) exercises 20 visits per appearance and four tab clicks per visit. Passive restoration is followed by explicit menu activation. Raw restoration calls `NSApp.unhide(nil)` where applicable and checks for activation without that extra menu command. An unsuccessful activation is counted even if reopening through the menu recovers. The control checks the host and window lifetimes separately.

One complete result vector means 20 visits, 80 clicks, 10 immediate reopenings, 2 minimize and restore cases, 6 hide sequences and all 20 hosts and 20 windows released. A numeric fault is printed by the Swift fixture. After 90 seconds the watchdog requests a sample and kills the process if still running. The captured output stops at the timeout, so a later exit may have no fault code in the table. It cannot distinguish a deadlock from repeated slow operations. A trial that hit the watchdog is incomplete. Detailed state rows are retained for failed processes. Success contributes its result vector. The [fixture](../../Tests/Hosted/SettingsLifetime.swift#L119) uses the menu directly on visits 8 and 18 in both modes. In raw mode only visits 4, 6, 14 and 16 attempt automatic activation. Step 73 checks activation and key-window state at the end of the first wait. The table separates raw calls and visits which already used the menu. Step 74 covers **all** these visits after an additional menu request where needed. A zero or blank count is not proof for an unexecuted visit.

| Job | macOS | Path | Completed / 2 | Faults [visit, code] | Stack samples | 73 raw missing active or key | 73 menu active and key | 74 active and key |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) · failure | 15 | Passive then menu | 2 | — | 0 | — | — | — |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) · failure | 15 | Raw unhide | 0 | [[20, 81]] | 1 | 8 / 8 | 3 / 3 | 11 / 11 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) · failure | 26 | Passive then menu | 0 | [[20, 34], [20, 34]] | 0 | — | 12 / 12 | 12 / 12 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) · failure | 26 | Raw unhide | 0 | — | 2 | 7 / 7 | 2 / 2 | 9 / 9 |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) · failure | 15 | Passive then menu | 2 | — | 0 | — | — | — |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) · failure | 15 | Raw unhide | 0 | — | 2 | 8 / 8 | 3 / 3 | 11 / 11 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) · failure | 26 | Passive then menu | 0 | [[20, 34], [20, 34]] | 0 | — | 12 / 12 | 12 / 12 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) · failure | 26 | Raw unhide | 0 | — | 2 | 6 / 6 | 2 / 2 | 8 / 8 |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) · failure | 15 | Passive then menu | 2 | — | 0 | — | — | — |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) · failure | 15 | Raw unhide | 0 | [[20, 81]] | 1 | 8 / 8 | 3 / 3 | 11 / 11 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) · failure | 26 | Passive then menu | 0 | [[20, 34], [20, 34]] | 0 | — | 12 / 12 | 12 / 12 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) · failure | 26 | Raw unhide | 0 | — | 2 | 8 / 8 | 2 / 2 | 10 / 10 |

Fault 34 means a window object remained alive after the content hosts had gone. Fault 81 means the strict foreground or key-window condition failed at least once. These are different defects. The raw host state and explicit recovery are distinct from the assertion about object lifetime. A retained window by itself cannot prove that the whole Settings hierarchy leaks.

The following are all emitted checkpoints at visit 20. An initial and later check can both appear for a process. A zero mask means both weak references cleared. For each nonzero mask, bit 0 denotes a live content host, 1 a live window, 2 visibility, 3 key, 4 main, 5 delegate, 6 content, 7 parent, 8 minimized, 9 or 10 app key/main, 11 membership in the window list, 12 the current event’s window, 13 the window as first responder, and 14 a sheet. A mask of 14,338 means a retained window, still listed, associated with the current event and its own first responder. It has no content host or content view. This observation does not identify which reference actually owns it.

| Job | macOS | Path | Elapsed ms | Hosts alive | Windows alive | Distinct nonzero masks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Passive then menu | 36133 | 0 | 0 | — |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Passive then menu | 36133 | 0 | 0 | — |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Passive then menu | 38978 | 0 | 0 | — |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Passive then menu | 38978 | 0 | 0 | — |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Raw unhide | 77238 | 0 | 0 | — |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Raw unhide | 77238 | 0 | 0 | — |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) | 26 | Passive then menu | 37233 | 0 | 1 | 14338 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) | 26 | Passive then menu | 52398 | 0 | 1 | 14338 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) | 26 | Passive then menu | 36500 | 0 | 1 | 14338 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) | 26 | Passive then menu | 52187 | 0 | 1 | 14338 |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) | 15 | Passive then menu | 35637 | 0 | 0 | — |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) | 15 | Passive then menu | 35637 | 0 | 0 | — |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) | 15 | Passive then menu | 34663 | 0 | 0 | — |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) | 15 | Passive then menu | 34663 | 0 | 0 | — |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) | 26 | Passive then menu | 35538 | 0 | 1 | 14338 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) | 26 | Passive then menu | 51929 | 0 | 1 | 14338 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) | 26 | Passive then menu | 34697 | 0 | 1 | 14338 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) | 26 | Passive then menu | 51178 | 0 | 1 | 14338 |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Passive then menu | 35740 | 0 | 0 | — |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Passive then menu | 35740 | 0 | 0 | — |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Passive then menu | 34383 | 0 | 0 | — |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Passive then menu | 34384 | 0 | 0 | — |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Raw unhide | 81152 | 0 | 0 | — |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Raw unhide | 81152 | 0 | 0 | — |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) | 26 | Passive then menu | 38046 | 0 | 1 | 14338 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) | 26 | Passive then menu | 52690 | 0 | 1 | 14338 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) | 26 | Passive then menu | 35867 | 0 | 1 | 14338 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) | 26 | Passive then menu | 50897 | 0 | 1 | 14338 |

### How the settings timeout accumulates

The [Swift check](../../Tests/Hosted/SettingsLifetime.swift#L137) emits marker 72 immediately after the unhide call. It allows up to 300 checks separated by requested 10 ms sleeps before marker 73. That schedule requests up to three seconds of sleep but does not bound elapsed time. If activation failed, the fixture uses the menu. Marker 74 confirms the active window after an additional requested 200 ms. The [process watchdog](../../scripts/settings/control.py) measures a separate 90 s in total, across the whole sequence of visits.

Each row covers one appearance in the raw test. Only complete triplets on visits 4, 6, 14 and 16 are included. All times are elapsed milliseconds. The sums cover 72 to 73 only. A missing fourth triplet does not count as immediate activation.

| Job | macOS | Appearance | Triplets | 72→73 min | Median | Max | Sum | 73→74 min | Median | Max |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Light | 4 | 7939 | 11579.5 | 13059 | 44157 | 248 | 286.0 | 343 |
| [150907699847](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699847) | 15 | Dark | 4 | 14283 | 15405.5 | 17409 | 62503 | 278 | 307.5 | 339 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) | 26 | Light | 4 | 14527 | 15240.5 | 16264 | 61272 | 240 | 318.5 | 381 |
| [150907699866](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699866) | 26 | Dark | 3 | 15598 | 16047 | 16708 | 48353 | 302 | 376 | 383 |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) | 15 | Light | 4 | 7856 | 16080.0 | 16170 | 56186 | 232 | 309.5 | 405 |
| [150934654410](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654410) | 15 | Dark | 4 | 13782 | 15300.0 | 17173 | 61555 | 240 | 308.0 | 379 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) | 26 | Light | 3 | 15053 | 16095 | 16923 | 48071 | 230 | 302 | 459 |
| [150934654429](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654429) | 26 | Dark | 3 | 16057 | 16149 | 16933 | 49139 | 246 | 304 | 389 |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Light | 4 | 8915 | 11335.5 | 17041 | 48627 | 246 | 286.5 | 307 |
| [150986052781](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052781) | 15 | Dark | 4 | 13708 | 15562.5 | 16492 | 61325 | 275 | 302.0 | 320 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) | 26 | Light | 4 | 14582 | 15133.5 | 15600 | 60449 | 317 | 325.0 | 329 |
| [150986052790](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052790) | 26 | Dark | 4 | 13372 | 15106.0 | 16344 | 59928 | 360 | 386.5 | 411 |

The markers show repeated long waits with recovery. On the final macOS 26 guest these four waits alone used about a minute per appearance. The progress just before both timeouts argues against one continuous 90-second hang. The raw activation failure remains real. These figures cannot identify why individual wakeups were delayed, establish the latency of an ordinary menu click, or clear the separate capture timeouts.


## Popup location and actions

The [Space exercise](../../Tests/Hosted/SpaceExercise.swift) uses synthetic keys including lost release callbacks on a hosted macOS desktop and a separate full-screen receiver. It checks frontmost focus, active Space and actual popup visibility, repeatedly starts and cancels, and verifies the history stays unchanged. “Changes” counts OS notifications in each of three configurations. A held and released key is verified against the event source with the normal release callback suppressed in two configurations. The recording must leave the recording state. A count of starts alone does not prove that. Generated silent file input exercises the popup and shortcut path only.

| Job | Source | Start / cancel loops initiated | Space change counts | Held / up proofs | Still recording | Completed configurations |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699741](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699741) · success | c74c77011845 | 36 | [4, 4, 4] | 2 / 2 | [0, 0] | 3 |
| [150934652138](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652138) · success | a867d0340da7 | 36 | [4, 4, 4] | 2 / 2 | [0, 0] | 3 |
| [150986050310](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050310) · success | db44d0ec6a4c | 36 | [4, 4, 4] | 2 / 2 | [0, 0] | 3 |

The [click trials](../../Tests/Hosted/PopupClicks.swift) post real events in the guest. The expected number depends on whether the test position is an action or intentional empty space. A miss and an extra activation both fail.

| Job | macOS | Style | Probes | Expected actions | Observed actions | Mismatched counts |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907702163](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702163) · success | 15 | Mini | 9 | 6 | 6 | 0 |
| [150907702163](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702163) · success | 15 | Island | 9 | 6 | 6 | 0 |
| [150907702239](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702239) · success | 26 | Mini | 9 | 6 | 6 | 0 |
| [150907702239](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702239) · success | 26 | Island | 9 | 6 | 6 | 0 |
| [150934654387](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654387) · success | 15 | Mini | 9 | 6 | 6 | 0 |
| [150934654387](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654387) · success | 15 | Island | 9 | 6 | 6 | 0 |
| [150934654431](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654431) · success | 26 | Mini | 9 | 6 | 6 | 0 |
| [150934654431](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654431) · success | 26 | Island | 9 | 6 | 6 | 0 |
| [150986052723](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052723) · success | 15 | Mini | 9 | 6 | 6 | 0 |
| [150986052723](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052723) · success | 15 | Island | 9 | 6 | 6 | 0 |
| [150986052764](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052764) · success | 26 | Mini | 9 | 6 | 6 | 0 |
| [150986052764](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052764) · success | 26 | Island | 9 | 6 | 6 | 0 |

These results cover the hosting VM's desktop configuration. Physical monitors, Mission Control preferences, keyboards, Stage Manager and a user's own Spaces remain unverified.

## Cost of hiding and recreating the popup

The [backing comparison](../../scripts/lab/backing.py) modifies temporary copies of the view and presenter. It runs six policies in rotating order, six fresh processes per policy. Policy 0 retains the panel and the canvas. 1 adds layer updates. 2 uses a sublayer with layer updates. 3 drops the content view. 4 closes and discards the panel too. 5 uses a sublayer without the update override. [Each process](../../scripts/lab/Backing.swift) runs eight cycles covering Mini, Island, completion, copy confirmation and error. It checks hits on Cancel, accessibility labels, transparency, Space membership and visibility. A separate set of seven launches per job compares 70 layer render records including ten reference renders and ten same-policy repeats. Pixel hashes are of resting frames. They cannot establish motion quality.

Means across the 42 repeat cycles per policy omit the first presentation per process. Show measures the synchronous show, refresh and signal calls, before actual display. CPU is the entire cycle, including hide. Wakes are interrupt and package counters per cycle. Footprint and RSS are measured after hiding in MiB. Each difference is relative to the same job’s retained panel. These isolated costs exclude the main app and model.


### [150907702172](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702172) · success · c74c77011845

| Policy | Show ms | CPU ms | Interrupt | Package | Physical | RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 2.143 | 26.616 | 52.429 | 14.833 | 9.458 | 39.877 |
| 1 | 1.994 (-7.0%) | 25.781 (-3.1%) | 52.405 (-0.0%) | 15.048 (+1.4%) | 9.416 (-0.4%) | 39.851 (-0.1%) |
| 2 | 1.955 (-8.8%) | 26.808 (+0.7%) | 51.929 (-1.0%) | 15.333 (+3.4%) | 9.435 (-0.2%) | 39.856 (-0.1%) |
| 3 | 3.094 (+44.4%) | 32.642 (+22.6%) | 55.619 (+6.1%) | 18.762 (+26.5%) | 9.451 (-0.1%) | 39.891 (+0.0%) |
| 4 | 5.247 (+144.8%) | 38.993 (+46.5%) | 53.810 (+2.6%) | 15.881 (+7.1%) | 9.609 (+1.6%) | 40.042 (+0.4%) |
| 5 | 1.844 (-14.0%) | 24.839 (-6.7%) | 56.310 (+7.4%) | 17.381 (+17.2%) | 9.439 (-0.2%) | 39.864 (-0.0%) |

### [150934654402](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934654402) · success · a867d0340da7

| Policy | Show ms | CPU ms | Interrupt | Package | Physical | RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 1.917 | 25.280 | 36.595 | 20.857 | 9.269 | 39.683 |
| 1 | 1.808 (-5.7%) | 25.968 (+2.7%) | 36.405 (-0.5%) | 21.810 (+4.6%) | 9.271 (+0.0%) | 39.690 (+0.0%) |
| 2 | 1.788 (-6.7%) | 28.138 (+11.3%) | 36.024 (-1.6%) | 26.786 (+28.4%) | 9.269 (+0.0%) | 39.685 (+0.0%) |
| 3 | 3.144 (+64.0%) | 35.701 (+41.2%) | 36.310 (-0.8%) | 29.262 (+40.3%) | 9.362 (+1.0%) | 39.776 (+0.2%) |
| 4 | 4.980 (+159.8%) | 39.550 (+56.4%) | 35.976 (-1.7%) | 25.548 (+22.5%) | 9.502 (+2.5%) | 39.898 (+0.5%) |
| 5 | 1.832 (-4.4%) | 27.876 (+10.3%) | 36.000 (-1.6%) | 24.738 (+18.6%) | 9.258 (-0.1%) | 39.676 (-0.0%) |

### [150986052741](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986052741) · success · db44d0ec6a4c

| Policy | Show ms | CPU ms | Interrupt | Package | Physical | RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 1.655 | 27.571 | 51.524 | 19.905 | 9.386 | 39.769 |
| 1 | 2.001 (+20.9%) | 29.849 (+8.3%) | 52.024 (+1.0%) | 21.429 (+7.7%) | 9.399 (+0.1%) | 39.781 (+0.0%) |
| 2 | 1.610 (-2.7%) | 26.733 (-3.0%) | 50.976 (-1.1%) | 23.738 (+19.3%) | 9.408 (+0.2%) | 39.784 (+0.0%) |
| 3 | 2.973 (+79.7%) | 33.136 (+20.2%) | 51.643 (+0.2%) | 23.524 (+18.2%) | 9.499 (+1.2%) | 39.871 (+0.3%) |
| 4 | 4.945 (+198.8%) | 41.120 (+49.1%) | 54.238 (+5.3%) | 16.571 (-16.7%) | 9.571 (+2.0%) | 39.949 (+0.5%) |
| 5 | 3.784 (+128.7%) | 25.233 (-8.5%) | 51.500 (-0.0%) | 18.452 (-7.3%) | 9.406 (+0.2%) | 39.783 (+0.0%) |

Dropping the view or the entire panel increased repeat CPU and time in the show call on all three guests. The only lower average post-hide footprint among the six comparisons was 9.458 → 9.451 MiB when dropping the view on the first host. The alternatives using different layer policies changed direction across guests. The [earlier motion comparison](studies/windows.md#relief) also found inconsistent savings. The candidate keeps the retained panel, with the label hit-test repair. Energy counters were zero throughout and provide no comparison.

## Six thousand rapid input starts per attempted run

The [repeat check](../../scripts/lab/hal_growth.swift) uses one application with its model deliberately unavailable. It alternates phases of 1,000 attempts at a fixed pin (even phases) with phases that change between system default and the same pin (odd phases). It checks the device, incoming digital silence, cancellation, nonempty silent drains, listener state and a stable clipboard and history. An external probe checks that no child was launched. This is separate from the [long dictation test with V3](performance/endurance.md).

The fixture records a checkpoint every 100 iterations. These tables give the last observed checkpoint for each phase. The final settled checkpoint is 30 seconds after all phases. CPU and wakes are cumulative, memory in MiB. Blocks are live Objective-C blocks measured by the heap probe. Reported counts at 500 and 1,000 are compared inside each completed phase. A partial run supplies no plateau guarantee.


### [150907699879](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699879) · failure · c74c77011845

| Phase | Checkpoint | Direct / AU | Total drains | Reported faults | Total frames | CPU ms | Interrupt / package wakes | Footprint | Peak | RSS | Blocks 500 → 1,000 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 1000 | 1000 / 0 | 1000 | 0 | 359903 | 11,113.25 | 5314 / 1893 | 12.705 | 12.892 | 44.688 | 525 → 525 |
| 5 | 800 | 1800 / 0 | 1800 | 0 | 652241 | 19,265.35 | 9384 / 3763 | 12.752 | 12.908 | 44.703 | 525 → — |

20 checkpoints. Exit evidence [checkpoints, exit code] unavailable. Fault locations [59].

The last complete checkpoint showed 1,800 drains. Line 59 is the shared wait failure after 500 polls with 4 ms requested sleeps. This phase waits both for a silent signal and for the drain after cancellation. The fault cannot distinguish these two waits. Scheduling can lengthen the elapsed time. Later checkpoints were never reached. No later success can retroactively make this run complete.

### [150934651913](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651913) · failure · a867d0340da7

| Phase | Checkpoint | Direct / AU | Total drains | Reported faults | Total frames | CPU ms | Interrupt / package wakes | Footprint | Peak | RSS | Blocks 500 → 1,000 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 200 | 200 / 0 | 200 | 0 | 72695 | 2,704.35 | 1246 / 421 | 12.533 | 12.674 | 44.484 | — → — |

3 checkpoints. Exit evidence [checkpoints, exit code] unavailable. Fault locations [59].

The last complete checkpoint showed 200 drains. Line 59 is the shared wait failure after 500 polls with 4 ms requested sleeps. This phase waits both for a silent signal and for the drain after cancellation. The fault cannot distinguish these two waits. Scheduling can lengthen the elapsed time. Later checkpoints were never reached. No later success can retroactively make this run complete.

### [150986049973](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049973) · failure · db44d0ec6a4c

| Phase | Checkpoint | Direct / AU | Total drains | Reported faults | Total frames | CPU ms | Interrupt / package wakes | Footprint | Peak | RSS | Blocks 500 → 1,000 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 1000 | 1000 / 0 | 1000 | 0 | 357876 | 12,627.53 | 5172 / 1516 | 12.595 | 12.752 | 44.625 | 525 → 525 |
| 5 | 800 | 1800 / 0 | 1800 | 0 | 639312 | 21,638.19 | 9185 / 3207 | 12.611 | 12.752 | 44.625 | 525 → — |

20 checkpoints. Exit evidence [checkpoints, exit code] unavailable. Fault locations [59].

The last complete checkpoint showed 1,800 drains. Line 59 is the shared wait failure after 500 polls with 4 ms requested sleeps. This phase waits both for a silent signal and for the drain after cancellation. The fault cannot distinguish these two waits. Scheduling can lengthen the elapsed time. Later checkpoints were never reached. No later success can retroactively make this run complete.

The independent [listener regression](studies/capture.md#routing) establishes why the same native block identity has to survive registration and removal. Repeated-capture counters cannot prove physical device reliability.
