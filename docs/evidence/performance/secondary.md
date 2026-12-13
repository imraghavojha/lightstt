# Secondary comparison with Whisper Tiny EN

[Parakeet comparisons](README.md) · [Historical scheduling study](../../EXPERIMENTS.md) · [Handoff](../../../VERIFICATION.md)

This separate [workload](../../../scripts/measure/paired.py) compares original main with the same **Tiny EN** weights in Standard on an Apple Silicon VM. A fixed, generated nine-word Daniel fixture is supplied as a file. Both apps use Mini with immediate close, keep the worker loaded and turn automatic paste off. The observer reads the clipboard into its own [AppKit field](../../../scripts/measure/probe.m) and timestamps display. This endpoint cannot measure a real paste, hardware input or the V3 pipeline. The separate default-voice word test remains in the full audit.

Each arm has 12 new process starts, 20 warm requests on the final app and one distributed request after a shared ten-minute interval. The comparison requires the standalone helper output, model input PCM, displayed text, whole synthetic word sequence and distributed request to match. A worker count in this workload means Whisper computation threads inside the helper. The helper charge is included. Idle here starts after both arms settle. This probe lacks RSS and a separate immediate post-delivery window. Summed high water is an upper bound. Energy fields left at zero are unavailable.

The tables are reproduced from the retained workflow notices using [the corresponding reporter](../../../scripts/measure/report.py). The jobs ran on separate VMs. The first two compare the source before and after cleanup. The final run repeats the comparison after the clipboard test repair with an identical production tree. For a selected job number, use the following from the checkout root to recreate its table body.

```sh
python3 docs/evidence/archive/read.py --rows JOB_ID |
  python3 -c 'import json,sys
for name, value in json.load(sys.stdin):
    print("::notice::" + name, json.dumps(value))' |
  python3 scripts/measure/report.py
```

## [150907699272](https://github.com/imraghavojha/lightstt/actions/runs/49059572318/job/150907699272) · success · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Main first-call worker count 3, warm distribution 20 requests with 3.

Candidate first-call worker count 3, warm distribution 20 requests with 2.

Idle interval 600.133 s. Sleeping control 0.00000 ms CPU, 0 interrupt wakeups, 0 package wakeups, 0 mJ.


### Ten minutes idle

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 57.43100 | 39.22762 | -31.7% |
| CPU ms, helper | 0.00000 | 0.30696 | — |
| CPU ms, total | 57.43100 | 39.53458 | -31.2% |
| Interrupt wakeups, app | 25.00000 | 5.00000 | -80.0% |
| Interrupt wakeups, helper | 0.00000 | 4.00000 | — |
| Interrupt wakeups, total | 25.00000 | 9.00000 | -64.0% |
| Package wakeups, app | 17.00000 | 3.00000 | -82.4% |
| Package wakeups, helper | 0.00000 | 3.00000 | — |
| Package wakeups, total | 17.00000 | 6.00000 | -64.7% |
| Energy mJ, app | 0.00000 | 0.00000 | — |
| Energy mJ, helper | 0.00000 | 0.00000 | — |
| Energy mJ, total | 0.00000 | 0.00000 | — |

### Physical footprint in MiB

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Idle end, app | 12.92371 | 11.15790 | -13.7% |
| Idle end, helper | 167.68945 | 158.82990 | -5.3% |
| Idle end, sum | 180.61316 | 169.98779 | -5.9% |
| Lifetime peak, app | 13.51746 | 11.51727 | -14.8% |
| Lifetime peak, helper | 168.18945 | 161.28302 | -4.1% |
| Lifetime peak, upper bound | 181.70691 | 172.80029 | -4.9% |
| Concurrent peak sampled | 181.47253 | 172.73779 | -4.8% |
| Helper empty | 2.14200 | 2.26700 | +5.8% |
| Helper loaded | 118.51700 | 117.87700 | -0.5% |
| Helper after inference | 167.81400 | 166.97100 | -0.5% |
| Load increment | 116.37600 | 115.61000 | -0.7% |

