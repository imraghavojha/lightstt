# From input selection through capture

[Handoff](../../../VERIFICATION.md) · [Release numbers](README.md) · [Historical input studies](../studies/routes.md) · [Signal and cost experiments](../studies/capture.md)

All results below come from disposable Apple Silicon macOS guests. **No physical pickup or Bluetooth transition is established.** The built-in silent guest inputs and the generated input-only [test driver](../../../Tests/VirtualInput/Signal.cpp) reach the application through Core Audio. Generated file injection in the release comparisons bypasses that boundary.

## Settings and menu

The [interaction check](../../../scripts/picker/Controller.swift) selects a device, compares both choice lists and checkmarks, resolves its route, waits for the actual active device and signal status, then changes the next selection through the menu while recording. The current take must remain pinned to its original route. Cancel must clear recording and popup state and preserve history and clipboard. The external driver observes the controls. A separate signal test checks the captured content. Two launches × 12 selections are required for the full job.

The five fixtures have separate IDs, four signatures at 500, 1,250, 750 and 875 Hz and one silent source. Digital silence is a successful sample arrival. A timeout or absence of samples cannot count as silence. A failed launch can leave fewer than 24 measured rows.

| Job | Source | Driver readbacks | Signal reports | Silent | Passed signatures | Finished launches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699796](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699796) · failure | c74c77011845 | 57 | 19 | 5 | 18 | 1 |
| [150916309079](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309079) · success | 8db658c08d1c | 72 | 24 | 6 | 24 | 2 |
| [150934651915](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651915) · success | a867d0340da7 | 72 | 24 | 6 | 24 | 2 |
| [150986050008](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050008) · success | db44d0ec6a4c | 72 | 24 | 6 | 24 | 2 |

### Default, pins and removal

The [route exercise](../../../Tests/Hosted/RouteExercise.swift) uses the two built-in guest inputs, the system-default option and a missing pin. The harness records the route observed independently from the app’s selection, signal and positive frame count. A new selection while recording must not retarget the current capture. At cancellation it checks the popup, clipboard, history and system default. In each completed run it also destroys six private aggregate inputs during recording and expects an interruption, retention of the selected pin and a successful recovery. Removal time runs until the error and positive sealed-frame check, **before** the restart. The first status includes startup and polling.

| Job · revision | Default takes | Pinned takes | Silent / total | Min sealed frames | First status p50 / p95 ms | Removals followed by recovery | Removal min–max ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699716](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699716) · success · c74c7701 | 48 | 96 | 144/144 | 171 | 140.5 / 198 | 6 | 51–357 |
| [150934651974](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651974) · success · a867d034 | 48 | 96 | 144/144 | 171 | 214.0 / 340 | 6 | 22–413 |
| [150986049996](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049996) · success · db44d0ec | 48 | 96 | 144/144 | 171 | 216.0 / 341 | 6 | 37–375 |

In the independent `settings-picker` job with the built-in guest inputs, a complete launch requires 12 selections. A choice or view readback alone cannot establish that the microphone works.

| Job · revision | Controls checked | Result reads | Choice lists | Completed launches |
| --- | ---: | ---: | ---: | ---: |
| [150907699994](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699994) · success · c74c7701 | 24 | 72 | 24 | 2 |
| [150934651960](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651960) · success · a867d034 | 24 | 72 | 24 | 2 |
| [150986050000](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050000) · success · db44d0ec | 24 | 72 | 24 | 2 |

### Generated inputs and changed profiles

The [signature check](../../../Tests/VirtualInput/Exercise.swift) checks both the selected signal and the saved frames. The additional paths force an unsupported direct format or an explicit refusal to begin. A refusal must leave no pending frames before fallback. The following jobs are separate from the raw clock comparison. A passing signal can miss a discontinuity equal to a whole number of periods.

| Job · revision | Path | Signal passes / reports | Injected refusals | Empty after refusal |
| --- | ---: | ---: | ---: | ---: |
| [150907699677](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699677) · success · c74c7701 | virtual-fixture | 40/40 | 0 | 0 |
| [150907699801](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699801) · success · c74c7701 | direct-fallback | 120/120 | 40 | 40 |
| [150934652020](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652020) · success · a867d034 | virtual-fixture | 40/40 | 0 | 0 |
| [150934652055](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652055) · success · a867d034 | direct-fallback | 120/120 | 40 | 40 |
| [150986049950](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049950) · success · db44d0ec | virtual-fixture | 40/40 | 0 | 0 |
| [150986050136](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050136) · success · db44d0ec | direct-fallback | 120/120 | 40 | 40 |

