# What the app can safely restore

[Review](../../VERIFICATION.md) · [Outcome audit](checks.md) · [Focus and delivery](delivery.md) · [Investigation record](studies/players.md)

The revisions were tested on disposable hosted Macs with **silent fixtures only**. The earliest results are for the integrated control before simplification. The two subsequent complete runs use the same production tree. For any incomplete step, a dash means the measurement was unavailable. A job can fail before any actual playback state could be checked.

## Media

The [Apple Event check](../../scripts/players/Observe.swift) uses silent player stand-ins, two bundle IDs and a preflight that will never ask to elevate access. Registration, authorization, sending an event and confirming its result are separate. Preflight in `silent-players` uses bundle ID and process ID in that order. Code −1744 means interaction would be required. Zero in the authorization column means the production adapter did not obtain authorization. `local-events` uses the local sender arrangement and can still lack authorization. It does not make the two external preflight calls.

| Job · build | Variant | Targets per invocation | Preflight results | Authorization | Transport cases checked |
| --- | ---: | ---: | ---: | ---: | ---: |
| [150907699654](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699654) · failure · c74c7701 | silent-players | [2] | [-1744, -1744] [-1744, -1744] | [0, 0] | — |
| [150907699664](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699664) · failure · c74c7701 | local-events | [1] [1] | — | [0] [0] | — |
| [150907699674](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699674) · success · c74c7701 | player-descriptors | [1] [1] | — | [1] [1] | 48/48 |
| [150934652007](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652007) · failure · a867d034 | silent-players | [2] | [-1744, -1744] [-1744, -1744] | [0, 0] | — |
| [150934652014](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652014) · failure · a867d034 | local-events | [1] [1] | — | [0] [0] | — |
| [150934652063](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652063) · success · a867d034 | player-descriptors | [1] [1] | — | [1] [1] | 48/48 |
| [150986050144](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050144) · failure · db44d0ec | silent-players | [2] | [-1744, -1744] [-1744, -1744] | [0, 0] | — |
| [150986050056](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050056) · failure · db44d0ec | local-events | [1] [1] | — | [0] [0] | — |
| [150986050044](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050044) · success · db44d0ec | player-descriptors | [1] [1] | — | [1] [1] | 48/48 |

`player-descriptors` uses an [in-process test transport](../../scripts/players/run.sh). Its synthetic authorization only applies to the fixture. It exercises real descriptor encoding and observed player state in a test double. The 24 cases in each of two invocations include replacement, manual intervention, repeated stop, player exit and a lost response. Checks compare command counts **and** the observed end state. The handoff and last-moment disruption tests run in addition. [Player discovery delays](../../scripts/players/preflight.sh) have three distinct controls for serial probes, cancellation and blocked restoration.

| Job · build | Handoffs passed | Address or intent interruption passed | Companion job | Blocked / challenged | Cancel checks |
| --- | ---: | ---: | ---: | ---: | ---: |
| [150907699674](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699674) · success · c74c7701 | 4/4 | 10/10 | [150907702171](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702171) · success | [[0, 12], [12, 12], [0, 12], [0, 12]] | [[2, 0], [2, 0], [2, 0]] |
| [150934652063](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652063) · success · a867d034 | 4/4 | 10/10 | [150934652027](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652027) · success | [[0, 12], [12, 12], [0, 12], [0, 12]] | [[2, 0], [2, 0], [2, 0]] |
| [150986050044](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050044) · success · db44d0ec | 4/4 | 10/10 | [150986050159](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050159) · success | [[0, 12], [12, 12], [0, 12], [0, 12]] | [[2, 0], [2, 0], [2, 0]] |

Each `independent.blocked` pair counts a late response over 12 forced delays to the other player. A deliberate serial implementation is expected to miss **all** 12. The [script](../../scripts/players/independent.sh) also builds with the thread sanitizer. The cancel check unblocks waiting operations and verifies that two permission queries can finish after cancellation without an effect.