### Active per minute of audio

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 1372.62346 | 930.29870 | -32.2% |
| CPU ms, helper | 30097.96967 | 25817.11750 | -14.2% |
| CPU ms, total | 31470.59312 | 26747.41620 | -15.0% |
| Interrupt wakeups, app | 1188.98800 | 1018.54585 | -14.3% |
| Interrupt wakeups, helper | 98.56895 | 91.38163 | -7.3% |
| Interrupt wakeups, total | 1287.55695 | 1109.92749 | -13.8% |
| Package wakeups, app | 730.02631 | 614.00244 | -15.9% |
| Package wakeups, helper | 56.47180 | 49.28448 | -12.7% |
| Package wakeups, total | 786.49811 | 663.28692 | -15.7% |
| Energy mJ, app | 0.00000 | 0.00000 | — |
| Energy mJ, helper | 0.00000 | 0.00000 | — |
| Energy mJ, total | 0.00000 | 0.00000 | — |

### Cold timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Launch to ready | 334.602 | 221.936 | -33.7% | 500.957 | 671.395 | +34.0% |
| Helper inference | 1370.485 | 1005.213 | -26.7% | 5512.717 | 2249.794 | -59.2% |
| Service overhead | 5.434 | 1.736 | -68.1% | 18.314 | 10.678 | -41.7% |
| Other app and observer | 36.012 | 15.983 | -55.6% | 178.781 | 42.706 | -76.1% |
| Stop to field display | 1413.519 | 1018.436 | -28.0% | 5560.728 | 2303.179 | -58.6% |
| All outside inference | 39.848 | 17.982 | -54.9% | 197.095 | 53.385 | -72.9% |
| Launch to first field display | 8633.080 | 8158.640 | -5.5% | 12912.678 | 9552.495 | -26.0% |
| First take combined CPU ms | 2626.956 | 2100.688 | -20.0% | 7484.803 | 3543.352 | -52.7% |

### Warm timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Helper inference | 824.622 | 968.321 | +17.4% | 1550.225 | 1386.610 | -10.6% |
| Service overhead | 5.211 | 2.254 | -56.7% | 15.601 | 4.176 | -73.2% |
| Other app and observer | 16.989 | 11.070 | -34.8% | 45.497 | 36.084 | -20.7% |
| Stop to field display | 845.100 | 979.311 | +15.9% | 1607.594 | 1400.360 | -12.9% |
| All outside inference | 22.976 | 13.373 | -41.8% | 57.369 | 39.683 | -30.8% |

## [150934651884](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651884) · success · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Main first-call worker count 3, warm distribution 20 requests with 3.

Candidate first-call worker count 3, warm distribution 20 requests with 2.

Idle interval 600.137 s. Sleeping control 0.00000 ms CPU, 0 interrupt wakeups, 0 package wakeups, 0 mJ.


### Ten minutes idle

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 43.46096 | 44.44296 | +2.3% |
| CPU ms, helper | 0.00000 | 0.58758 | — |
| CPU ms, total | 43.46096 | 45.03054 | +3.6% |
| Interrupt wakeups, app | 27.00000 | 5.00000 | -81.5% |
| Interrupt wakeups, helper | 0.00000 | 5.00000 | — |
| Interrupt wakeups, total | 27.00000 | 10.00000 | -63.0% |
| Package wakeups, app | 14.00000 | 1.00000 | -92.9% |
| Package wakeups, helper | 0.00000 | 2.00000 | — |
| Package wakeups, total | 14.00000 | 3.00000 | -78.6% |
| Energy mJ, app | 0.00000 | 0.00000 | — |
| Energy mJ, helper | 0.00000 | 0.00000 | — |
| Energy mJ, total | 0.00000 | 0.00000 | — |