[Profile transitions](../../../Tests/VirtualInput/Profile.swift) request a rename, reset, removal, arrival, sleep and wake at the test driver. The script attempts to interrupt four recordings, check recovery, then delay a source or cancel the wait for its appearance. A measured cut requires both disappearance from the available choices and a capture observation. The [incomplete fourth observation](../findings.md#device-sleep-during-an-active-take) stopped the first post-cleanup run before any late opening attempts. These are virtual device transitions, separate from computer sleep or Bluetooth radio tests. [Rate changes](../../../Tests/VirtualInput/Rate.swift) exercise both direct and fallback paths. A late opening counts only when the test observed both waiting and eventual success without cancellation.

| Profile job · revision | Inventory changes / failures | Cuts measured / 4 | Recovered / 4 | Late openings | Cancelled waits / 2 | Rate job | Changes / missed interruptions |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699803](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699803) · success · c74c7701 | 6 / 0 | 4/4 | 4/4 | 4/4 | 2/2 | [150907699851](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699851) · success | 8 / 0 |
| [150934652046](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652046) · failure · a867d034 | 6 / 0 | 3/4 | 3/4 | — | — | [150934652035](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652035) · success | 8 / 0 |
| [150986050065](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050065) · success · db44d0ec | 6 / 0 | 4/4 | 4/4 | 4/4 | 2/2 | [150986050057](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050057) · success | 8 / 0 |

The [level test](../../../Tests/VirtualInput/Levels.swift) reads the virtual input gain after a boost, optional user changes and release. It repeats with the app and a different next-take choice. Half the app trials include a restart. This measures input gain only. It does not measure a hardware output or a particular music player.

| Job · revision | Adjusted cases passed | App readbacks matched | Silent takes sealed |
| --- | ---: | ---: | ---: |
| [150907699903](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699903) · success · c74c7701 | 36/36 | 12/12 | 18 |
| [150934651999](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651999) · success · a867d034 | 36/36 | 12/12 | 18 |
| [150986050025](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050025) · success · db44d0ec | 36/36 | 12/12 | 18 |

### Can the user cancel a stuck drain?

The [blocked-drain test](../../../Tests/Hosted/CaptureStress.swift) starts the app on a silent guest input. [The fixture](../../../scripts/hosted/capture-stress.sh) stalls the first take during drain 30 and exercises the historical [synchronous implementation](https://github.com/imraghavojha/lightstt/commit/35117a4dd8c31c2a529d35faf739d203f350876f) alongside the checkout. That earlier revision is a known-fault control, distinct from original main. The old Cancel must block at least one second and hit the injected timeout or the control is invalid. Each candidate action must return in less than 250 ms. The first three candidate scenarios require the replacement take to receive samples while the old drain is still outstanding. The fourth continuously delays work to force an overrun. No user action is timed there. In every case the fixture waits for both drains, positive frame counts and return to idle with unchanged clipboard and Library.

Wall time here measures the synchronous action. Total time also includes starting two recordings, the forced wait and recovery. A single run per mode demonstrates the fault and its detection, without estimating population latency.

| Job · revision | Arm | Scenario | Action ms | Timeout already fired | First frames | Restart frames | Overall ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699831](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699831) · success · c74c7701 | Historical | Cancel | 1822 | Yes | 32939 | 3584 | 4640 |
| [150907699831](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699831) · success · c74c7701 | Candidate | Cancel | 1 | No | 30037 | 3584 | 2613 |
| [150907699831](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699831) · success · c74c7701 | Candidate | Stop then cancel | 29 | No | 30037 | 3413 | 2611 |
| [150907699831](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699831) · success · c74c7701 | Candidate | Stop then expiry | 10 | No | 30037 | 3584 | 5692 |
| [150907699831](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699831) · success · c74c7701 | Candidate | Prolonged overload | — | No | 45227 | 4267 | 52910 |
| [150934651889](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651889) · success · a867d034 | Historical | Cancel | 1730 | Yes | 32939 | 3584 | 4591 |
| [150934651889](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651889) · success · a867d034 | Candidate | Cancel | 1 | No | 30208 | 4096 | 2676 |
| [150934651889](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651889) · success · a867d034 | Candidate | Stop then cancel | 11 | No | 30037 | 4096 | 2608 |
| [150934651889](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651889) · success · a867d034 | Candidate | Stop then expiry | 10 | No | 30208 | 3925 | 5730 |
| [150934651889](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651889) · success · a867d034 | Candidate | Prolonged overload | — | No | 45227 | 3755 | 51728 |
| [150986049939](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049939) · success · db44d0ec | Historical | Cancel | 1808 | Yes | 32939 | 3413 | 4571 |
| [150986049939](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049939) · success · db44d0ec | Candidate | Cancel | 1 | No | 30037 | 3755 | 2668 |
| [150986049939](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049939) · success · db44d0ec | Candidate | Stop then cancel | 18 | No | 29867 | 4096 | 2651 |
| [150986049939](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049939) · success · db44d0ec | Candidate | Stop then expiry | 26 | No | 30037 | 3413 | 5810 |
| [150986049939](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049939) · success · db44d0ec | Candidate | Prolonged overload | — | No | 45227 | 3584 | 53007 |