These tests establish how LightTTS responds to a refusing, delayed or stale player. They cannot determine how often real Music, Spotify or a Bluetooth device honors a request, nor can the app observe a user changing the same transport without any intervening observable signal. Keep the [portable ownership cases](reliability.md), [volume tests](studies/routes.md#levels) and [permission limits](studies/players.md#permissions) distinct.

## Clipboard

The [clipboard race](../../Tests/Hosted/ClipboardRace.swift) covers the general and a unique pasteboard, restore on and off, both history settings and five competing publication cases, repeated five times. Tests use generated values. Publication failures must leave the next deliberate write possible. Four groups of 32 writers test waiting for a prior receipt during repeated cancellation. The preflight cases include an unreadable snapshot, rejected text or privacy markers, and the empty-board path. A preflight failure must not replace the board.

| Job · build | OS | Cases / bad | Rejected writes recovered | Restart waiters | Preflights checked / expected |
| --- | ---: | ---: | ---: | ---: | ---: |
| [150907699884](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699884) · success · c74c7701 | macos-15 | 200 / 0 | 16 | 128 | 10 / 10 |
| [150907699889](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699889) · success · c74c7701 | macos-26 | 200 / 0 | 16 | 128 | 10 / 10 |
| [150934652097](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652097) · success · a867d034 | macos-15 | 200 / 0 | 16 | 128 | 10 / 10 |
| [150934652194](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652194) · success · a867d034 | macos-26 | 200 / 0 | 16 | 128 | 10 / 10 |
| [150986050211](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050211) · success · db44d0ec | macos-15 | 200 / 0 | 16 | 128 | 10 / 10 |
| [150986050311](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050311) · success · db44d0ec | macos-26 | 200 / 0 | 16 | 128 | 10 / 10 |

The [rollback fixture](../../scripts/clipboard/RestoreFault.swift) interrupts publication and restoration, checks original typed representations and later ownership, and bounds the number of write attempts. The [focus tests](delivery.md) validate the receiving control, including withholding Return on ambiguity.

| Job · build | Cases checked | Failures |
| --- | ---: | ---: |
| [150907702080](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702080) · success · c74c7701 | 32/32 | 0 |
| [150934652100](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652100) · success · a867d034 | 32/32 | 0 |
| [150986050220](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050220) · success · db44d0ec | 32/32 | 0 |

## Measuring clipboard memory

[Repeated fixture](../../scripts/clipboard/BoardCost.swift) · [Observer](../../scripts/clipboard/steps.py) · [Earlier clipboard experiments](studies/insertion.md#board)

The integrated control's [first job](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702186) exited 1 before producing any samples. I reproduced this locally. [The earlier trace integration](https://github.com/imraghavojha/lightstt/commit/c6fe88163e6214a0e04b7a865924f9b847fc97ab) added an owner to the restore method. The benchmark used a local variable as a replacement location. Only the newer [staged preparation control](../../Tests/Controls/ClipboardSession.before-pool.txt) and the candidate have that variable. The historical [heap control](../../Tests/Controls/ClipboardSession.before-preparation.txt) does not. The original installer produced no observer on that arm, and its presence check exited 1. The Linux test previously checked only the stage locations. This was a harness failure. No memory or correctness claim follows from those failed jobs.

The [test-only repair](https://github.com/imraghavojha/lightstt/commit/cdecc90daa90a61008e56c92e236642c240ab157) measures the complete restore method on both sides, preserving the pinned source of each control. It requires one declaration and two fresh samples per cycle. It rejects a second entry or a missing sample. [Linux preparation](../../scripts/fixture-tests.py) exercises the same source generator on both controls and the current source and rejects both a missing and an ambiguous declaration. The 10 detailed locations in the separate stage experiment remain checked substitutions specific to a disposable copy. Stale locations fail by number. No probe is built into the app.

| Job | Repeated cycles measured | Heap checkpoints | Stage job | Stage samples |
| --- | ---: | ---: | ---: | ---: |
| [150907702186](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702186) · failure | 0 | 0 | [150907702250](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702250) · success | 320 |
| [150934652104](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652104) · failure | 0 | 0 | [150934652088](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652088) · success | 320 |
| [150953928698](https://github.com/imraghavojha/lightstt/actions/runs/49074044623/job/150953928698) · success | 96 | 304 | [150953928668](https://github.com/imraghavojha/lightstt/actions/runs/49074044623/job/150953928668) · success | 320 |
| [150986050218](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050218) · failure | 7 | 24 | [150986050363](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050363) · success | 320 |

A private, named board is seeded and checked by an independent process at every cycle. Each comparison uses 12 cycles in one process per arm and layout. Only the test process enables or disables the large allocation cache. The shipped application keeps normal allocator policy. The 16-item layout uses 2 MiB per item less the item index in bytes. The one-item layout uses 8 MiB. CPU columns report the median across cycles. Restoration is included in whole-cycle CPU. Seed and independent verification are outside that measured call. The remaining columns show absolute end values in MiB after releasing the board and waiting two seconds. The peak is a process lifetime high water. Allocator bytes in use exclude retained free pages.

### [150953928698](https://github.com/imraghavojha/lightstt/actions/runs/49074044623/job/150953928698) · cdecc90daa90 · frozen control → candidate

| Items | Large cache | CPU ms | Restore CPU ms | Footprint | Peak | RSS | Heap in use |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 | Default | 49.515 → 48.600 (-1.8%) | 28.098 → 27.898 (-0.7%) | 72.470 → 72.408 (-0.1%) | 104.486 → 74.408 (-28.8%) | 98.062 → 98.078 (+0.0%) | 1.058 → 1.054 (-0.4%) |
| 16 | Off | 54.672 → 54.306 (-0.7%) | 29.757 → 31.297 (+5.2%) | 6.345 → 6.252 (-1.5%) | 102.205 → 72.142 (-29.4%) | 98.031 → 97.938 (-0.1%) | 1.053 → 1.056 (+0.3%) |
| 1 | Default | 15.562 → 15.462 (-0.6%) | 6.000 → 5.285 (-11.9%) | 22.095 → 22.111 (+0.1%) | 30.095 → 30.111 (+0.1%) | 47.766 → 47.719 (-0.1%) | 1.023 → 1.020 (-0.3%) |
| 1 | Off | 14.390 → 14.498 (+0.8%) | 6.857 → 6.417 (-6.4%) | 6.033 → 5.892 (-2.3%) | 30.033 → 29.892 (-0.5%) | 31.766 → 31.625 (-0.4%) | 1.028 → 1.013 (-1.4%) |

The [final failure](findings.md#the-final-clipboard-memory-job-trapped-on-the-historical-control) occurred during the historical control’s eighth cycle after both restore markers had been observed. Seven complete intervals are retained, but no paired results can be derived. The table above gives the independent successful targeted run only. The separate ten-stage trace uses a different earlier implementation. See `board.point` and `board.cost` in the [archive](archive/README.md) by job ID. Repeated and stage samples cannot be combined into a single time series. The final process-level cost of dictation is in the [paired results](performance/README.md).

## History and recovery

The [fixed WAV round trip](../../Tests/Hosted/AudioRoundTrip.swift) saves known PCM with distinct endpoint samples. It reads the same files with the [original main reader](../../scripts/hosted/roundtrip.sh) and the candidate. Counts charge one mismatch per wrong floating-point bit pattern plus one per missing or excess sample, repeated over every read. The size columns show the last read only. This is a file boundary test. Timing covers the reader call and excludes generation and the comparison itself. The candidate goes first, so the second reader can benefit from file cache. Timing columns give main → candidate and use the fixture's upper middle sample and nearest-rank p95.

### [150907699735](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699735) · success · c74c7701

| Input frames | Reads each | Last main | Last candidate | Main mismatches | Candidate mismatches | p50 ms | p95 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 160 | 60 | 160 | 160 | 0 | 0 | 0.05817 → 0.01600 (-72.5%) | 0.32721 → 0.03729 (-88.6%) |
| 1,024 | 60 | 1,024 | 1,024 | 0 | 0 | 0.06758 → 0.01754 (-74.0%) | 0.18450 → 0.09346 (-49.3%) |
| 16,383 | 60 | 16,373 | 16,383 | 600 | 0 | 0.07150 → 0.02187 (-69.4%) | 0.12808 → 0.12150 (-5.1%) |
| 16,384 | 60 | 16,373 | 16,384 | 660 | 0 | 0.06313 → 0.01787 (-71.7%) | 0.09162 → 0.05900 (-35.6%) |
| 16,385 | 60 | 16,373 | 16,385 | 720 | 0 | 0.06296 → 0.01812 (-71.2%) | 0.09775 → 0.02337 (-76.1%) |
| 46,749 | 60 | 46,069 | 46,749 | 40,800 | 0 | 0.08158 → 0.02179 (-73.3%) | 0.12321 → 0.02733 (-77.8%) |
| 240,000 | 60 | 239,605 | 240,000 | 23,700 | 0 | 0.37467 → 0.04821 (-87.1%) | 4.48654 → 0.07633 (-98.3%) |
| 960,000 | 15 | 959,477 | 960,000 | 7,845 | 0 | 1.60671 → 0.32250 (-79.9%) | 3.20004 → 0.42600 (-86.7%) |
| 4,800,000 | 15 | 4,799,477 | 4,800,000 | 7,845 | 0 | 7.561 → 2.702 (-64.3%) | 8.038 → 3.129 (-61.1%) |

### [150934652124](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652124) · success · a867d034

| Input frames | Reads each | Last main | Last candidate | Main mismatches | Candidate mismatches | p50 ms | p95 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 160 | 60 | 160 | 160 | 0 | 0 | 0.04504 → 0.01554 (-65.5%) | 0.06142 → 0.03008 (-51.0%) |
| 1,024 | 60 | 1,024 | 1,024 | 0 | 0 | 0.04483 → 0.01542 (-65.6%) | 0.06425 → 0.02408 (-62.5%) |
| 16,383 | 60 | 16,373 | 16,383 | 600 | 0 | 0.07329 → 0.01833 (-75.0%) | 0.12758 → 0.02504 (-80.4%) |
| 16,384 | 60 | 16,373 | 16,384 | 660 | 0 | 0.07087 → 0.01821 (-74.3%) | 0.09167 → 0.02712 (-70.4%) |
| 16,385 | 60 | 16,373 | 16,385 | 720 | 0 | 0.08471 → 0.01808 (-78.7%) | 0.15358 → 0.02196 (-85.7%) |
| 46,749 | 60 | 46,069 | 46,749 | 40,800 | 0 | 0.09175 → 0.02221 (-75.8%) | 0.15092 → 0.05733 (-62.0%) |
| 240,000 | 60 | 239,605 | 240,000 | 23,700 | 0 | 0.37425 → 0.04833 (-87.1%) | 0.44058 → 0.06621 (-85.0%) |
| 960,000 | 15 | 959,477 | 960,000 | 7,845 | 0 | 1.55283 → 0.30125 (-80.6%) | 1.69333 → 0.57992 (-65.8%) |
| 4,800,000 | 15 | 4,799,477 | 4,800,000 | 7,845 | 0 | 8.155 → 2.835 (-65.2%) | 10.177 → 6.107 (-40.0%) |

### [150986050291](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050291) · success · db44d0ec

| Input frames | Reads each | Last main | Last candidate | Main mismatches | Candidate mismatches | p50 ms | p95 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 160 | 60 | 160 | 160 | 0 | 0 | 0.05404 → 0.01717 (-68.2%) | 0.08500 → 0.04121 (-51.5%) |
| 1,024 | 60 | 1,024 | 1,024 | 0 | 0 | 0.06087 → 0.04838 (-20.5%) | 0.17638 → 0.07879 (-55.3%) |
| 16,383 | 60 | 16,373 | 16,383 | 600 | 0 | 0.08050 → 0.02025 (-74.8%) | 0.10471 → 0.04550 (-56.5%) |
| 16,384 | 60 | 16,373 | 16,384 | 660 | 0 | 0.07396 → 0.03250 (-56.1%) | 0.09229 → 0.11296 (+22.4%) |
| 16,385 | 60 | 16,373 | 16,385 | 720 | 0 | 0.07679 → 0.02208 (-71.2%) | 0.09329 → 0.03596 (-61.5%) |
| 46,749 | 60 | 46,069 | 46,749 | 40,800 | 0 | 0.10079 → 0.02225 (-77.9%) | 0.37075 → 0.04333 (-88.3%) |
| 240,000 | 60 | 239,605 | 240,000 | 23,700 | 0 | 0.49492 → 0.04917 (-90.1%) | 0.65450 → 0.09033 (-86.2%) |
| 960,000 | 15 | 959,477 | 960,000 | 7,845 | 0 | 2.16200 → 0.47046 (-78.2%) | 2.75163 → 0.64013 (-76.7%) |
| 4,800,000 | 15 | 4,799,477 | 4,800,000 | 7,845 | 0 | 10.404 → 2.197 (-78.9%) | 15.827 → 3.066 (-80.6%) |

### Streaming each recording to its destination

The [archive check](../../scripts/compare-archive.sh) uses the original processing and WAV code from main against current code with the same persistence layer. The [workload](../../Tests/Hosted/ArchiveComparison.swift) computes segments, removes silence without normalizing, and writes the original generated PCM and an empty index. Each length includes 71 additional samples at 16 kHz. Each process must save successfully on every iteration, match the aggregate count and reproduce the original file bytes on its last iteration. Separate checks compare sample bits, empty and unusual values, and recovery after a partial write.

Each row uses four fresh processes ordered original, current, current, original. Values show the **mean of two process summaries per arm**, including the two p50s and two p95s. This does not reconstruct a pooled p95. The [sampler](../../scripts/lab/archive.py) excludes input preparation and final file validation. It records peak physical minus initial physical in MiB, CPU per save in ms and disk writes per save in MiB. All times are ms. These runs omit the rest of the app and inference.

#### [150907699658](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699658) · success · c74c7701

| Seconds | Saves per process | p50 | p95 | CPU | Added peak | Writes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 | 80 | 0.76050 → 0.65900 (-13.3%) | 1.452 → 1.456 (+0.2%) | 0.59105 → 0.60320 (+2.1%) | 1.13300 → 0.69550 (-38.6%) | 0.18750 → 0.18750 (+0.0%) |
| 15 | 40 | 1.613 → 1.054 (-34.6%) | 2.485 → 1.461 (-41.2%) | 1.23290 → 0.96355 (-21.8%) | 3.891 → 1.547 (-60.2%) | 0.92190 → 0.92190 (+0.0%) |
| 60 | 24 | 4.357 → 2.249 (-48.4%) | 5.652 → 3.334 (-41.0%) | 3.363 → 2.027 (-39.7%) | 13.883 → 4.227 (-69.6%) | 3.668 → 3.668 (+0.0%) |
| 300 | 10 | 19.596 → 8.998 (-54.1%) | 28.306 → 47.241 (+66.9%) | 15.425 → 8.354 (-45.8%) | 61.133 → 18.805 (-69.2%) | 18.316 → 18.316 (+0.0%) |
| 900 | 6 | 51.325 → 26.324 (-48.7%) | 88.578 → 61.950 (-30.1%) | 50.396 → 24.565 (-51.3%) | 206.438 → 55.266 (-73.2%) | 54.938 → 54.938 (+0.0%) |

#### [150934652162](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652162) · success · a867d034

| Seconds | Saves per process | p50 | p95 | CPU | Added peak | Writes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 | 80 | 2.104 → 1.661 (-21.1%) | 4.958 → 3.170 (-36.1%) | 1.514 → 1.284 (-15.2%) | 1.15650 → 0.65600 (-43.3%) | 0.18750 → 0.18750 (+0.0%) |
| 15 | 40 | 3.520 → 2.336 (-33.7%) | 6.029 → 5.950 (-1.3%) | 2.522 → 2.073 (-17.8%) | 3.938 → 1.571 (-60.1%) | 0.92190 → 0.92190 (+0.0%) |
| 60 | 24 | 7.408 → 3.934 (-46.9%) | 10.822 → 7.373 (-31.9%) | 5.531 → 3.608 (-34.8%) | 13.899 → 4.227 (-69.6%) | 3.668 → 3.668 (+0.0%) |
| 300 | 10 | 29.138 → 14.762 (-49.3%) | 48.644 → 85.101 (+74.9%) | 22.371 → 13.072 (-41.6%) | 61.188 → 18.797 (-69.3%) | 18.316 → 18.316 (+0.0%) |
| 900 | 6 | 76.592 → 45.764 (-40.3%) | 185.688 → 55.044 (-70.4%) | 68.120 → 31.625 (-53.6%) | 206.501 → 55.266 (-73.2%) | 54.938 → 54.938 (+0.0%) |

#### [150986050314](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050314) · success · db44d0ec

| Seconds | Saves per process | p50 | p95 | CPU | Added peak | Writes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 | 80 | 2.476 → 2.162 (-12.7%) | 5.925 → 4.374 (-26.2%) | 2.087 → 2.013 (-3.5%) | 1.16400 → 0.65600 (-43.6%) | 0.18750 → 0.18750 (+0.0%) |
| 15 | 40 | 3.573 → 2.532 (-29.1%) | 5.895 → 4.266 (-27.6%) | 2.886 → 2.212 (-23.4%) | 3.938 → 1.562 (-60.3%) | 0.92190 → 0.92190 (+0.0%) |
| 60 | 24 | 7.264 → 5.135 (-29.3%) | 10.105 → 7.540 (-25.4%) | 5.644 → 4.637 (-17.8%) | 13.914 → 4.242 (-69.5%) | 3.668 → 3.668 (+0.0%) |
| 300 | 10 | 41.028 → 15.809 (-61.5%) | 67.751 → 111.305 (+64.3%) | 37.629 → 14.547 (-61.3%) | 61.172 → 18.773 (-69.3%) | 18.316 → 18.316 (+0.0%) |
| 900 | 6 | 139.483 → 51.382 (-63.2%) | 432.503 → 126.772 (-70.7%) | 158.912 → 41.523 (-73.9%) | 206.501 → 55.281 (-73.2%) | 54.938 → 54.938 (+0.0%) |

The [index comparison](../../scripts/lab/index.py) measures saving a fixed number of entries while changing the newest entry and periodically changing the exact Unicode representation. Stock uses a full JSON encode and atomic write. Verified reuses checked records. Each job runs stock, verified, verified and stock in fresh processes. Each cell shows the two-run average for each strategy and the relative change. First and warm times are wall time, warm excludes the first save and reports the per-process median. CPU per save includes setup inside the counter bracket. The last column measures the change in physical footprint between samples, excluding the rest of the application. A difference near zero or negative makes ratios unstable. Positive repeat counts use patterned text. Negative counts select the alternate synthetic data. The [fixture](../../Tests/Hosted/IndexComparison.swift) verifies the resulting records.

| Job · build | Records | Repeats | Saves per run | First ms | Warm ms | CPU ms/save | Footprint change MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699808](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699808) · success · c74c7701 | 10 | 3 | 60 | 1.298 → 1.019 (-21.5%) | 0.56400 → 0.24650 (-56.3%) | 0.55750 → 0.30550 (-45.2%) | 0.83600 → 1.09400 (+30.9%) |
| [150907699808](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699808) · success · c74c7701 | 100 | 4 | 40 | 4.630 → 4.935 (+6.6%) | 4.07200 → 0.53000 (-87.0%) | 3.86400 → 0.70700 (-81.7%) | 1.820 → 1.328 (-27.0%) |
| [150907699808](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699808) · success · c74c7701 | 500 | 4 | 40 | 17.749 → 18.130 (+2.1%) | 16.122 → 1.138 (-92.9%) | 16.154 → 1.652 (-89.8%) | 5.797 → 1.547 (-73.3%) |
| [150907699808](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699808) · success · c74c7701 | 500 | 100 | 12 | 32.369 → 36.904 (+14.0%) | 27.843 → 5.223 (-81.2%) | 27.804 → 7.588 (-72.7%) | 19.242 → 1.375 (-92.9%) |
| [150907699808](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699808) · success · c74c7701 | 500 | -100 | 12 | 32.111 → 36.800 (+14.6%) | 28.821 → 6.114 (-78.8%) | 28.645 → 8.332 (-70.9%) | 21.273 → 1.297 (-93.9%) |
| [150934652137](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652137) · success · a867d034 | 10 | 3 | 60 | 1.772 → 1.425 (-19.6%) | 0.77150 → 0.37200 (-51.8%) | 0.75600 → 0.46550 (-38.4%) | 0.77350 → 1.07050 (+38.4%) |
| [150934652137](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652137) · success · a867d034 | 100 | 4 | 40 | 5.137 → 4.920 (-4.2%) | 3.98050 → 0.64450 (-83.8%) | 3.83200 → 0.79050 (-79.4%) | 1.727 → 1.297 (-24.9%) |
| [150934652137](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652137) · success · a867d034 | 500 | 4 | 40 | 19.607 → 21.810 (+11.2%) | 18.962 → 2.105 (-88.9%) | 18.749 → 2.527 (-86.5%) | 5.438 → 1.516 (-72.1%) |
| [150934652137](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652137) · success · a867d034 | 500 | 100 | 12 | 41.703 → 47.441 (+13.8%) | 33.652 → 7.271 (-78.4%) | 33.206 → 10.666 (-67.9%) | 17.688 → 1.367 (-92.3%) |
| [150934652137](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652137) · success · a867d034 | 500 | -100 | 12 | 43.079 → 41.186 (-4.4%) | 35.875 → 7.131 (-80.1%) | 34.436 → 10.139 (-70.6%) | 19.735 → 1.266 (-93.6%) |
| [150986050203](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050203) · success · db44d0ec | 10 | 3 | 60 | 1.302 → 1.290 (-0.9%) | 0.56800 → 0.26600 (-53.2%) | 0.55200 → 0.31900 (-42.2%) | 0.78100 → 0.98450 (+26.1%) |
| [150986050203](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050203) · success · db44d0ec | 100 | 4 | 40 | 4.519 → 5.352 (+18.4%) | 4.06900 → 0.54600 (-86.6%) | 4.34000 → 0.82150 (-81.1%) | 1.781 → 1.227 (-31.1%) |
| [150986050203](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050203) · success · db44d0ec | 500 | 4 | 40 | 17.390 → 23.382 (+34.5%) | 16.226 → 1.990 (-87.7%) | 17.404 → 2.678 (-84.6%) | 5.500 → 1.406 (-74.4%) |
| [150986050203](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050203) · success · db44d0ec | 500 | 100 | 12 | 41.680 → 35.328 (-15.2%) | 30.881 → 6.509 (-78.9%) | 31.159 → 8.704 (-72.1%) | 17.750 → 1.289 (-92.7%) |
| [150986050203](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050203) · success · db44d0ec | 500 | -100 | 12 | 30.881 → 34.892 (+13.0%) | 29.756 → 4.949 (-83.4%) | 30.242 → 7.471 (-75.3%) | 17.734 → 1.297 (-92.7%) |

The [Quit alert test](../../scripts/hosted/quit-alert.sh) opens the dialogs with failed storage and exercises both recovery and explicit discard. It then reintroduces an extra flush. Only the specific write-after-discard assertion in the disposable build counts as detecting that defect. `quit-safety` separately exercises the controller and history tests. See [interrupted writes](studies/storage.md), [blocked shutdown](studies/windows.md#delayed) and [switching during work](performance/switching.md).

| Job · build | Recovered through final step | Discard through final step | Independent quit and history |
| --- | ---: | ---: | ---: |
| [150907699938](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699938) · success · c74c7701 | Yes | Yes | [150907699899](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699899) · success |
| [150934652139](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652139) · success · a867d034 | Yes | Yes | [150934652116](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652116) · success |
| [150986050167](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050167) · success · db44d0ec | Yes | Yes | [150986050303](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050303) · success |