### Physical footprint in MiB

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Idle end, app | 12.81445 | 11.22046 | -12.4% |
| Idle end, helper | 167.65826 | 158.89252 | -5.2% |
| Idle end, sum | 180.47272 | 170.11298 | -5.7% |
| Lifetime peak, app | 13.40820 | 11.51733 | -14.1% |
| Lifetime peak, helper | 168.15826 | 161.33002 | -4.1% |
| Lifetime peak, upper bound | 181.56647 | 172.84735 | -4.8% |
| Concurrent peak sampled | 181.37897 | 172.37860 | -5.0% |
| Helper empty | 2.17300 | 2.17300 | +0.0% |
| Helper loaded | 118.43900 | 117.98600 | -0.4% |
| Helper after inference | 167.83000 | 167.09600 | -0.4% |
| Load increment | 116.26600 | 115.81300 | -0.4% |

### Active per minute of audio

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 1303.63618 | 960.39376 | -26.3% |
| CPU ms, helper | 43758.93012 | 26978.18499 | -38.3% |
| CPU ms, total | 45062.56630 | 27938.57875 | -38.0% |
| Interrupt wakeups, app | 1204.38940 | 1017.51909 | -15.5% |
| Interrupt wakeups, helper | 107.80979 | 97.54219 | -9.5% |
| Interrupt wakeups, total | 1312.19919 | 1115.06128 | -15.0% |
| Package wakeups, app | 738.24039 | 627.35032 | -15.0% |
| Package wakeups, helper | 63.65912 | 53.39152 | -16.1% |
| Package wakeups, total | 801.89951 | 680.74183 | -15.1% |
| Energy mJ, app | 0.00000 | 0.00000 | — |
| Energy mJ, helper | 0.00000 | 0.00000 | — |
| Energy mJ, total | 0.00000 | 0.00000 | — |

### Cold timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Launch to ready | 270.457 | 210.672 | -22.1% | 415.815 | 328.485 | -21.0% |
| Helper inference | 871.716 | 963.913 | +10.6% | 4330.717 | 1891.106 | -56.3% |
| Service overhead | 4.661 | 1.943 | -58.3% | 9.038 | 5.965 | -34.0% |
| Other app and observer | 27.727 | 20.788 | -25.0% | 86.717 | 29.599 | -65.9% |
| Stop to field display | 911.167 | 983.350 | +7.9% | 4377.367 | 1920.313 | -56.1% |
| All outside inference | 32.383 | 22.891 | -29.3% | 90.059 | 32.135 | -64.3% |
| Launch to first field display | 7896.136 | 8339.060 | +5.6% | 10681.313 | 8637.206 | -19.1% |
| First take combined CPU ms | 1898.119 | 1993.702 | +5.0% | 7215.747 | 3275.589 | -54.6% |

### Warm timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Helper inference | 929.400 | 975.026 | +4.9% | 3963.807 | 1566.473 | -60.5% |
| Service overhead | 4.984 | 2.488 | -50.1% | 10.031 | 9.703 | -3.3% |
| Other app and observer | 16.821 | 12.987 | -22.8% | 30.695 | 35.296 | +15.0% |
| Stop to field display | 954.503 | 983.902 | +3.1% | 3982.480 | 1611.471 | -59.5% |
| All outside inference | 23.985 | 15.065 | -37.2% | 38.321 | 44.999 | +17.4% |

## [150986049946](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049946) · success · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Main first-call worker count 3, warm distribution 20 requests with 3.

Candidate first-call worker count 3, warm distribution 20 requests with 2.

Idle interval 600.088 s. Sleeping control 0.00000 ms CPU, 0 interrupt wakeups, 0 package wakeups, 0 mJ.


### Ten minutes idle

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 46.39387 | 37.71521 | -18.7% |
| CPU ms, helper | 0.00000 | 0.54712 | — |
| CPU ms, total | 46.39387 | 38.26233 | -17.5% |
| Interrupt wakeups, app | 27.00000 | 5.00000 | -81.5% |
| Interrupt wakeups, helper | 0.00000 | 4.00000 | — |
| Interrupt wakeups, total | 27.00000 | 9.00000 | -66.7% |
| Package wakeups, app | 20.00000 | 3.00000 | -85.0% |
| Package wakeups, helper | 0.00000 | 3.00000 | — |
| Package wakeups, total | 20.00000 | 6.00000 | -70.0% |
| Energy mJ, app | 0.00000 | 0.00000 | — |
| Energy mJ, helper | 0.00000 | 0.00000 | — |
| Energy mJ, total | 0.00000 | 0.00000 | — |