## Did the app lose frames?

The answer requires independent observations at both ends. The [capture audit](../../../Tests/VirtualInput/RawAudit.swift) copies the planes immediately after render, before conversion. After sealing it replays immutable buffers through a fresh converter and compares the bit pattern of every delivered float. It flips one bit and requires rejection. Replay tests retention, order and delivery of what reached the callback. A shared converter bug or a gap before render can escape replay.

Independently, the driver and callback each measure sample-clock discontinuities. Δ means the last signed jump in native frames. The waveform check uses the sinusoidal recurrence across packet boundaries and within packets. A silent or periodic signal may hide a clock jump. The original [signature check](../../../Tests/VirtualInput/Signature.swift) checks the expected frequency windows, duration and tail. The [strict job](../../../scripts/virtual/check.py) fails for discontinuity even when the signature and replay checks pass. Every logged jump remains evidence against a claim of seamless capture.


### [150907699823](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699823) · failure · c74c77011845

| Path | Replays matched | Flips rejected | Passed signature | Driver jumps | Callback jumps | Boundary breaks | Interior defects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary direct | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |
| Format fallback | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |
| Refused start fallback | 40/40 | 40/40 | 39/40 | 1 | 1 | 1 | 0 |

8,138 packet callbacks, 4,166,656 input frames. Takes with a jump, waveform issue or failed signature = 1.

| Path | Trial 0–39 | Hz | Driver count | Last Δ | App count | Last Δ | Boundary | Interior | Signature passed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Refused start fallback | 39 | 875 | 1 | 216 | 1 | 728 | 1 | 0 | False |

### [150916309063](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309063) · failure · 8db658c08d1c

| Path | Replays matched | Flips rejected | Passed signature | Driver jumps | Callback jumps | Boundary breaks | Interior defects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary direct | 40/40 | 40/40 | 40/40 | 2 | 2 | 1 | 0 |
| Format fallback | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |
| Refused start fallback | 40/40 | 40/40 | 39/40 | 1 | 1 | 1 | 0 |

8,226 packet callbacks, 4,211,712 input frames. Takes with a jump, waveform issue or failed signature = 3.

| Path | Trial 0–39 | Hz | Driver count | Last Δ | App count | Last Δ | Boundary | Interior | Signature passed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary direct | 6 | 1,250 | 1 | 524 | 1 | 1036 | 1 | 0 | True |
| Ordinary direct | 7 | Silence | 1 | 612 | 1 | 1124 | 0 | 0 | True |
| Refused start fallback | 1 | 1,250 | 1 | 1780 | 1 | 2292 | 1 | 0 | False |

### [150934651937](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651937) · failure · a867d0340da7

| Path | Replays matched | Flips rejected | Passed signature | Driver jumps | Callback jumps | Boundary breaks | Interior defects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary direct | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |
| Format fallback | 40/40 | 40/40 | 40/40 | 1 | 1 | 0 | 0 |
| Refused start fallback | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |

8,247 packet callbacks, 4,222,464 input frames. Takes with a jump, waveform issue or failed signature = 1.

| Path | Trial 0–39 | Hz | Driver count | Last Δ | App count | Last Δ | Boundary | Interior | Signature passed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Format fallback | 13 | Silence | 1 | 544 | 1 | 1056 | 0 | 0 | True |

### [150986050207](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050207) · success · db44d0ec6a4c

| Path | Replays matched | Flips rejected | Passed signature | Driver jumps | Callback jumps | Boundary breaks | Interior defects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary direct | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |
| Format fallback | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |
| Refused start fallback | 40/40 | 40/40 | 40/40 | 0 | 0 | 0 | 0 |

8,124 packet callbacks, 4,159,488 input frames. Takes with a jump, waveform issue or failed signature = 0.

## Isolated cost of live silent input

The [cost fixture](../../../Tests/Hosted/InputCost.swift) starts the real app path, keeps the Mini popup visible for one minute, cancels, checks the nonzero seal, waits another four seconds and checks history and clipboard. No model is started. The external [sampler](../../../scripts/lab/live-cost.py) checks route readback, frame duration and absence of children. It alternates main and candidate in ABBA order for each input policy. Each comparison uses main on the left. Counters are means over the indicated launches. Memory is an endpoint, peak is a lifetime high water. This is a capture-only measurement. It cannot be added to the file-input benchmark.


### [150907699638](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699638) · failure · c74c77011845

Accepted minutes with resource records on main / candidate were 0 / 0. No imputation for failed minutes.

### [150916309068](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309068) · success · 8db658c08d1c

Accepted minutes with resource records on main / candidate were 4 / 4. No imputation for failed minutes.

