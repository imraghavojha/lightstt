# Virtual input over repeated sessions

[Review handoff](../../../VERIFICATION.md) · [How to read the raw rows](../archive/README.md) · [Microphone experiments](../studies/routes.md#evidence)

These are long-running virtual-input observations on different Apple Silicon guests. A successful text comparison with an independent decoder working on the same captured bytes can coexist with missing source audio. A mismatch with the generated source is a failure, including when the resulting text looks correct. The calculations below keep every recorded take, including damaged takes, and do not change the test result.

The input is 16 kHz. A 512-frame change is 32 ms. The fixture triggers the app using real shortcut events in the guest. It requires no delivered value or new Library entry on a cancel, an independent display receipt and byte-for-byte matching saved text on a completed take, and exact recovery of the original sample sequence with only silent padding. Memory values are MiB. The sum of process high-water marks bounds simultaneous usage from above. External counters cover the app and worker through the last in-app checkpoint, including time between requests. They exclude the editor, VM audio service, post-quit reference pass and off-process memory inspection. Hardware energy was unavailable. Counts from these separate stress workloads must not be used for the fixed-input release targets.

Each table uses the retained `mic.take`, `mic.bytes`, `mic.offsets`, `mic.cancel`, `mic.driver`, `mic.interval` and `mic.lifetime` records. Where present, `census.verified` follows independent replay of the archived PCM and precedes the final source-integrity assertion. A missing `mic.totals` or nonzero job result remains a failure. Snapshot slopes are descriptive, including on failed runs. The automated end-of-job audit requires all input checks to pass first.

## [session-growth 150817708522](https://github.com/imraghavojha/lightstt/actions/runs/49031929390/job/150817708522) · failure · [8715a9ec990e](https://github.com/imraghavojha/lightstt/commit/8715a9ec990e6f47301abd2bfa62ed60e212fb2a)

1,500 interactions over 140.66 minutes. There were 1,200 visible receipts with matching archived text and 300 verified cancellations. 4 captured utterances differed from the input. These observations were taken before the overall job verdict.
Independent inference from the archived PCM confirmed 1,200 delivered results. The app used 1 inference worker. The completeness check found 4 input failures including edge-silence checks.

The driver recorded 9 clock jumps in 157 checkpoints. The app logged a clock alert in 9 of those. The checkpoint set includes changes and periodic samples.

Changed input indexes were 400, 672, 1255, 1470.

| Take | Aligned start | Differing source end | Last nonzero shift | Shift ms | Zero run |
| --- | ---: | ---: | ---: | ---: | ---: |
| 400 | 38592 | 39103 | -512 | -32.0 | 0 |
| 672 | 0 | 191 | -192 | -12.0 | 0 |
| 1255 | 13504 | 14015 | -512 | -32.0 | 0 |
| 1470 | 27328 | 27839 | -512 | -32.0 | 0 |

The [discrepancy check](../../../scripts/virtual/speech.py) aligns at the first nonzero sample and compares the suffix from the last nonzero sample. Indices refer to the source after alignment. A shift of −512 and 512 differing positions are consistent with a missing 32 ms block. A gap that overlaps the leading silence can change the alignment. The zero run is measured at the first difference on the receiving side. Source clocks, the length of the sealed buffer and these payload offsets are different observations.

| Take | Generator match | App gap | App reset | Driver jumps | Driver net Δ frames |
| --- | ---: | ---: | ---: | ---: | ---: |
| 77 | Yes | 1 | 0 | 1 | 968 |
| 182 | Yes | 1 | 0 | 1 | 128 |
| 400 | No | 1 | 0 | 1 | 68 |
| 508 | Yes | 1 | 0 | 1 | 1676 |
| 672 | No | 1 | 0 | 1 | 764 |
| 1019 | Yes | 1 | 0 | 1 | 1964 |
| 1255 | No | 1 | 0 | 1 | 196 |
| 1438 | Yes | 1 | 0 | 1 | 684 |
| 1470 | No | 1 | 0 | 1 | 1092 |

### Observed timings in ms

| Stage | First | Warm p50 | Warm p95 |
| --- | ---: | ---: | ---: |
| Start to capture | 634.137 | 39.836 | 82.131 |
| Shortcut stop to display | 14166.404 | 902.849 | 1368.637 |
| App stop to display | 14154.363 | 897.403 | 1364.207 |
| Inference | 1973.439 | 857.231 | 1304.759 |
| Outside inference | 12180.924 | 35.496 | 91.968 |
| Capture stop | 26.881 | 4.378 | 23.338 |

### Process readings

| Interaction | Library entries | App footprint | Worker footprint | Total footprint | App RSS | Worker RSS | Total RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 8 | 12.3923 | 21.7226 | 34.1149 | 42.4375 | 1250.2969 | 1292.7344 |
| 200 | 160 | 13.4391 | 21.7226 | 35.1617 | 44.3281 | 1250.3438 | 1294.6719 |
| 400 | 320 | 13.8298 | 21.7382 | 35.5680 | 45.0938 | 1250.3594 | 1295.4531 |
| 600 | 480 | 14.0173 | 21.7382 | 35.7555 | 45.6094 | 1247.5625 | 1293.1719 |
| 630 | 500 | 14.0329 | 21.7695 | 35.8024 | 45.6406 | 1247.5781 | 1293.2187 |
| 700 | 500 | 14.1110 | 21.7382 | 35.8492 | 45.7812 | 1247.5469 | 1293.3281 |
| 800 | 500 | 14.2048 | 21.7851 | 35.9899 | 45.8750 | 1247.5938 | 1293.4688 |
| 1000 | 500 | 14.3923 | 21.7851 | 36.1774 | 46.0312 | 1247.6094 | 1293.6406 |
| 1200 | 500 | 14.5641 | 21.7538 | 36.3180 | 46.1875 | 1247.5156 | 1293.7031 |
| 1400 | 500 | 15.3923 | 21.7695 | 37.1617 | 46.6406 | 1247.5312 | 1294.1719 |
| 1500 | 500 | 15.5954 | 21.7695 | 37.3649 | 46.7031 | 1247.5469 | 1294.2500 |

| At last checkpoint | CPU s | Interrupt wakes | Package wakes | Lifetime peak footprint MiB | Disk read MiB | Disk written MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App | 106.134 | 10124 | 5830 | 15.939 | 15.012 | 604.301 |
| Helper | 948.841 | 1370 | 472 | 76.316 | 477.426 | 1168.594 |
| Total | 1054.974 | 11494 | 6302 | 92.256 | 492.438 | 1772.895 |

Trends use all 88 checkpoints with a full Library. Slope is the median pairwise change per 100 attempts. The growth screen compares the last eight groups of ten readings. A warning requires every consecutive median to increase by at least 0.01562 MiB. This screen does not establish a zero slope.

| With full Library | First | Last | Min | Max | Slope / 100 | Growth screen |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App footprint | 14.03290 | 15.59540 | 13.98602 | 15.59540 | 0.11718 | Review |
| Helper footprint | 21.76947 | 21.76947 | 21.73822 | 21.81635 | 0.00000 | No alert |
| Both footprint | 35.80237 | 37.36487 | 35.73987 | 37.36487 | 0.12211 | Review |
| App RSS | 45.64062 | 46.70312 | 45.64062 | 46.70312 | 0.09375 | No alert |
| Helper RSS | 1247.57812 | 1247.54688 | 1247.51562 | 1247.60938 | -0.00679 | No alert |
| Both RSS | 1293.21874 | 1294.25000 | 1293.20312 | 1294.25000 | 0.09153 | No alert |

| In full Library window | Descriptors min / max | Threads min / max |
| --- | ---: | ---: |
| App | 6 / 6 | 11 / 12 |
| Helper | 5 / 5 | 4 / 6 |

| Leak probe after | Exit code | Reported leaked allocations and bytes |
| --- | ---: | ---: |
| 100 | 1 | 288 / 14,400 |
| 700 | 1 | 288 / 14,400 |
| 1100 | 1 | 288 / 14,400 |
| 1500 | 1 | 288 / 14,400 |

## [session-growth 150862630392](https://github.com/imraghavojha/lightstt/actions/runs/49045751204/job/150862630392) · failure · [b009a54193d5](https://github.com/imraghavojha/lightstt/commit/b009a54193d5bed77eb240feae8002707415715e)

1,500 interactions over 134.20 minutes. There were 1,200 visible receipts with matching archived text and 300 verified cancellations. 3 captured utterances differed from the input. These observations were taken before the overall job verdict.
Independent inference from the archived PCM confirmed 1,200 delivered results. The app used 1 inference worker. The completeness check found 3 input failures including edge-silence checks.

The driver recorded 4 clock jumps in 153 checkpoints. The app logged a clock alert in 4 of those. The checkpoint set includes changes and periodic samples.

Changed input indexes were 407, 670, 849.

| Take | Aligned start | Differing source end | Last nonzero shift | Shift ms | Zero run |
| --- | ---: | ---: | ---: | ---: | ---: |
| 407 | 3264 | 3775 | -512 | -32.0 | 0 |
| 670 | 10944 | 11455 | -512 | -32.0 | 0 |
| 849 | 18112 | 18623 | -512 | -32.0 | 0 |

The [discrepancy check](../../../scripts/virtual/speech.py) aligns at the first nonzero sample and compares the suffix from the last nonzero sample. Indices refer to the source after alignment. A shift of −512 and 512 differing positions are consistent with a missing 32 ms block. A gap that overlaps the leading silence can change the alignment. The zero run is measured at the first difference on the receiving side. Source clocks, the length of the sealed buffer and these payload offsets are different observations.

| Take | Generator match | App gap | App reset | Driver jumps | Driver net Δ frames |
| --- | ---: | ---: | ---: | ---: | ---: |
| 407 | No | 1 | 0 | 1 | 468 |
| 670 | No | 1 | 0 | 1 | 188 |
| 849 | No | 1 | 0 | 1 | 596 |
| 1211 | Yes | 1 | 0 | 1 | 744 |

### Observed timings in ms

| Stage | First | Warm p50 | Warm p95 |
| --- | ---: | ---: | ---: |
| Start to capture | 747.887 | 32.529 | 54.655 |
| Shortcut stop to display | 5246.833 | 384.752 | 1242.429 |
| App stop to display | 5233.731 | 381.746 | 1232.690 |
| Inference | 775.735 | 362.105 | 1179.465 |
| Outside inference | 4457.996 | 19.016 | 56.441 |
| Capture stop | 76.698 | 2.188 | 11.235 |

### Process readings

| Interaction | Library entries | App footprint | Worker footprint | Total footprint | App RSS | Worker RSS | Total RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 8 | 12.3766 | 21.5663 | 33.9429 | 42.8438 | 1247.2969 | 1290.1406 |
| 200 | 160 | 13.1423 | 21.5975 | 34.7398 | 44.1562 | 1247.3906 | 1291.5469 |
| 400 | 320 | 13.3923 | 21.5975 | 34.9898 | 44.6250 | 1247.3906 | 1292.0156 |
| 600 | 480 | 13.4860 | 21.5819 | 35.0679 | 44.8750 | 1247.3750 | 1292.2500 |
| 630 | 500 | 13.5173 | 21.5819 | 35.0992 | 44.8750 | 1247.3750 | 1292.2500 |
| 700 | 500 | 13.4548 | 21.5663 | 35.0211 | 44.8750 | 1247.3750 | 1292.2500 |
| 800 | 500 | 13.3923 | 21.5819 | 34.9742 | 44.8750 | 1247.3750 | 1292.2500 |
| 1000 | 500 | 13.3766 | 21.5975 | 34.9742 | 44.8281 | 1247.3281 | 1292.1562 |
| 1200 | 500 | 13.5173 | 21.5819 | 35.0992 | 44.7500 | 1247.3125 | 1292.0625 |
| 1400 | 500 | 13.5173 | 21.5663 | 35.0836 | 44.7656 | 1247.3438 | 1292.1094 |
| 1500 | 500 | 13.5173 | 21.5663 | 35.0836 | 44.7500 | 1247.3594 | 1292.1094 |

| At last checkpoint | CPU s | Interrupt wakes | Package wakes | Lifetime peak footprint MiB | Disk read MiB | Disk written MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App | 82.403 | 9774 | 5990 | 13.892 | 21.066 | 602.992 |
| Helper | 639.846 | 1417 | 532 | 76.129 | 477.438 | 1168.594 |
| Total | 722.249 | 11191 | 6522 | 90.021 | 498.504 | 1771.586 |

Trends use all 88 checkpoints with a full Library. Slope is the median pairwise change per 100 attempts. The growth screen compares the last eight groups of ten readings. A warning requires every consecutive median to increase by at least 0.01562 MiB. This screen does not establish a zero slope.

| With full Library | First | Last | Min | Max | Slope / 100 | Growth screen |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App footprint | 13.51727 | 13.51727 | 13.37665 | 13.59540 | 0.00919 | No alert |
| Helper footprint | 21.58191 | 21.56628 | 21.56628 | 21.62878 | 0.00000 | No alert |
| Both footprint | 35.09918 | 35.08355 | 34.95855 | 35.19293 | 0.01116 | No alert |
| App RSS | 44.87500 | 44.75000 | 44.73438 | 44.93750 | -0.01776 | No alert |
| Helper RSS | 1247.37500 | 1247.35938 | 1247.29688 | 1247.40625 | 0.00000 | No alert |
| Both RSS | 1292.25000 | 1292.10938 | 1292.03126 | 1292.32812 | -0.02064 | No alert |

| In full Library window | Descriptors min / max | Threads min / max |
| --- | ---: | ---: |
| App | 6 / 6 | 11 / 13 |
| Helper | 5 / 5 | 4 / 6 |

| Leak probe after | Exit code | Reported leaked allocations and bytes |
| --- | ---: | ---: |
| 100 | 1 | 288 / 14,400 |
| 700 | 1 | 288 / 14,400 |
| 1100 | 1 | 288 / 14,400 |
| 1500 | 1 | 288 / 14,400 |

## [session-growth 150907699990](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699990) · failure · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

1,500 interactions over 133.72 minutes. There were 1,200 visible receipts with matching archived text and 300 verified cancellations. 4 captured utterances differed from the input. These observations were taken before the overall job verdict.
Independent inference from the archived PCM confirmed 1,200 delivered results. The app used 1 inference worker. The completeness check found 4 input failures including edge-silence checks.

The driver recorded 8 clock jumps in 156 checkpoints. The app logged a clock alert in 7 of those. The checkpoint set includes changes and periodic samples.

Changed input indexes were 138, 438, 895, 1342.

| Take | Aligned start | Differing source end | Last nonzero shift | Shift ms | Zero run |
| --- | ---: | ---: | ---: | ---: | ---: |
| 138 | 13504 | 14015 | -512 | -32.0 | 0 |
| 438 | 18624 | 19135 | -512 | -32.0 | 0 |
| 895 | 5312 | 5823 | -512 | -32.0 | 0 |
| 1342 | 192 | 703 | -512 | -32.0 | 0 |

The [discrepancy check](../../../scripts/virtual/speech.py) aligns at the first nonzero sample and compares the suffix from the last nonzero sample. Indices refer to the source after alignment. A shift of −512 and 512 differing positions are consistent with a missing 32 ms block. A gap that overlaps the leading silence can change the alignment. The zero run is measured at the first difference on the receiving side. Source clocks, the length of the sealed buffer and these payload offsets are different observations.

| Take | Generator match | App gap | App reset | Driver jumps | Driver net Δ frames |
| --- | ---: | ---: | ---: | ---: | ---: |
| 138 | No | 1 | 0 | 1 | 816 |
| 438 | No | 1 | 0 | 1 | 792 |
| 584 | Yes | 1 | 0 | 1 | 224 |
| 670 | Yes | 1 | 0 | 1 | 132 |
| 895 | No | 1 | 0 | 2 | 1764 |
| 1075 | Yes | 1 | 0 | 1 | 104 |
| 1342 | No | 1 | 0 | 1 | 1540 |

### Observed timings in ms

| Stage | First | Warm p50 | Warm p95 |
| --- | ---: | ---: | ---: |
| Start to capture | 436.712 | 33.708 | 56.134 |
| Shortcut stop to display | 5282.408 | 370.145 | 1164.165 |
| App stop to display | 5270.348 | 367.899 | 1156.369 |
| Inference | 906.656 | 348.842 | 1101.737 |
| Outside inference | 4363.692 | 18.279 | 62.088 |
| Capture stop | 18.937 | 2.187 | 11.779 |

### Process readings

| Interaction | Library entries | App footprint | Worker footprint | Total footprint | App RSS | Worker RSS | Total RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 8 | 12.4392 | 17.3319 | 29.7711 | 45.6094 | 1281.5156 | 1327.1250 |
| 200 | 160 | 13.1580 | 17.3475 | 30.5055 | 46.5781 | 1281.5156 | 1328.0937 |
| 400 | 320 | 13.3455 | 17.3475 | 30.6930 | 46.9375 | 1281.5000 | 1328.4375 |
| 600 | 480 | 13.3611 | 17.4725 | 30.8336 | 47.1719 | 1281.1875 | 1328.3594 |
| 630 | 500 | 13.3767 | 21.0975 | 34.4742 | 47.1406 | 1251.6406 | 1298.7812 |
| 700 | 500 | 13.3767 | 21.0975 | 34.4742 | 47.1406 | 1251.6875 | 1298.8281 |
| 800 | 500 | 13.3767 | 21.1132 | 34.4899 | 47.1406 | 1251.7031 | 1298.8437 |
| 1000 | 500 | 13.5017 | 21.2694 | 34.7711 | 46.7812 | 1249.8438 | 1296.6250 |
| 1200 | 500 | 13.5955 | 21.2382 | 34.8336 | 46.6719 | 1249.8125 | 1296.4844 |
| 1400 | 500 | 13.5955 | 21.2538 | 34.8492 | 46.6406 | 1249.8125 | 1296.4531 |
| 1500 | 500 | 13.6111 | 21.2225 | 34.8336 | 46.6562 | 1249.7969 | 1296.4531 |

| At last checkpoint | CPU s | Interrupt wakes | Package wakes | Lifetime peak footprint MiB | Disk read MiB | Disk written MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App | 86.818 | 9680 | 5805 | 13.955 | 18.070 | 603.008 |
| Helper | 610.541 | 1395 | 553 | 75.598 | 472.777 | 1168.594 |
| Total | 697.359 | 11075 | 6358 | 89.552 | 490.848 | 1771.602 |

Trends use all 88 checkpoints with a full Library. Slope is the median pairwise change per 100 attempts. The growth screen compares the last eight groups of ten readings. A warning requires every consecutive median to increase by at least 0.01562 MiB. This screen does not establish a zero slope.

| With full Library | First | Last | Min | Max | Slope / 100 | Growth screen |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App footprint | 13.37671 | 13.61108 | 13.37671 | 13.65796 | 0.03233 | No alert |
| Helper footprint | 21.09753 | 21.22253 | 21.08191 | 21.26941 | 0.01563 | No alert |
| Both footprint | 34.47424 | 34.83361 | 34.45862 | 34.89612 | 0.04755 | No alert |
| App RSS | 47.14062 | 46.65625 | 46.64062 | 47.15625 | -0.06143 | No alert |
| Helper RSS | 1251.64062 | 1249.79688 | 1249.79688 | 1251.70312 | -0.02231 | No alert |
| Both RSS | 1298.78124 | 1296.45313 | 1296.43750 | 1298.85937 | -0.07813 | No alert |

| In full Library window | Descriptors min / max | Threads min / max |
| --- | ---: | ---: |
| App | 6 / 6 | 11 / 12 |
| Helper | 5 / 5 | 4 / 6 |

| Leak probe after | Exit code | Reported leaked allocations and bytes |
| --- | ---: | ---: |
| 100 | 1 | 288 / 14,400 |
| 700 | 1 | 288 / 14,400 |
| 1100 | 1 | 288 / 14,400 |
| 1500 | 1 | 288 / 14,400 |

## [session-growth 150934651864](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651864) · failure · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

1,500 interactions over 135.52 minutes. There were 1,200 visible receipts with matching archived text and 300 verified cancellations. 2 captured utterances differed from the input. These observations were taken before the overall job verdict.
Independent inference from the archived PCM confirmed 1,200 delivered results. The app used 1 inference worker. The completeness check found 2 input failures including edge-silence checks.

The driver recorded 3 clock jumps in 151 checkpoints. The app logged a clock alert in 3 of those. The checkpoint set includes changes and periodic samples.

Changed input indexes were 910, 1219.

| Take | Aligned start | Differing source end | Last nonzero shift | Shift ms | Zero run |
| --- | ---: | ---: | ---: | ---: | ---: |
| 910 | 20672 | 21183 | -512 | -32.0 | 0 |
| 1219 | 16576 | 17087 | -512 | -32.0 | 0 |

The [discrepancy check](../../../scripts/virtual/speech.py) aligns at the first nonzero sample and compares the suffix from the last nonzero sample. Indices refer to the source after alignment. A shift of −512 and 512 differing positions are consistent with a missing 32 ms block. A gap that overlaps the leading silence can change the alignment. The zero run is measured at the first difference on the receiving side. Source clocks, the length of the sealed buffer and these payload offsets are different observations.

| Take | Generator match | App gap | App reset | Driver jumps | Driver net Δ frames |
| --- | ---: | ---: | ---: | ---: | ---: |
| 910 | No | 1 | 0 | 1 | 744 |
| 1040 | Yes | 1 | 0 | 1 | 112 |
| 1219 | No | 1 | 0 | 1 | 1152 |

### Observed timings in ms

| Stage | First | Warm p50 | Warm p95 |
| --- | ---: | ---: | ---: |
| Start to capture | 693.766 | 33.748 | 57.482 |
| Shortcut stop to display | 6065.234 | 442.823 | 1232.390 |
| App stop to display | 6039.404 | 439.718 | 1230.024 |
| Inference | 958.583 | 418.193 | 1165.931 |
| Outside inference | 5080.821 | 21.339 | 64.359 |
| Capture stop | 18.220 | 2.611 | 12.358 |

### Process readings

| Interaction | Library entries | App footprint | Worker footprint | Total footprint | App RSS | Worker RSS | Total RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 8 | 12.4704 | 17.5975 | 30.0679 | 45.6406 | 1280.1250 | 1325.7656 |
| 200 | 160 | 13.3298 | 21.5662 | 34.8960 | 45.1406 | 1250.5938 | 1295.7344 |
| 400 | 320 | 13.5798 | 21.5507 | 35.1304 | 45.6094 | 1250.5312 | 1296.1406 |
| 600 | 480 | 13.6266 | 21.5193 | 35.1460 | 45.8281 | 1250.5312 | 1296.3594 |
| 630 | 500 | 13.6110 | 21.5193 | 35.1304 | 45.8438 | 1250.5156 | 1296.3594 |
| 700 | 500 | 13.6110 | 21.5506 | 35.1616 | 45.8438 | 1250.5469 | 1296.3906 |
| 800 | 500 | 13.6110 | 21.5193 | 35.1304 | 45.8438 | 1247.3906 | 1293.2344 |
| 1000 | 500 | 13.6579 | 21.5506 | 35.2085 | 45.9062 | 1247.4062 | 1293.3125 |
| 1200 | 500 | 13.6110 | 21.5193 | 35.1304 | 45.8438 | 1247.3906 | 1293.2344 |
| 1400 | 500 | 13.6110 | 21.5193 | 35.1304 | 45.8438 | 1247.3906 | 1293.2344 |
| 1500 | 500 | 13.6110 | 21.5506 | 35.1616 | 45.8438 | 1247.3906 | 1293.2344 |

| At last checkpoint | CPU s | Interrupt wakes | Package wakes | Lifetime peak footprint MiB | Disk read MiB | Disk written MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App | 86.962 | 9836 | 6033 | 13.986 | 19.879 | 603.285 |
| Helper | 699.029 | 1366 | 534 | 76.066 | 477.332 | 1168.594 |
| Total | 785.992 | 11202 | 6567 | 90.052 | 497.211 | 1771.879 |

Trends use all 88 checkpoints with a full Library. Slope is the median pairwise change per 100 attempts. The growth screen compares the last eight groups of ten readings. A warning requires every consecutive median to increase by at least 0.01562 MiB. This screen does not establish a zero slope.

| With full Library | First | Last | Min | Max | Slope / 100 | Growth screen |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App footprint | 13.61102 | 13.61102 | 13.59540 | 13.67352 | 0.00000 | No alert |
| Helper footprint | 21.51935 | 21.55060 | 21.51935 | 21.56628 | 0.00000 | No alert |
| Both footprint | 35.13037 | 35.16162 | 35.13037 | 35.23980 | 0.00000 | No alert |
| App RSS | 45.84375 | 45.84375 | 45.82812 | 45.90625 | 0.00000 | No alert |
| Helper RSS | 1250.51562 | 1247.39062 | 1247.34375 | 1250.54688 | 0.00000 | No alert |
| Both RSS | 1296.35937 | 1293.23437 | 1293.18750 | 1296.39063 | -0.00000 | No alert |

| In full Library window | Descriptors min / max | Threads min / max |
| --- | ---: | ---: |
| App | 6 / 6 | 11 / 12 |
| Helper | 5 / 5 | 4 / 6 |

| Leak probe after | Exit code | Reported leaked allocations and bytes |
| --- | ---: | ---: |
| 100 | 1 | 283 / 14,192 |
| 700 | 1 | 283 / 14,192 |
| 1100 | 1 | 283 / 14,192 |
| 1500 | 1 | 283 / 14,192 |

## [session-growth 150986049930](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049930) · failure · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

1,500 interactions over 135.51 minutes. There were 1,200 visible receipts with matching archived text and 300 verified cancellations. 5 captured utterances differed from the input. These observations were taken before the overall job verdict.
Independent inference from the archived PCM confirmed 1,200 delivered results. The app used 1 inference worker. The completeness check found 5 input failures including edge-silence checks.

The driver recorded 11 clock jumps in 159 checkpoints. The app logged a clock alert in 9 of those. The checkpoint set includes changes and periodic samples.

Changed input indexes were 127, 198, 427, 499, 1078.

| Take | Aligned start | Differing source end | Last nonzero shift | Shift ms | Zero run |
| --- | ---: | ---: | ---: | ---: | ---: |
| 127 | 8384 | 8895 | -512 | -32.0 | 0 |
| 198 | 20672 | 21183 | -512 | -32.0 | 0 |
| 427 | 27840 | 28351 | -512 | -32.0 | 0 |
| 499 | 7872 | 8383 | -512 | -32.0 | 0 |
| 1078 | 31424 | 33471 | -1024 | -64.0 | 0 |

The [discrepancy check](../../../scripts/virtual/speech.py) aligns at the first nonzero sample and compares the suffix from the last nonzero sample. Indices refer to the source after alignment. A shift of −512 and 512 differing positions are consistent with a missing 32 ms block. A gap that overlaps the leading silence can change the alignment. The zero run is measured at the first difference on the receiving side. Source clocks, the length of the sealed buffer and these payload offsets are different observations.

| Take | Generator match | App gap | App reset | Driver jumps | Driver net Δ frames |
| --- | ---: | ---: | ---: | ---: | ---: |
| 127 | No | 1 | 0 | 1 | 1716 |
| 198 | No | 1 | 0 | 1 | 492 |
| 427 | No | 1 | 0 | 1 | 860 |
| 484 | Yes | 1 | 0 | 1 | 544 |
| 499 | No | 1 | 0 | 1 | 76 |
| 614 | Yes | 1 | 0 | 2 | 1200 |
| 1008 | Yes | 1 | 0 | 1 | 244 |
| 1078 | No | 1 | 0 | 2 | 1596 |
| 1125 | Yes | 1 | 0 | 1 | 1192 |

### Observed timings in ms

| Stage | First | Warm p50 | Warm p95 |
| --- | ---: | ---: | ---: |
| Start to capture | 398.061 | 34.209 | 59.988 |
| Shortcut stop to display | 5221.679 | 441.670 | 1285.037 |
| App stop to display | 5217.668 | 438.991 | 1280.105 |
| Inference | 1145.283 | 417.883 | 1212.542 |
| Outside inference | 4072.385 | 20.651 | 65.688 |
| Capture stop | 4.900 | 2.425 | 11.861 |

### Process readings

| Interaction | Library entries | App footprint | Worker footprint | Total footprint | App RSS | Worker RSS | Total RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 8 | 12.4391 | 18.0193 | 30.4585 | 44.8281 | 1275.4062 | 1320.2344 |
| 200 | 160 | 13.1891 | 19.9881 | 33.1773 | 45.7969 | 1245.8750 | 1291.6719 |
| 400 | 320 | 13.4391 | 21.7850 | 35.2241 | 45.8594 | 1239.6094 | 1285.4688 |
| 600 | 480 | 13.5173 | 21.7850 | 35.3022 | 45.9688 | 1239.8281 | 1285.7969 |
| 630 | 500 | 13.6110 | 21.8162 | 35.4272 | 45.9375 | 1239.8594 | 1285.7969 |
| 700 | 500 | 13.6110 | 21.8006 | 35.4116 | 45.9375 | 1239.8594 | 1285.7969 |
| 800 | 500 | 13.6110 | 21.7850 | 35.3960 | 45.9062 | 1239.8281 | 1285.7344 |
| 1000 | 500 | 13.6266 | 21.8006 | 35.4273 | 45.9688 | 1239.8594 | 1285.8281 |
| 1200 | 500 | 13.7204 | 21.7850 | 35.5054 | 45.7344 | 1239.8438 | 1285.5781 |
| 1400 | 500 | 13.7204 | 21.8162 | 35.5366 | 45.7500 | 1239.8594 | 1285.6094 |
| 1500 | 500 | 13.6266 | 21.8162 | 35.4429 | 45.7344 | 1239.8594 | 1285.5938 |

| At last checkpoint | CPU s | Interrupt wakes | Package wakes | Lifetime peak footprint MiB | Disk read MiB | Disk written MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App | 87.721 | 9786 | 6062 | 14.049 | 17.129 | 603.160 |
| Helper | 706.161 | 1344 | 544 | 76.066 | 504.938 | 892.688 |
| Total | 793.882 | 11130 | 6606 | 90.115 | 522.066 | 1495.848 |

Trends use all 88 checkpoints with a full Library. Slope is the median pairwise change per 100 attempts. The growth screen compares the last eight groups of ten readings. A warning requires every consecutive median to increase by at least 0.01562 MiB. This screen does not establish a zero slope.

| With full Library | First | Last | Min | Max | Slope / 100 | Growth screen |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| App footprint | 13.61102 | 13.62665 | 13.61102 | 13.78290 | 0.01389 | No alert |
| Helper footprint | 21.81622 | 21.81622 | 21.78497 | 21.83185 | 0.00000 | No alert |
| Both footprint | 35.42724 | 35.44287 | 35.39599 | 35.59912 | 0.01563 | No alert |
| App RSS | 45.93750 | 45.73438 | 45.71875 | 46.00000 | -0.02841 | No alert |
| Helper RSS | 1239.85938 | 1239.85938 | 1239.79688 | 1239.87500 | 0.00000 | No alert |
| Both RSS | 1285.79688 | 1285.59376 | 1285.56250 | 1285.82813 | -0.03005 | No alert |

| In full Library window | Descriptors min / max | Threads min / max |
| --- | ---: | ---: |
| App | 6 / 6 | 11 / 13 |
| Helper | 5 / 5 | 4 / 8 |

| Leak probe after | Exit code | Reported leaked allocations and bytes |
| --- | ---: | ---: |
| 100 | 1 | 286 / 14,240 |
| 700 | 1 | 286 / 14,240 |
| 1100 | 1 | 286 / 14,240 |
| 1500 | 1 | 286 / 14,240 |

## What the clock alert can tell a reviewer

The [virtual speech driver](../../../Tests/VirtualInput/Signal.cpp#L91) counts discontinuities in the sample times requested by Core Audio. It advances the generated payload using the cumulative **number of frames written** independently of those times. Driver Δ is the sum of signed clock differences during a take. It is neither a count of missing source samples nor evidence that the driver deliberately skipped them. The [app](../../../Sources/LightTTS/Platform/macOS/Capture/HALInput.swift#L136) separately checks its callback clock on seal. The [observer](../../../scripts/virtual/speech.py#L180) checks the archived samples against the generator. It examines the app markers on every accepted take and queries the driver on a mismatch, an app signal or a periodic checkpoint. Driver observations on ordinary takes are therefore incomplete.

These counts come directly from `mic.bytes` and `mic.driver`. The 300 cancellations in each job have no completed utterance to compare. An alert is a gap or reset at least once in a take, even if multiple driver jumps occur.

| Job | Completed | Different samples | Different with app alert | Different with driver jump | Matching despite app alert | Different without app alert |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [150817708522](https://github.com/imraghavojha/lightstt/actions/runs/49031929390/job/150817708522) | 1200 | 4 | 4 | 4 | 5 | 0 |
| [150862630392](https://github.com/imraghavojha/lightstt/actions/runs/49045751204/job/150862630392) | 1200 | 3 | 3 | 3 | 1 | 0 |
| [150907699990](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699990) | 1200 | 4 | 4 | 4 | 3 | 0 |
| [150934651864](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651864) | 1200 | 2 | 2 | 2 | 1 | 0 |
| [150986049930](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049930) | 1200 | 5 | 5 | 5 | 4 | 0 |

Each observed difference coincided with a driver jump and an app clock alert. Some takes preserved all speech despite an alert. A clock flag can be a useful incident trigger and a poor estimator of lost speech. The five checks span separate revisions and guests. They are not a sample of physical hardware failures. The last two use identical app sources.

In the [offline analyzer](../demo/README.md), inspect `inputClockGap` and `inputClockReset` in the timeline around a disputed take. Look for the requested and read-back route, first samples, silence, render failure and host gap records, then the seal and any saved-history signal. An export contains no audio. It cannot establish which words were spoken or how much speech was lost. If the journal is incomplete or the capture failed before the clock could be read, the lack of an alert can be inconclusive.