### Physical footprint in MiB

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| Idle end, app | 13.40820 | 11.11102 | -17.1% |
| Idle end, helper | 167.72076 | 158.87689 | -5.3% |
| Idle end, sum | 181.12897 | 169.98792 | -6.2% |
| Lifetime peak, app | 14.06445 | 11.48608 | -18.3% |
| Lifetime peak, helper | 168.22076 | 161.31439 | -4.1% |
| Lifetime peak, upper bound | 182.28522 | 172.80048 | -5.2% |
| Concurrent peak sampled | 182.08209 | 172.76923 | -5.1% |
| Helper empty | 2.14200 | 2.18900 | +2.2% |
| Helper loaded | 118.51700 | 118.04900 | -0.4% |
| Helper after inference | 167.83000 | 167.17400 | -0.4% |
| Load increment | 116.37600 | 115.86000 | -0.4% |

### Active per minute of audio

| Metric | Main | Candidate | Change |
| --- | ---: | ---: | ---: |
| CPU ms, app | 1593.10253 | 1176.02297 | -26.2% |
| CPU ms, helper | 53129.59122 | 37252.36754 | -29.9% |
| CPU ms, total | 54722.69375 | 38428.39051 | -29.8% |
| Interrupt wakeups, app | 1142.78380 | 1018.54585 | -10.9% |
| Interrupt wakeups, helper | 119.10415 | 117.05063 | -1.7% |
| Interrupt wakeups, total | 1261.88795 | 1135.59648 | -10.0% |
| Package wakeups, app | 634.53764 | 564.71796 | -11.0% |
| Package wakeups, helper | 49.28448 | 47.23096 | -4.2% |
| Package wakeups, total | 683.82211 | 611.94892 | -10.5% |
| Energy mJ, app | 0.00000 | 0.00000 | — |
| Energy mJ, helper | 0.00000 | 0.00000 | — |
| Energy mJ, total | 0.00000 | 0.00000 | — |

### Cold timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Launch to ready | 350.600 | 307.725 | -12.2% | 617.871 | 1044.900 | +69.1% |
| Helper inference | 1445.788 | 1296.374 | -10.3% | 2561.678 | 3900.711 | +52.3% |
| Service overhead | 6.434 | 2.191 | -65.9% | 13.651 | 6.661 | -51.2% |
| Other app and observer | 46.075 | 28.046 | -39.1% | 328.075 | 53.262 | -83.8% |
| Stop to field display | 1614.874 | 1327.279 | -17.8% | 2650.221 | 3954.099 | +49.2% |
| All outside inference | 53.146 | 30.495 | -42.6% | 333.343 | 55.832 | -83.3% |
| Launch to first field display | 8787.138 | 8445.286 | -3.9% | 10425.657 | 10957.524 | +5.1% |
| First take combined CPU ms | 2814.130 | 2657.868 | -5.6% | 3854.395 | 4784.230 | +24.1% |

### Warm timings in milliseconds

| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Helper inference | 1376.941 | 1465.460 | +6.4% | 2779.863 | 1756.781 | -36.8% |
| Service overhead | 7.797 | 3.733 | -52.1% | 12.861 | 4.740 | -63.1% |
| Other app and observer | 29.002 | 21.057 | -27.4% | 44.488 | 37.293 | -16.2% |
| Stop to field display | 1416.728 | 1491.694 | +5.3% | 2806.137 | 1793.147 | -36.1% |
| All outside inference | 38.096 | 24.315 | -36.2% | 55.322 | 41.853 | -24.3% |

## What varied in the first two jobs

The control and candidate both call the same model. On a VM reporting three active processors the [existing warm policy](../../../Sources/LightTTSInference/Engines.swift) narrows the request to two Whisper threads after the first completed inference. All 12 first calls used three on both arms. This policy concerns the secondary engine only.