| Metric | Pinned, two pairs | Follow default, two pairs | All four pairs |
| --- | ---: | ---: | ---: |
| Open ms elapsed | 217.114 → 80.516 (-62.9%) | 120.499 → 68.306 (-43.3%) | 168.806 → 74.411 (-55.9%) |
| Sealed frames, 16 kHz | 960653.500 → 962133.500 (+0.2%) | 959971.000 → 962389.500 (+0.3%) | 960312.250 → 962261.500 (+0.2%) |
| Opening · CPU ms | 60.130 → 34.025 (-43.4%) | 45.255 → 25.960 (-42.6%) | 52.692 → 29.993 (-43.1%) |
| Opening · Interrupt wakes | 1.000 → 3.000 (+200.0%) | 1.000 → 3.000 (+200.0%) | 1.000 → 3.000 (+200.0%) |
| Opening · Package wakes | 0.00000 → 0.50000 (—) | 0.00000 → 0.50000 (—) | 0.00000 → 0.50000 (—) |
| Opening · Physical footprint MiB | 13.846 → 11.455 (-17.3%) | 15.299 → 11.470 (-25.0%) | 14.572 → 11.463 (-21.3%) |
| Opening · RSS MiB | 50.414 → 42.875 (-15.0%) | 51.805 → 42.867 (-17.3%) | 51.109 → 42.871 (-16.1%) |
| Active per minute · CPU ms | 602.145 → 444.034 (-26.3%) | 574.123 → 382.554 (-33.4%) | 588.134 → 413.294 (-29.7%) |
| Active per minute · Interrupt wakes | 395.239 → 418.623 (+5.9%) | 408.389 → 422.083 (+3.4%) | 401.814 → 420.353 (+4.6%) |
| Active per minute · Package wakes | 332.874 → 306.365 (-8.0%) | 275.419 → 343.751 (+24.8%) | 304.146 → 325.058 (+6.9%) |
| Active per minute · Physical footprint MiB | 23.580 → 11.353 (-51.9%) | 25.072 → 11.408 (-54.5%) | 24.326 → 11.381 (-53.2%) |
| Active per minute · Lifetime peak MiB | 23.611 → 11.517 (-51.2%) | 25.088 → 11.541 (-54.0%) | 24.350 → 11.529 (-52.7%) |
| Active per minute · RSS MiB | 60.211 → 42.898 (-28.8%) | 61.641 → 42.922 (-30.4%) | 60.926 → 42.910 (-29.6%) |
| Active per minute · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Active per minute · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Cancel and seal · CPU ms | 19.981 → 20.035 (+0.3%) | 19.508 → 19.800 (+1.5%) | 19.744 → 19.917 (+0.9%) |
| Cancel and seal · Interrupt wakes | 1.00000 → 0.00000 (-100.0%) | 1.00000 → 0.00000 (-100.0%) | 1.00000 → 0.00000 (-100.0%) |
| Cancel and seal · Package wakes | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Cancel and seal · Physical footprint MiB | 23.525 → 15.088 (-35.9%) | 23.588 → 15.064 (-36.1%) | 23.557 → 15.076 (-36.0%) |
| Cancel and seal · RSS MiB | 60.188 → 46.648 (-22.5%) | 60.203 → 46.625 (-22.6%) | 60.195 → 46.637 (-22.5%) |
| Following 4 seconds · CPU ms | 0.95027 → 1.27223 (+33.9%) | 0.83183 → 0.87986 (+5.8%) | 0.89105 → 1.07604 (+20.8%) |
| Following 4 seconds · Interrupt wakes | 3.000 → 3.000 (+0.0%) | 3.000 → 3.000 (+0.0%) | 3.000 → 3.000 (+0.0%) |
| Following 4 seconds · Package wakes | 2.000 → 2.500 (+25.0%) | 1.500 → 2.000 (+33.3%) | 1.750 → 2.250 (+28.6%) |
| Following 4 seconds · Physical footprint MiB | 23.525 → 15.088 (-35.9%) | 23.588 → 15.064 (-36.1%) | 23.557 → 15.076 (-36.0%) |
| Following 4 seconds · RSS MiB | 60.188 → 46.648 (-22.5%) | 60.203 → 46.617 (-22.6%) | 60.195 → 46.633 (-22.5%) |
| Full cycle · CPU ms | 684.395 → 500.274 (-26.9%) | 639.878 → 430.029 (-32.8%) | 662.137 → 465.151 (-29.7%) |
| Full cycle · Interrupt wakes | 401.000 → 425.500 (+6.1%) | 413.500 → 429.000 (+3.7%) | 407.250 → 427.250 (+4.9%) |
| Full cycle · Package wakes | 335.500 → 310.000 (-7.6%) | 277.000 → 347.000 (+25.3%) | 306.250 → 328.500 (+7.3%) |
| Full cycle · Physical footprint MiB | 23.525 → 15.088 (-35.9%) | 23.588 → 15.064 (-36.1%) | 23.557 → 15.076 (-36.0%) |
| Full cycle · Lifetime peak MiB | 23.619 → 15.119 (-36.0%) | 25.096 → 15.095 (-39.8%) | 24.357 → 15.107 (-38.0%) |
| Full cycle · RSS MiB | 60.188 → 46.648 (-22.5%) | 60.203 → 46.617 (-22.6%) | 60.195 → 46.633 (-22.5%) |
| Full cycle · Disk read MiB | 1.75586 → 0.03125 (-98.2%) | 0.03515 → 0.03320 (-5.5%) | 0.89551 → 0.03223 (-96.4%) |
| Full cycle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |

Energy unavailable in both arms.

### [150934651980](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651980) · failure · a867d0340da7

Accepted minutes with resource records on main / candidate were 3 / 4. No imputation for failed minutes.

Incomplete launches remain in the schedule. A fault can include pre-failure CPU and wakeups. They cannot be credited as successful work. CPU and wakeups are scaled to one minute. Memory shows the endpoint of the minute and lifetime peak. A dash means no measurement. The energy counter gave no usable signal. There is no percentage comparison across an incomplete schedule.

| Index | Arm | Selection | Frames | CPU ms | Interrupt wakes | Package wakes | Physical MiB | Peak MiB | RSS MiB | Outcome |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Main | Pinned | 0 | 81.05 | 411.11 | 22.95 | 13.69 | 13.85 | 50.09 | 5 markers, process status -5 |
| 1 | Candidate | Pinned | 961365 | 435.92 | 409.24 | 53.90 | 11.47 | 11.60 | 40.50 | Complete |
| 2 | Candidate | Pinned | 962901 | 390.84 | 438.88 | 314.20 | 11.35 | 11.58 | 42.98 | Complete |
| 3 | Main | Pinned | 961336 | 562.87 | 408.95 | 331.15 | 23.64 | 23.64 | 60.17 | Complete |
| 4 | Main | Default | 961336 | 619.77 | 416.97 | 319.21 | 25.19 | 25.19 | 61.67 | Complete |
| 5 | Candidate | Default | 962560 | 460.15 | 437.86 | 338.12 | 11.56 | 11.66 | 42.97 | Complete |
| 6 | Candidate | Default | 963413 | 497.15 | 439.84 | 346.09 | 11.56 | 11.69 | 43.02 | Complete |
| 7 | Main | Default | 961336 | 675.83 | 417.95 | 344.14 | 25.08 | 25.14 | 61.67 | Complete |

