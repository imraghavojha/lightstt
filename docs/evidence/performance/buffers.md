# What happens to the recording buffer after Stop?

[Full release costs](README.md) · [Earlier storage experiments](../studies/storage.md) · [Review](../../../VERIFICATION.md)

There are two separate experiments. The first exercises the converter, stop, metadata and file writers in disposable release apps. The second only builds and reads buffers. **Neither includes an inference worker, actual microphone, paste, real-time scheduling or an open recording panel.** They explain resource changes under controlled load. They do not replace the full application comparisons.

## Storage in a running app

The [driver](../../../scripts/storage/paired.py) replays a generated 48 kHz stereo packet through the [capture path](../../../scripts/storage/FullCapture.swift) at computation speed. The left column of each pair uses [the historical array version](https://github.com/imraghavojha/lightstt/commit/010d03d556ec71ccaaca11db5b6e8329c12bceff), distinct from original main. The right uses the review revision in that row. This compares entire source trees. Differences other than the storage implementation can contribute. Captured 16 kHz sample counts and a SHA-256 over the output must agree for every corresponding schedule. Assertions cover the waveform, speech segment, helper file size and WAV length. The [independent history reader](../ownership.md#history-and-recovery) separately checks the stored sample values.

The driver used 68 launches per job. Each single-take length ran twice per arm in ABBA order. Looped cases ran six times per arm. Values are the median over launches within each arm. CPU is the process delta through the final 1.5-second release wait divided by takes. It includes conversion, checks, hashing and writing. Stop time is the separately timed synchronous call, averaged over that launch. Physical and RSS values are MiB. Peak uses the lifetime high water, held is after writing with the last recording still alive, and settled is 1.5 seconds after release of that last recording. Repeated trials keep the process alive. The mixed distribution uses 500 lengths between 1 and 17 seconds per launch.

### [150907699704](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699704) · success · c74c77011845

| Seconds × takes | CPU ms/take | Stop ms | Held | Peak | Settled | Settled RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 × 1 | 15.109 → 11.316 (-25.1%) | 0.22300 → 0.07950 (-64.3%) | 10.064 → 9.892 (-1.7%) | 10.103 → 9.892 (-2.1%) | 10.033 → 9.705 (-3.3%) | 39.016 → 39.359 (+0.9%) |
| 60 × 1 | 53.393 → 47.269 (-11.5%) | 0.08100 → 0.18750 (+131.5%) | 19.494 → 13.385 (-31.3%) | 19.533 → 13.385 (-31.5%) | 19.463 → 9.697 (-50.2%) | 48.750 → 39.023 (-20.0%) |
| 300 × 1 | 200.227 → 193.915 (-3.2%) | 0.10100 → 0.14550 (+44.1%) | 52.174 → 27.971 (-46.4%) | 52.228 → 27.971 (-46.4%) | 52.158 → 9.642 (-81.5%) | 81.430 → 38.992 (-52.1%) |
| 900 × 1 | 579.315 → 557.331 (-3.8%) | 0.14050 → 0.16800 (+19.6%) | 160.830 → 64.682 (-59.8%) | 160.830 → 64.682 (-59.8%) | 160.830 → 9.713 (-94.0%) | 189.734 → 39.070 (-79.4%) |
| 3600 × 1 | 2217.714 → 2011.158 (-9.3%) | 0.25550 → 0.28200 (+10.4%) | 613.854 → 229.596 (-62.6%) | 613.854 → 229.596 (-62.6%) | 613.854 → 9.752 (-98.4%) | 642.523 → 39.109 (-93.9%) |
| Mixed × 500 | 3.562 → 3.680 (+3.3%) | 0.03905 → 0.06006 (+53.8%) | 12.322 → 10.533 (-14.5%) | 12.385 → 10.783 (-12.9%) | 12.322 → 9.736 (-21.0%) | 41.633 → 39.086 (-6.1%) |
| 1 × 1000 | 0.55239 → 0.51395 (-7.0%) | 0.02527 → 0.03147 (+24.5%) | 9.908 → 9.767 (-1.4%) | 9.978 → 9.767 (-2.1%) | 9.908 → 9.705 (-2.1%) | 38.898 → 39.055 (+0.4%) |
| 3 × 200 | 1.466 → 1.455 (-0.8%) | 0.03246 → 0.04752 (+46.4%) | 10.119 → 9.892 (-2.2%) | 10.158 → 9.892 (-2.6%) | 10.111 → 9.705 (-4.0%) | 39.070 → 39.047 (-0.1%) |
| 60 × 50 | 30.754 → 27.387 (-10.9%) | 0.08194 → 0.11380 (+38.9%) | 19.416 → 13.369 (-31.1%) | 19.502 → 13.392 (-31.3%) | 19.416 → 9.689 (-50.1%) | 48.406 → 39.047 (-19.3%) |

### [150934652121](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652121) · success · a867d0340da7

| Seconds × takes | CPU ms/take | Stop ms | Held | Peak | Settled | Settled RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 × 1 | 26.667 → 22.690 (-14.9%) | 0.35550 → 0.13350 (-62.4%) | 10.088 → 9.869 (-2.2%) | 10.127 → 9.869 (-2.5%) | 10.049 → 9.681 (-3.7%) | 39.594 → 39.539 (-0.1%) |
| 60 × 1 | 67.952 → 63.848 (-6.0%) | 0.14000 → 0.17700 (+26.4%) | 19.338 → 13.408 (-30.7%) | 19.377 → 13.408 (-30.8%) | 19.314 → 9.728 (-49.6%) | 48.875 → 39.633 (-18.9%) |
| 300 × 1 | 188.916 → 203.971 (+8.0%) | 0.10850 → 0.14750 (+35.9%) | 52.088 → 28.033 (-46.2%) | 52.127 → 28.033 (-46.2%) | 52.064 → 9.713 (-81.3%) | 81.586 → 39.586 (-51.5%) |
| 900 × 1 | 494.435 → 542.764 (+9.8%) | 0.10600 → 0.19950 (+88.2%) | 160.830 → 64.619 (-59.8%) | 160.830 → 64.619 (-59.8%) | 160.830 → 9.650 (-94.0%) | 190.281 → 39.562 (-79.2%) |
| 3600 × 1 | 2080.999 → 1873.277 (-10.0%) | 0.21550 → 0.28000 (+29.9%) | 613.870 → 229.479 (-62.6%) | 613.870 → 229.479 (-62.6%) | 613.870 → 9.635 (-98.4%) | 643.125 → 39.570 (-93.8%) |
| Mixed × 500 | 4.729 → 4.798 (+1.5%) | 0.06687 → 0.08815 (+31.8%) | 12.275 → 10.478 (-14.6%) | 12.353 → 10.736 (-13.1%) | 12.275 → 9.681 (-21.1%) | 41.852 → 39.602 (-5.4%) |
| 1 × 1000 | 0.55636 → 0.78594 (+41.3%) | 0.02445 → 0.05026 (+105.5%) | 9.885 → 9.767 (-1.2%) | 9.963 → 9.767 (-2.0%) | 9.885 → 9.697 (-1.9%) | 39.430 → 39.594 (+0.4%) |
| 3 × 200 | 1.540 → 1.379 (-10.5%) | 0.03338 → 0.04658 (+39.5%) | 10.135 → 9.830 (-3.0%) | 10.197 → 9.830 (-3.6%) | 10.135 → 9.642 (-4.9%) | 39.664 → 39.539 (-0.3%) |
| 60 × 50 | 28.036 → 22.239 (-20.7%) | 0.07499 → 0.08050 (+7.3%) | 19.439 → 13.322 (-31.5%) | 19.510 → 13.345 (-31.6%) | 19.439 → 9.642 (-50.4%) | 48.984 → 39.547 (-19.3%) |

### [150986050138](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050138) · success · db44d0ec6a4c

| Seconds × takes | CPU ms/take | Stop ms | Held | Peak | Settled | Settled RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 × 1 | 26.904 → 20.785 (-22.7%) | 0.26600 → 0.21100 (-20.7%) | 10.181 → 9.853 (-3.2%) | 10.228 → 9.853 (-3.7%) | 10.150 → 9.674 (-4.7%) | 39.750 → 39.641 (-0.3%) |
| 60 × 1 | 54.849 → 45.282 (-17.4%) | 0.09650 → 0.19150 (+98.4%) | 19.478 → 13.345 (-31.5%) | 19.509 → 13.345 (-31.6%) | 19.463 → 9.666 (-50.3%) | 49.062 → 39.617 (-19.3%) |
| 300 × 1 | 200.308 → 177.217 (-11.5%) | 1.27100 → 0.26900 (-78.8%) | 52.189 → 27.994 (-46.4%) | 52.221 → 27.994 (-46.4%) | 52.181 → 9.681 (-81.4%) | 81.773 → 39.617 (-51.6%) |
| 900 × 1 | 363.904 → 350.492 (-3.7%) | 0.09650 → 0.11850 (+22.8%) | 160.861 → 64.642 (-59.8%) | 160.877 → 64.642 (-59.8%) | 160.861 → 9.689 (-94.0%) | 190.398 → 39.648 (-79.2%) |
| 3600 × 1 | 1912.688 → 1679.935 (-12.2%) | 0.15400 → 0.18600 (+20.8%) | 613.979 → 229.533 (-62.6%) | 613.979 → 229.533 (-62.6%) | 613.979 → 9.681 (-98.4%) | 643.273 → 39.625 (-93.8%) |
| Mixed × 500 | 4.325 → 4.795 (+10.9%) | 0.05856 → 0.07903 (+35.0%) | 12.392 → 10.447 (-15.7%) | 12.455 → 10.713 (-14.0%) | 12.392 → 9.642 (-22.2%) | 41.984 → 39.602 (-5.7%) |
| 1 × 1000 | 0.54506 → 0.47095 (-13.6%) | 0.02360 → 0.02649 (+12.2%) | 10.002 → 9.760 (-2.4%) | 10.095 → 9.775 (-3.2%) | 10.002 → 9.697 (-3.0%) | 39.609 → 39.664 (+0.1%) |
| 3 × 200 | 1.692 → 1.539 (-9.1%) | 0.04036 → 0.04860 (+20.4%) | 10.228 → 9.900 (-3.2%) | 10.306 → 9.900 (-3.9%) | 10.228 → 9.705 (-5.1%) | 39.852 → 39.672 (-0.5%) |
| 60 × 50 | 25.644 → 24.567 (-4.2%) | 0.07382 → 0.09309 (+26.1%) | 19.517 → 13.330 (-31.7%) | 19.603 → 13.345 (-31.9%) | 19.517 → 9.650 (-50.6%) | 49.141 → 39.602 (-19.4%) |

Across all three jobs the one-hour high water fell 62.6%. One hour at 16,000 Float samples per second contains 219.73 MiB of sample data alone. On the final host the candidate peaked at 229.53 MiB and settled at 9.68 MiB. The historical version peaked and stayed near 614 MiB in the observation window. This identifies a major cost for long recordings. The one-hour result cannot be used for idle RSS with V3 running.

The mixed 500-take case used **more CPU** on every host, by 3.3%, 1.5% and 10.9%. On the last run that was 4.325 → 4.795 ms per take. The repeated 60-second workload improved in all three comparisons. Keeping [one owner for the finished samples](../../../Sources/LightTTS/Platform/macOS/Capture/CaptureStorage.swift) avoids geometric array growth and makes the time of release explicit. Allocating and releasing storage also has a cost on short takes. Treat the measured tradeoff as workload-dependent.

## The smaller allocation test

The [standalone check](../../../scripts/storage/Memory.swift) exercises arbitrary sample bits, mapping failure, growth and ownership. Each job counted 2,400 cases, 1,350 forced mapping failures and 5,720 growth operations. Each cost trial also verified every generated sample. [The loop](../../../scripts/storage/compare.py) compares a growing Swift array, an array reserved for 4,096 seconds and the current storage. It runs in forward and reverse order with two launches per variant. These results use the mean of the two launches. The mixed case uses 1,000 lengths between 1 and 45 seconds. It differs from the 500-take workload above.

Each three-number cell lists **growing / reserved / current**. CPU includes sample verification and runs through release. Values are per take. The last two columns compare current storage with the growing array. The full archived rows include wakeups and RSS.

### [150907699757](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699757) · success · c74c77011845

| Seconds × takes | CPU ms | Peak MiB | After release MiB | CPU change | Peak change |
| --- | ---: | ---: | ---: | ---: | ---: |
| 3 × 1 | 0.556 / 0.245 / 0.214 | 1.860 / 1.657 / 1.626 | 1.860 / 1.657 / 1.423 | -61.6% | -12.6% |
| 60 × 1 | 7.002 / 7.266 / 4.086 | 11.220 / 5.142 / 5.110 | 11.220 / 5.142 / 1.423 | -41.6% | -54.5% |
| 300 × 1 | 29.526 / 30.134 / 27.436 | 43.899 / 19.782 / 19.767 | 43.899 / 19.782 / 1.423 | -7.1% | -55.0% |
| 900 × 1 | 74.605 / 25.023 / 28.796 | 152.611 / 56.423 / 56.407 | 152.611 / 56.423 / 1.423 | -61.4% | -63.0% |
| 3600 × 1 | 342.044 / 169.385 / 89.270 | 605.666 / 221.298 / 221.283 | 605.666 / 221.298 / 1.423 | -73.9% | -63.5% |
| Mixed × 1000 | 0.497 / 0.393 / 0.624 | 7.337 / 4.267 / 4.235 | 7.337 / 4.267 / 1.470 | +25.7% | -42.3% |

### [150934652166](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652166) · success · a867d0340da7

| Seconds × takes | CPU ms | Peak MiB | After release MiB | CPU change | Peak change |
| --- | ---: | ---: | ---: | ---: | ---: |
| 3 × 1 | 0.365 / 0.140 / 0.182 | 1.860 / 1.649 / 1.626 | 1.860 / 1.649 / 1.423 | -50.3% | -12.6% |
| 60 × 1 | 5.830 / 1.516 / 1.639 | 11.220 / 5.141 / 5.110 | 11.220 / 5.141 / 1.423 | -71.9% | -54.5% |
| 300 × 1 | 10.292 / 6.734 / 6.976 | 43.907 / 19.790 / 19.759 | 43.907 / 19.790 / 1.423 | -32.2% | -55.0% |
| 900 × 1 | 71.756 / 48.104 / 33.058 | 152.611 / 56.423 / 56.407 | 152.611 / 56.423 / 1.423 | -53.9% | -63.0% |
| 3600 × 1 | 681.478 / 149.617 / 116.966 | 605.658 / 221.298 / 221.283 | 605.658 / 221.298 / 1.423 | -82.8% | -63.5% |
| Mixed × 1000 | 0.507 / 0.404 / 0.582 | 7.345 / 4.267 / 4.235 | 7.345 / 4.267 / 1.470 | +14.8% | -42.3% |

### [150986050279](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050279) · success · db44d0ec6a4c

| Seconds × takes | CPU ms | Peak MiB | After release MiB | CPU change | Peak change |
| --- | ---: | ---: | ---: | ---: | ---: |
| 3 × 1 | 0.680 / 0.120 / 0.145 | 1.829 / 1.618 / 1.595 | 1.829 / 1.618 / 1.391 | -78.7% | -12.8% |
| 60 × 1 | 3.636 / 1.534 / 1.705 | 11.188 / 5.118 / 5.079 | 11.188 / 5.118 / 1.391 | -53.1% | -54.6% |
| 300 × 1 | 10.549 / 7.901 / 7.625 | 43.868 / 19.751 / 19.727 | 43.868 / 19.751 / 1.391 | -27.7% | -55.0% |
| 900 × 1 | 77.632 / 74.386 / 41.657 | 152.579 / 56.399 / 56.376 | 152.579 / 56.399 / 1.391 | -46.3% | -63.1% |
| 3600 × 1 | 1154.450 / 190.889 / 108.748 | 605.627 / 221.267 / 221.251 | 605.627 / 221.267 / 1.391 | -90.6% | -63.5% |
| Mixed × 1000 | 0.524 / 0.504 / 0.639 | 7.313 / 4.235 / 4.204 | 7.313 / 4.235 / 1.438 | +21.8% | -42.5% |

In the isolated mixed workload the current implementation used 25.7%, 14.8% and 21.8% more CPU than the growing array. The reserved array was fastest on each mixed run. Its peak was close to the current implementation, but after release it retained about 4.24 MiB against about 1.44 MiB on the final guest. For the one-hour case it held 221.27 MiB after release, versus 1.39 MiB for the current one. These two observations explain the choice to keep the current owner for this review. A full distribution of actual recording durations could change the tradeoff. No field weighting is assumed.