- Warm median display was slower in both comparisons. Before cleanup it went from 845 to 979 ms, after cleanup from 955 to 984 ms. Warm median inference also rose while the median outside inference fell on both jobs. Total warm CPU fell 15.0% and 38.0%. In the first post-cleanup run the helper accounts for 16.78 of the 17.12 CPU seconds saved per minute. This tradeoff is relevant on this VM shape. It is not evidence that two threads are preferable on a physical Mac.
- Cold display p50 changed direction between the jobs despite identical first-request thread counts. Main varied from 1,414 to 911 ms while the two review builds measured 1,018 and 983 ms. Post-cleanup median launch to ready improved 22.1%, but median launch to the first displayed field rose 5.6%. The cold p95 here is the slowest of 12, and the warm p95 is the second slowest of 20. A 56.1% cold tail improvement on this workload does not establish a general speedup.
- Post-cleanup warm p95 outside inference increased 6.678 ms. The service component's p95 fell 0.328 ms and the app-plus-observer component's p95 increased 4.601 ms. The stages do not necessarily peak together. The first post-cleanup total idle CPU increase was 1.570 ms in 600.137 seconds while interrupt and package wakes fell. On the other host idle CPU fell 17.896 ms. The evidence does not support either a stable idle saving or blaming the simplification for a regression.

### Final comparison

All three hosts reported the same thread choices. The final comparison repeated the warm median regression, 1,417 → 1,492 ms (+5.3%). Inference rose 6.4% and total work outside inference fell 36.2% at p50. The warm tail improved 36.1% while active CPU fell 29.8%. The helper accounted for 15.88 of the 16.29 seconds saved per input minute. The consistent tradeoff across these VMs is a slower typical warm response for less CPU. This finding concerns a three-processor guest and the secondary engine.

The final cold display p95 rose 49.2% despite a lower median. The slowest candidate display took 3,954.099 ms. Since all candidate cold time outside inference was at most 55.832 ms per case, at least 3,898 ms of that take was in inference. The slowest main inference took 2,561.678 ms. First-call thread counts were the same, ruling out the warm thread limit as the direct cause of this cold-tail difference. Launch to ready also had a separate regression at p95, 618 → 1,045 ms. The two prior hosts disagree on its direction. Raw stage percentiles alone cannot show that both occurred on the same launch. No general cold-start or latency assurance follows from this check.

### CPU for the first request

Cold CPU below comes from the raw app and helper notices just after each first request. The sum is taken inside each trial before the percentile. These figures include process startup.

| Job | CPU ms | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| [150907699272](https://github.com/imraghavojha/lightstt/actions/runs/49059572318/job/150907699272) · success | p50 | 353.825 → 269.412 (-23.9%) | 2250.940 → 1813.206 (-19.4%) | 2626.956 → 2100.688 (-20.0%) |
| [150907699272](https://github.com/imraghavojha/lightstt/actions/runs/49059572318/job/150907699272) · success | p95 | 569.126 → 334.332 (-41.3%) | 7127.606 → 3225.989 (-54.7%) | 7484.803 → 3543.352 (-52.7%) |
| [150934651884](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651884) · success | p50 | 330.755 → 276.264 (-16.5%) | 1521.941 → 1707.568 (+12.2%) | 1898.119 → 1993.702 (+5.0%) |
| [150934651884](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651884) · success | p95 | 470.658 → 345.892 (-26.5%) | 6856.076 → 2974.034 (-56.6%) | 7215.747 → 3275.589 (-54.6%) |
| [150986049946](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049946) · success | p50 | 431.060 → 345.639 (-19.8%) | 2339.665 → 2291.838 (-2.0%) | 2814.130 → 2657.868 (-5.6%) |
| [150986049946](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049946) · success | p95 | 639.321 → 392.678 (-38.6%) | 3369.250 → 4391.552 (+30.3%) | 3854.395 → 4784.230 (+24.1%) |