**Follow default only.** The separate four-minute block at indexes 4–7 is complete. Each arm ran twice. These descriptive changes concern only this selection. The overall job failed. Aggregate routes in main / candidate counted 2 / 0. An aggregate is accepted only for main following the system default with exactly the expected input as its sole source.

| Metric | Main → candidate for complete block |
| --- | ---: |
| Open ms elapsed | 149.375 → 99.196 (-33.6%) |
| Sealed frames | 961336.000 → 962986.500 (+0.2%) |
| Active per minute · CPU ms | 647.798 → 478.650 (-26.1%) |
| Active per minute · Interrupt wakes | 417.462 → 438.853 (+5.1%) |
| Active per minute · Package wakes | 331.675 → 342.106 (+3.1%) |
| Active per minute · Physical footprint MiB | 25.135 → 11.564 (-54.0%) |
| Active per minute · Lifetime peak MiB | 25.166 → 11.674 (-53.6%) |
| Active per minute · RSS MiB | 61.672 → 42.992 (-30.3%) |
| Active per minute · Disk read MiB | 0.000 → 0.000 (—) |
| Active per minute · Disk written MiB | 0.000 → 0.000 (—) |
| Opening to four seconds after cancel · CPU ms | 731.286 → 545.205 (-25.4%) |
| Opening to four seconds after cancel · Interrupt wakes | 424.000 → 445.500 (+5.1%) |
| Opening to four seconds after cancel · Package wakes | 335.500 → 345.000 (+2.8%) |
| Opening to four seconds after cancel · Physical footprint MiB | 23.588 → 15.166 (-35.7%) |
| Opening to four seconds after cancel · Lifetime peak MiB | 25.166 → 15.205 (-39.6%) |
| Opening to four seconds after cancel · RSS MiB | 60.203 → 46.688 (-22.5%) |
| Opening to four seconds after cancel · Disk read MiB | 0.02734 → 0.00000 (-100.0%) |
| Opening to four seconds after cancel · Disk written MiB | 0.000 → 0.000 (—) |

### [150986049985](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049985) · failure · db44d0ec6a4c

Accepted minutes with resource records on main / candidate were 3 / 4. No imputation for failed minutes.

Incomplete launches remain in the schedule. A fault can include pre-failure CPU and wakeups. They cannot be credited as successful work. CPU and wakeups are scaled to one minute. Memory shows the endpoint of the minute and lifetime peak. A dash means no measurement. The energy counter gave no usable signal. There is no percentage comparison across an incomplete schedule.

| Index | Arm | Selection | Frames | CPU ms | Interrupt wakes | Package wakes | Physical MiB | Peak MiB | RSS MiB | Outcome |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Main | Pinned | 0 | 103.65 | 412.01 | 87.79 | 13.64 | 13.75 | 50.17 | 5 markers, process status -5 |
| 1 | Candidate | Pinned | 962901 | 457.93 | 395.73 | 20.93 | 15.10 | 15.13 | 44.19 | Complete |
| 2 | Candidate | Pinned | 962048 | 442.77 | 438.31 | 71.89 | 11.45 | 11.58 | 42.94 | Complete |
| 3 | Main | Pinned | 961336 | 619.27 | 420.29 | 250.58 | 23.50 | 23.56 | 60.16 | Complete |
| 4 | Main | Default | 961336 | 698.34 | 397.00 | 276.30 | 25.03 | 25.03 | 61.56 | Complete |
| 5 | Candidate | Default | 960512 | 450.59 | 392.85 | 318.88 | 11.38 | 11.49 | 42.89 | Complete |
| 6 | Candidate | Default | 960512 | 440.41 | 440.91 | 349.93 | 11.41 | 11.56 | 42.94 | Complete |
| 7 | Main | Default | 959971 | 628.14 | 377.59 | 348.63 | 24.96 | 25.02 | 61.58 | Complete |

**Follow default only.** The separate four-minute block at indexes 4–7 is complete. Each arm ran twice. These descriptive changes concern only this selection. The overall job failed. Aggregate routes in main / candidate counted 2 / 0. An aggregate is accepted only for main following the system default with exactly the expected input as its sole source.

| Metric | Main → candidate for complete block |
| --- | ---: |
| Open ms elapsed | 113.667 → 85.596 (-24.7%) |
| Sealed frames | 960653.500 → 960512.000 (-0.0%) |
| Active per minute · CPU ms | 663.241 → 445.498 (-32.8%) |
| Active per minute · Interrupt wakes | 387.296 → 416.878 (+7.6%) |
| Active per minute · Package wakes | 312.464 → 334.401 (+7.0%) |
| Active per minute · Physical footprint MiB | 24.994 → 11.392 (-54.4%) |
| Active per minute · Lifetime peak MiB | 25.025 → 11.525 (-53.9%) |
| Active per minute · RSS MiB | 61.570 → 42.914 (-30.3%) |
| Active per minute · Disk read MiB | 0.00000 → 0.03319 (—) |
| Active per minute · Disk written MiB | 0.000 → 0.000 (—) |
| Opening to four seconds after cancel · CPU ms | 723.736 → 496.124 (-31.4%) |
| Opening to four seconds after cancel · Interrupt wakes | 393.500 → 421.500 (+7.1%) |
| Opening to four seconds after cancel · Package wakes | 317.000 → 337.500 (+6.5%) |
| Opening to four seconds after cancel · Physical footprint MiB | 23.447 → 15.049 (-35.8%) |
| Opening to four seconds after cancel · Lifetime peak MiB | 25.025 → 15.080 (-39.7%) |
| Opening to four seconds after cancel · RSS MiB | 60.109 → 46.625 (-22.4%) |
| Opening to four seconds after cancel · Disk read MiB | 0.00781 → 0.03320 (+325.2%) |
| Opening to four seconds after cancel · Disk written MiB | 0.000 → 0.000 (—) |

## Generated speech through the driver

The fixture sends an exact float payload inside a longer capture. A 1 under exact speech means that the stored payload matched byte for byte with the expected padding checks. A 1 under packet match means that the delivered capture equaled the independent buffer of received packets. Blank values indicate missing evidence. Paired tests include the original main implementation. Separate source audits instrument only the candidate, alternating direct and Audio Unit paths. Instrumented costs are excluded from the silent comparison.


### [150907699792](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699792) · failure · c74c77011845

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 1 | Candidate | — | 962560 | 888231 | 8000 | 66329 | 1 | — | — | — | — |
| 2 | Candidate | — | 960512 | 888231 | 8000 | 64281 | 1 | — | — | — | — |
| 3 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 4 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 5 | Candidate | — | 961536 | 888231 | 8000 | 65305 | 1 | — | — | — | — |
| 6 | Candidate | — | 961536 | 888231 | 8000 | 65305 | 1 | — | — | — | — |
| 7 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |

Recorded fault indexes 0, 3, 4, 7. A failed trial is never used for a CPU saving.

### [150907699968](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699968) · success · c74c77011845

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Candidate | Direct | 967680 | 888231 | 8000 | 71449 | 1 | 0 | 0 | 1 | — |
| 1 | Candidate | Audio Unit | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 2 | Candidate | Audio Unit | 960512 | 888231 | 8000 | 64281 | 1 | 0 | 0 | 1 | — |
| 3 | Candidate | Direct | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 4 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |
| 5 | Candidate | Audio Unit | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 6 | Candidate | Audio Unit | 960512 | 888231 | 8000 | 64281 | 1 | 0 | 0 | 1 | — |
| 7 | Candidate | Direct | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 8 | Candidate | Direct | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 9 | Candidate | Audio Unit | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 10 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 11 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |

### [150916309040](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309040) · success · 8db658c08d1c

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Candidate | Direct | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 1 | Candidate | Audio Unit | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 2 | Candidate | Audio Unit | 960512 | 888231 | 8000 | 64281 | 1 | 0 | 0 | 1 | — |
| 3 | Candidate | Direct | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 4 | Candidate | Direct | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 5 | Candidate | Audio Unit | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |
| 6 | Candidate | Audio Unit | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 7 | Candidate | Direct | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 8 | Candidate | Direct | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 9 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 10 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 11 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |

### [150934652023](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652023) · failure · a867d0340da7

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 1 | Candidate | — | 962560 | 888231 | 8000 | 66329 | 1 | — | — | — | — |
| 2 | Candidate | — | 962560 | 888231 | 8000 | 66329 | 1 | — | — | — | — |
| 3 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 4 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 5 | Candidate | — | 962048 | 888231 | 8000 | 65817 | 0 | — | — | — | Yes |
| 6 | Candidate | — | 960512 | 888231 | 8000 | 64281 | 1 | — | — | — | — |
| 7 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |

Recorded fault indexes 0, 3, 4, 5, 7. A failed trial is never used for a CPU saving.

### [150934651971](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651971) · failure · a867d0340da7

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Candidate | Direct | 963584 | 888231 | 8000 | 67353 | 1 | 0 | 0 | 1 | — |
| 1 | Candidate | Audio Unit | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 2 | Candidate | Audio Unit | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 3 | Candidate | Direct | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 4 | Candidate | Direct | 960000 | 888231 | 8000 | 63769 | 1 | 0 | 0 | 1 | — |
| 5 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 6 | Candidate | Audio Unit | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 7 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |
| 8 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |
| 9 | Candidate | Audio Unit | 960512 | 888231 | 8000 | 64281 | 1 | 0 | 0 | 1 | — |
| 10 | Candidate | Audio Unit | 960000 | 888231 | 8000 | 63769 | 1 | 0 | 0 | 1 | — |
| 11 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 0 | 1 | 1 | 1 | Yes |

Recorded fault indexes 11. A failed trial is never used for a CPU saving.

### [150986050196](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050196) · failure · db44d0ec6a4c

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 1 | Candidate | — | 961536 | 888231 | 8000 | 65305 | 1 | — | — | — | — |
| 2 | Candidate | — | 961024 | 888231 | 8000 | 64793 | 1 | — | — | — | — |
| 3 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 4 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |
| 5 | Candidate | — | 961536 | 888231 | 8000 | 65305 | 1 | — | — | — | — |
| 6 | Candidate | — | 961536 | 888231 | 8000 | 65305 | 1 | — | — | — | — |
| 7 | Main | — | 0 | 888231 | 0 | 0 | 0 | — | — | — | Yes |

Recorded fault indexes 0, 3, 4, 7. A failed trial is never used for a CPU saving.

### [150986050097](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050097) · success · db44d0ec6a4c

Generated speech only. Completion of the interval, packet agreement and a match to the full generated input are separate checks. Each index is a fresh launch.

| Index | Arm | Source path | Received | Expected payload | Leading frames | Trailing frames | Exact speech | Driver jumps | Render gaps | Packet match | Fault |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Candidate | Direct | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 1 | Candidate | Audio Unit | 961536 | 888231 | 8000 | 65305 | 1 | 0 | 0 | 1 | — |
| 2 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 3 | Candidate | Direct | 962048 | 888231 | 8000 | 65817 | 1 | 0 | 0 | 1 | — |
| 4 | Candidate | Direct | 960512 | 888231 | 8000 | 64281 | 1 | 0 | 0 | 1 | — |
| 5 | Candidate | Audio Unit | 960000 | 888231 | 8000 | 63769 | 1 | 0 | 0 | 1 | — |
| 6 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 7 | Candidate | Direct | 960512 | 888231 | 8000 | 64281 | 1 | 0 | 0 | 1 | — |
| 8 | Candidate | Direct | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 9 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 10 | Candidate | Audio Unit | 962560 | 888231 | 8000 | 66329 | 1 | 0 | 0 | 1 | — |
| 11 | Candidate | Direct | 961024 | 888231 | 8000 | 64793 | 1 | 0 | 0 | 1 | — |

For much longer generated speech sessions, see [endurance](endurance.md). An observed insertion can correctly contain the transcription of a damaged input. A receipt alone cannot certify the input.
