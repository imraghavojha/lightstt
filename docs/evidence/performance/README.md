# Paired Parakeet V3 results

[Handoff](../../../VERIFICATION.md) · [How the measurements work](method.md) · [Archive](../archive/README.md) · [Extended use](endurance.md) · [Recording buffers](buffers.md)

The release commit is [`db44d0ec6a4c`](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5). The control before simplification is [`c74c77011845`](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828). The first full run after cleanup is [`a867d0340da7`](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b). It has the same production sources, package and model manifest as the final build. The subsequent change fixes a measurement in the separate clipboard test. The release itself carries a fresh revision stamp. Treat the two runs as independent observations on different VMs. Each link below opens both the summary and the individual measurement orders, including misses. These are separate jobs with an independent baseline in each. Compare tracing directly using the Standard → Diagnostics job. Subtracting results across machines cannot isolate the cost of tracing.

| Comparison | Before simplification | First run after simplification | Final | Samples per arm in each job |
|---|---|---|---|---|
| Main → Standard | [150907699904, success, 22/24 misses](control-standard.md) | [150934651912, failure, 22/24 misses](first-standard.md) | [150986049955, failure, 22/24 misses](standard.md) | 48 cold, 100 warm, 2 after idle |
| Main → Diagnostics | [150907699861, success, 22/24 misses](control-diagnostics.md) | [150934651890, failure, 22/24 misses](first-diagnostics.md) | [150986049943, failure, 22/24 misses](diagnostics.md) | 48 cold, 100 warm, 2 after idle |
| Standard → Diagnostics | [150907699912, success](control-overhead.md) | [150934651914, success](first-overhead.md) | [150986049964, success](overhead.md) | 48 cold, 100 warm, 2 after idle |
| Earlier optimization → Standard | [150907699719, success](control-previous.md) | [150934651907, success](first-previous.md) | [150986049990, success](previous.md) | 24 cold, 50 warm, 1 after idle |

A failed numerical gate does not invalidate complete, independently verified deliveries. It prevents claiming acceptance. Numbers below use the mean across orders for counters and pooled trials for latency. Ratios use unrounded values and charge both processes. Negative change means lower. A dash means an undefined ratio. RSS and physical footprint use MiB. Decimal MB thresholds are converted to MiB for scoring.

## Final resources

### Main → Standard

| Window and measurement | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| 600 s from delivery · CPU ms | 31.912 → 8.570 (-73.1%) | 0.35337 → 0.56917 (+61.1%) | 32.265 → 9.139 (-71.7%) |
| 600 s from delivery · Interrupt wakes | 26.500 → 7.000 (-73.6%) | 1.000 → 1.500 (+50.0%) | 27.500 → 8.500 (-69.1%) |
| 600 s from delivery · Package wakes | 15.000 → 3.500 (-76.7%) | 0.50000 → 1.00000 (+100.0%) | 15.500 → 4.500 (-71.0%) |
| 600 s from delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s from delivery · Physical footprint MiB | 13.424 → 11.486 (-14.4%) | 28.340 → 14.879 (-47.5%) | 41.764 → 26.365 (-36.9%) |
| 600 s from delivery · RSS MiB | 53.000 → 43.125 (-18.6%) | 1335.242 → 1333.562 (-0.1%) | 1388.242 → 1376.688 (-0.8%) |
| 600 s from delivery · Disk read MiB | 0.01172 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.01172 → 0.00000 (-100.0%) |
| 600 s from delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared · CPU ms | 16.77108 → 0.73669 (-95.6%) | 0.16834 → 0.19973 (+18.7%) | 16.93942 → 0.93642 (-94.5%) |
| 600 s shared · Interrupt wakes | 22.000 → 2.500 (-88.6%) | 0.50000 → 0.50000 (+0.0%) | 22.500 → 3.000 (-86.7%) |
| 600 s shared · Package wakes | 11.00000 → 0.50000 (-95.5%) | 0.00000 → 0.50000 (—) | 11.000 → 1.000 (-90.9%) |
| 600 s shared · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared · Physical footprint MiB | 13.424 → 11.486 (-14.4%) | 28.340 → 14.879 (-47.5%) | 41.764 → 26.365 (-36.9%) |
| 600 s shared · RSS MiB | 53.000 → 43.125 (-18.6%) | 1335.242 → 1333.562 (-0.1%) | 1388.242 → 1376.688 (-0.8%) |
| 600 s shared · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1291.034 → 913.366 (-29.3%) | 8807.365 → 9208.519 (+4.6%) | 10098.399 → 10121.885 (+0.2%) |
| Per input minute · Interrupt wakes | 891.663 → 871.363 (-2.3%) | 12.931 → 18.075 (+39.8%) | 904.593 → 889.438 (-1.7%) |
| Per input minute · Package wakes | 415.590 → 395.429 (-4.9%) | 4.032 → 5.701 (+41.4%) | 419.622 → 401.130 (-4.4%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.565 → 11.689 (-13.8%) | 28.363 → 14.902 (-47.5%) | 41.928 → 26.591 (-36.6%) |
| Per input minute · RSS MiB | 53.133 → 43.289 (-18.5%) | 1335.273 → 1333.586 (-0.1%) | 1388.406 → 1376.875 (-0.8%) |
| Per input minute · Disk read MiB | 0.45622 → 0.49424 (+8.3%) | 0.37041 → 0.96079 (+159.4%) | 0.82664 → 1.45503 (+76.0%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |
| 60 s unloaded · CPU ms | 3.05457 → 0.54333 (-82.2%) | Exited | 3.05457 → 0.54333 (-82.2%) |
| 60 s unloaded · Interrupt wakes | 5.000 → 2.500 (-50.0%) | Exited | 5.000 → 2.500 (-50.0%) |
| 60 s unloaded · Package wakes | 2.500 → 1.500 (-40.0%) | Exited | 2.500 → 1.500 (-40.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Unavailable | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.440 → 11.486 (-14.5%) | Exited | 13.440 → 11.486 (-14.5%) |
| 60 s unloaded · RSS MiB | 52.984 → 43.141 (-18.6%) | Exited | 52.984 → 43.141 (-18.6%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |

| Warm peaks | App high water | Helper high water | Simultaneous sample |
| --- | ---: | ---: | ---: |
| Physical footprint MiB | 15.838 → 12.822 (-19.0%) | 147.856 → 123.988 (-16.1%) | 161.850 → 136.349 (-15.8%) |
| RSS MiB | — | — | 1390.469 → 1379.750 (-0.8%) |

| Separate helper run | Physical footprint MiB | RSS MiB |
| --- | ---: | ---: |
| Unloaded worker | 2.165 → 2.173 (+0.4%) | 10.969 → 10.977 (+0.1%) |
| After model load | 30.439 → 11.173 (-63.3%) | 55.523 → 41.961 (-24.4%) |
| After model load less unloaded worker | 28.274 → 9.000 (-68.2%) | 44.555 → 30.984 (-30.5%) |
| After speech and silence | 47.762 → 18.613 (-61.0%) | 1345.180 → 1332.039 (-1.0%) |
| After speech and silence less unloaded worker | 45.597 → 16.440 (-63.9%) | 1334.211 → 1321.062 (-1.0%) |

### Main → Diagnostics

| Window and measurement | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| 600 s from delivery · CPU ms | 31.990 → 14.486 (-54.7%) | 0.79561 → 0.25750 (-67.6%) | 32.786 → 14.744 (-55.0%) |
| 600 s from delivery · Interrupt wakes | 28.500 → 10.000 (-64.9%) | 1.00000 → 0.50000 (-50.0%) | 29.500 → 10.500 (-64.4%) |
| 600 s from delivery · Package wakes | 17.500 → 6.000 (-65.7%) | 0.50000 → 0.00000 (-100.0%) | 18.000 → 6.000 (-66.7%) |
| 600 s from delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s from delivery · Physical footprint MiB | 13.361 → 11.384 (-14.8%) | 24.231 → 16.121 (-33.5%) | 37.592 → 27.505 (-26.8%) |
| 600 s from delivery · RSS MiB | 53.305 → 43.875 (-17.7%) | 1334.477 → 1332.578 (-0.1%) | 1387.781 → 1376.453 (-0.8%) |
| 600 s from delivery · Disk read MiB | 0.00391 → 0.02735 (+600.3%) | 0.000 → 0.000 (—) | 0.00391 → 0.02735 (+600.3%) |
| 600 s from delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared · CPU ms | 13.833 → 6.275 (-54.6%) | 0.52171 → 0.25750 (-50.6%) | 14.355 → 6.532 (-54.5%) |
| 600 s shared · Interrupt wakes | 23.500 → 5.500 (-76.6%) | 0.50000 → 0.50000 (+0.0%) | 24.000 → 6.000 (-75.0%) |
| 600 s shared · Package wakes | 14.500 → 3.000 (-79.3%) | 0.000 → 0.000 (—) | 14.500 → 3.000 (-79.3%) |
| 600 s shared · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared · Physical footprint MiB | 13.361 → 11.384 (-14.8%) | 24.231 → 16.121 (-33.5%) | 37.592 → 27.505 (-26.8%) |
| 600 s shared · RSS MiB | 53.305 → 43.875 (-17.7%) | 1334.477 → 1332.578 (-0.1%) | 1387.781 → 1376.453 (-0.8%) |
| 600 s shared · Disk read MiB | 0.00000 → 0.02735 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02735 (—) |
| 600 s shared · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1270.435 → 974.306 (-23.3%) | 8095.151 → 7562.745 (-6.6%) | 9365.586 → 8537.051 (-8.8%) |
| Per input minute · Interrupt wakes | 879.566 → 863.438 (-1.8%) | 14.182 → 13.487 (-4.9%) | 893.748 → 876.925 (-1.9%) |
| Per input minute · Package wakes | 401.408 → 417.954 (+4.1%) | 5.840 → 6.257 (+7.1%) | 407.248 → 424.211 (+4.2%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.478 → 11.595 (-14.0%) | 32.504 → 16.137 (-50.4%) | 45.982 → 27.732 (-39.7%) |
| Per input minute · RSS MiB | 53.438 → 44.023 (-17.6%) | 1334.516 → 1332.594 (-0.1%) | 1387.953 → 1376.617 (-0.8%) |
| Per input minute · Disk read MiB | 0.39377 → 0.54367 (+38.1%) | 0.63654 → 0.87335 (+37.2%) | 1.030 → 1.417 (+37.5%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |
| 60 s unloaded · CPU ms | 3.37610 → 0.63529 (-81.2%) | Exited | 3.37610 → 0.63529 (-81.2%) |
| 60 s unloaded · Interrupt wakes | 4.500 → 3.000 (-33.3%) | Exited | 4.500 → 3.000 (-33.3%) |
| 60 s unloaded · Package wakes | 2.00000 → 0.50000 (-75.0%) | Exited | 2.00000 → 0.50000 (-75.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Unavailable | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.330 → 11.408 (-14.4%) | Exited | 13.330 → 11.408 (-14.4%) |
| 60 s unloaded · RSS MiB | 53.273 → 43.898 (-17.6%) | Exited | 53.273 → 43.898 (-17.6%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |

| Warm peaks | App high water | Helper high water | Simultaneous sample |
| --- | ---: | ---: | ---: |
| Physical footprint MiB | 15.713 → 12.736 (-18.9%) | 145.793 → 124.152 (-14.8%) | 159.217 → 136.326 (-14.4%) |
| RSS MiB | — | — | 1390.102 → 1379.867 (-0.7%) |

| Separate helper run | Physical footprint MiB | RSS MiB |
| --- | ---: | ---: |
| Unloaded worker | 2.181 → 2.189 (+0.4%) | 10.969 → 11.062 (+0.9%) |
| After model load | 31.095 → 11.845 (-61.9%) | 56.141 → 41.914 (-25.3%) |
| After model load less unloaded worker | 28.914 → 9.657 (-66.6%) | 45.172 → 30.852 (-31.7%) |
| After speech and silence | 48.637 → 19.230 (-60.5%) | 1345.992 → 1332.500 (-1.0%) |
| After speech and silence less unloaded worker | 46.456 → 17.042 (-63.3%) | 1335.023 → 1321.438 (-1.0%) |

### Standard → Diagnostics

| Window and measurement | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| 600 s from delivery · CPU ms | 13.872 → 26.100 (+88.1%) | 0.59348 → 1.18394 (+99.5%) | 14.466 → 27.284 (+88.6%) |
| 600 s from delivery · Interrupt wakes | 6.500 → 9.500 (+46.2%) | 1.000 → 1.000 (+0.0%) | 7.500 → 10.500 (+40.0%) |
| 600 s from delivery · Package wakes | 3.500 → 5.000 (+42.9%) | 0.50000 → 0.00000 (-100.0%) | 4.000 → 5.000 (+25.0%) |
| 600 s from delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s from delivery · Physical footprint MiB | 11.603 → 11.494 (-0.9%) | 15.090 → 15.324 (+1.6%) | 26.693 → 26.818 (+0.5%) |
| 600 s from delivery · RSS MiB | 43.922 → 43.945 (+0.1%) | 1332.211 → 1333.203 (+0.1%) | 1376.133 → 1377.148 (+0.1%) |
| 600 s from delivery · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s from delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared · CPU ms | 2.858 → 7.156 (+150.4%) | 0.25802 → 0.90625 (+251.2%) | 3.116 → 8.062 (+158.7%) |
| 600 s shared · Interrupt wakes | 2.000 → 5.000 (+150.0%) | 0.50000 → 0.50000 (+0.0%) | 2.500 → 5.500 (+120.0%) |
| 600 s shared · Package wakes | 1.000 → 1.500 (+50.0%) | 0.50000 → 0.00000 (-100.0%) | 1.500 → 1.500 (+0.0%) |
| 600 s shared · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared · Physical footprint MiB | 11.603 → 11.494 (-0.9%) | 15.090 → 15.324 (+1.6%) | 26.693 → 26.818 (+0.5%) |
| 600 s shared · RSS MiB | 43.922 → 43.945 (+0.1%) | 1332.211 → 1333.203 (+0.1%) | 1376.133 → 1377.148 (+0.1%) |
| 600 s shared · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s shared · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1008.001 → 1084.701 (+7.6%) | 10336.719 → 10932.432 (+5.8%) | 11344.720 → 12017.133 (+5.9%) |
| Per input minute · Interrupt wakes | 883.877 → 877.203 (-0.8%) | 13.348 → 13.765 (+3.1%) | 897.224 → 890.968 (-0.7%) |
| Per input minute · Package wakes | 432.414 → 405.301 (-6.3%) | 5.979 → 5.979 (-0.0%) | 438.393 → 411.280 (-6.2%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.799 → 11.673 (-1.1%) | 15.113 → 15.340 (+1.5%) | 26.912 → 27.013 (+0.4%) |
| Per input minute · RSS MiB | 44.070 → 44.086 (+0.0%) | 1332.234 → 1333.219 (+0.1%) | 1376.305 → 1377.305 (+0.1%) |
| Per input minute · Disk read MiB | 0.57788 → 0.71855 (+24.3%) | 0.70226 → 0.90430 (+28.8%) | 1.280 → 1.623 (+26.8%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |
| 60 s unloaded · CPU ms | 0.62956 → 0.54535 (-13.4%) | Exited | 0.62956 → 0.54535 (-13.4%) |
| 60 s unloaded · Interrupt wakes | 2.500 → 2.000 (-20.0%) | Exited | 2.500 → 2.000 (-20.0%) |
| 60 s unloaded · Package wakes | 1.500 → 2.000 (+33.3%) | Exited | 1.500 → 2.000 (+33.3%) |
| 60 s unloaded · Energy mJ | Unavailable | Unavailable | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.619 → 11.478 (-1.2%) | Exited | 11.619 → 11.478 (-1.2%) |
| 60 s unloaded · RSS MiB | 43.938 → 43.961 (+0.1%) | Exited | 43.938 → 43.961 (+0.1%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |

| Warm peaks | App high water | Helper high water | Simultaneous sample |
| --- | ---: | ---: | ---: |
| Physical footprint MiB | 12.900 → 12.814 (-0.7%) | 123.848 → 124.043 (+0.2%) | 136.052 → 136.716 (+0.5%) |
| RSS MiB | — | — | 1379.305 → 1380.531 (+0.1%) |

| Separate helper run | Physical footprint MiB | RSS MiB |
| --- | ---: | ---: |
| Unloaded worker | 2.196 → 2.189 (-0.4%) | 11.156 → 11.148 (-0.1%) |
| After model load | 12.900 → 11.400 (-11.6%) | 51.828 → 41.961 (-19.0%) |
| After model load less unloaded worker | 10.704 → 9.211 (-13.9%) | 40.672 → 30.812 (-24.2%) |
| After speech and silence | 20.738 → 18.988 (-8.4%) | 1342.438 → 1332.773 (-0.7%) |
| After speech and silence less unloaded worker | 18.542 → 16.800 (-9.4%) | 1331.281 → 1321.625 (-0.7%) |

### Earlier optimization → Standard

| Window and measurement | App | Helper | Sum |
| --- | ---: | ---: | ---: |
| 600 s from delivery · CPU ms | 19.089 → 9.878 (-48.3%) | 0.36650 → 0.22813 (-37.8%) | 19.455 → 10.106 (-48.1%) |
| 600 s from delivery · Interrupt wakes | 26.000 → 5.000 (-80.8%) | 1.000 → 1.000 (+0.0%) | 27.000 → 6.000 (-77.8%) |
| 600 s from delivery · Package wakes | 18.000 → 5.000 (-72.2%) | 1.00000 → 0.00000 (-100.0%) | 19.000 → 5.000 (-73.7%) |
| 600 s from delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s from delivery · Physical footprint MiB | 12.939 → 11.549 (-10.7%) | 26.113 → 14.941 (-42.8%) | 39.053 → 26.490 (-32.2%) |
| 600 s from delivery · RSS MiB | 52.250 → 43.891 (-16.0%) | 1335.219 → 1332.031 (-0.2%) | 1387.469 → 1375.922 (-0.8%) |
| 600 s from delivery · Disk read MiB | 0.00781 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00781 → 0.00000 (-100.0%) |
| 600 s from delivery · Disk written MiB | 0.03906 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.03906 → 0.00000 (-100.0%) |
| 600 s shared · CPU ms | 12.709 → 1.116 (-91.2%) | 0.00000 → 0.22813 (—) | 12.709 → 1.344 (-89.4%) |
| 600 s shared · Interrupt wakes | 23.000 → 2.000 (-91.3%) | 0.00000 → 1.00000 (—) | 23.000 → 3.000 (-87.0%) |
| 600 s shared · Package wakes | 15.000 → 2.000 (-86.7%) | 0.000 → 0.000 (—) | 15.000 → 2.000 (-86.7%) |
| 600 s shared · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared · Physical footprint MiB | 12.939 → 11.549 (-10.7%) | 26.113 → 14.941 (-42.8%) | 39.053 → 26.490 (-32.2%) |
| 600 s shared · RSS MiB | 52.250 → 43.891 (-16.0%) | 1335.219 → 1332.031 (-0.2%) | 1387.469 → 1375.922 (-0.8%) |
| 600 s shared · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1163.872 → 1120.757 (-3.7%) | 11642.755 → 12192.981 (+4.7%) | 12806.626 → 13313.738 (+4.0%) |
| Per input minute · Interrupt wakes | 872.868 → 862.560 (-1.2%) | 13.094 → 14.487 (+10.6%) | 885.962 → 877.047 (-1.0%) |
| Per input minute · Package wakes | 390.604 → 405.927 (+3.9%) | 4.458 → 4.458 (+0.0%) | 395.061 → 410.385 (+3.9%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.096 → 11.720 (-10.5%) | 40.004 → 14.988 (-62.5%) | 53.100 → 26.709 (-49.7%) |
| Per input minute · RSS MiB | 52.344 → 44.016 (-15.9%) | 1335.219 → 1332.078 (-0.2%) | 1387.562 → 1376.094 (-0.8%) |
| Per input minute · Disk read MiB | 0.81949 → 0.58768 (-28.3%) | 1.65748 → 0.74331 (-55.2%) | 2.477 → 1.331 (-46.3%) |
| Per input minute · Disk written MiB | 7.644 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.644 → 3.966 (-48.1%) |
| 60 s unloaded · CPU ms | 0.52800 → 0.81138 (+53.7%) | Exited | 0.52800 → 0.81138 (+53.7%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 2.000 (-33.3%) | Exited | 3.000 → 2.000 (-33.3%) |
| 60 s unloaded · Package wakes | 2.000 → 1.000 (-50.0%) | Exited | 2.000 → 1.000 (-50.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Unavailable | Unavailable |
| 60 s unloaded · Physical footprint MiB | 12.908 → 11.549 (-10.5%) | Exited | 12.908 → 11.549 (-10.5%) |
| 60 s unloaded · RSS MiB | 52.250 → 43.922 (-15.9%) | Exited | 52.250 → 43.922 (-15.9%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |

| Warm peaks | App high water | Helper high water | Simultaneous sample |
| --- | ---: | ---: | ---: |
| Physical footprint MiB | 15.814 → 12.877 (-18.6%) | 146.613 → 123.426 (-15.8%) | 159.646 → 135.443 (-15.2%) |
| RSS MiB | — | — | 1390.797 → 1379.203 (-0.8%) |

| Separate helper run | Physical footprint MiB | RSS MiB |
| --- | ---: | ---: |
| Unloaded worker | 2.126 → 2.236 (+5.1%) | 10.922 → 11.078 (+1.4%) |
| After model load | 28.376 → 14.142 (-50.2%) | 42.125 → 61.859 (+46.8%) |
| After model load less unloaded worker | 26.250 → 11.907 (-54.6%) | 31.203 → 50.781 (+62.7%) |
| After speech and silence | 46.098 → 20.801 (-54.9%) | 1332.156 → 1351.766 (+1.5%) |
| After speech and silence less unloaded worker | 43.972 → 18.565 (-57.8%) | 1321.234 → 1340.688 (+1.5%) |

## Where the time goes

### New process

| Comparison | Stage in ms | p50 | p95 | p95 resampling range |
| --- | ---: | ---: | ---: | ---: |
| Main → Standard | Launch to ready | 240.02 → 187.20 (-22.0%) | 346.51 → 311.79 (-10.0%) | -35.3% to +14.9% |
| Main → Standard | Launch through first delivery | 3,916.47 → 3,830.28 (-2.2%) | 4,522.18 → 4,604.65 (+1.8%) | — |
| Main → Standard | Start to initial panel visibility check | 4.04 → 5.42 (+34.3%) | 6.89 → 13.55 (+96.8%) | — |
| Main → Standard | Helper inference | 444.99 → 416.46 (-6.4%) | 994.44 → 883.20 (-11.2%) | -22.0% to +72.5% |
| Main → Standard | Other transcription service | 4.28 → 1.31 (-69.4%) | 10.04 → 3.00 (-70.1%) | — |
| Main → Standard | Remaining app and observer | 30.01 → 22.81 (-24.0%) | 67.07 → 63.99 (-4.6%) | — |
| Main → Standard | Outside inference | 34.98 → 24.68 (-29.5%) | 73.04 → 65.56 (-10.2%) | -84.2% to +148.2% |
| Main → Standard | Reply to key post | 10.93 → 9.06 (-17.1%) | 19.08 → 18.73 (-1.8%) | — |
| Main → Standard | Key post to display | 7.01 → 7.64 (+8.9%) | 15.07 → 17.74 (+17.8%) | — |
| Main → Standard | Stop to visible text | 486.40 → 440.87 (-9.4%) | 1,036.95 → 913.51 (-11.9%) | -35.4% to +71.0% |
| Main → Standard | External stop request to receipt | 487.55 → 441.78 (-9.4%) | 1,038.40 → 914.52 (-11.9%) | — |
| Main → Diagnostics | Launch to ready | 229.87 → 192.33 (-16.3%) | 429.86 → 407.21 (-5.3%) | -32.4% to +84.2% |
| Main → Diagnostics | Launch through first delivery | 3,884.91 → 3,853.92 (-0.8%) | 4,926.86 → 4,820.97 (-2.1%) | — |
| Main → Diagnostics | Start to initial panel visibility check | 4.34 → 5.85 (+34.7%) | 8.34 → 14.36 (+72.2%) | — |
| Main → Diagnostics | Helper inference | 443.08 → 437.09 (-1.4%) | 1,071.70 → 1,038.90 (-3.1%) | -23.3% to +48.4% |
| Main → Diagnostics | Other transcription service | 3.68 → 1.31 (-64.4%) | 8.64 → 3.69 (-57.3%) | — |
| Main → Diagnostics | Remaining app and observer | 27.21 → 23.57 (-13.4%) | 63.17 → 58.15 (-7.9%) | — |
| Main → Diagnostics | Outside inference | 30.85 → 24.75 (-19.8%) | 71.05 → 63.22 (-11.0%) | -89.1% to +46.1% |
| Main → Diagnostics | Reply to key post | 9.76 → 8.65 (-11.3%) | 21.73 → 17.91 (-17.6%) | — |
| Main → Diagnostics | Key post to display | 7.16 → 8.47 (+18.4%) | 17.94 → 18.23 (+1.6%) | — |
| Main → Diagnostics | Stop to visible text | 472.43 → 459.66 (-2.7%) | 1,394.33 → 1,114.44 (-20.1%) | -29.2% to +46.2% |
| Main → Diagnostics | External stop request to receipt | 473.33 → 460.28 (-2.8%) | 1,396.52 → 1,116.78 (-20.0%) | — |
| Standard → Diagnostics | Launch to ready | 214.62 → 233.71 (+8.9%) | 460.32 → 366.72 (-20.3%) | -65.3% to +62.4% |
| Standard → Diagnostics | Launch through first delivery | 3,964.95 → 4,239.97 (+6.9%) | 4,833.79 → 4,815.56 (-0.4%) | — |
| Standard → Diagnostics | Start to initial panel visibility check | 5.68 → 6.98 (+22.8%) | 14.33 → 12.90 (-10.0%) | — |
| Standard → Diagnostics | Helper inference | 533.78 → 717.57 (+34.4%) | 1,175.22 → 1,186.56 (+1.0%) | -10.8% to +11.7% |
| Standard → Diagnostics | Other transcription service | 1.84 → 1.53 (-17.0%) | 4.99 → 4.64 (-6.9%) | — |
| Standard → Diagnostics | Remaining app and observer | 27.09 → 30.14 (+11.3%) | 57.89 → 59.08 (+2.1%) | — |
| Standard → Diagnostics | Outside inference | 28.89 → 33.01 (+14.2%) | 61.68 → 61.19 (-0.8%) | -84.7% to +45.8% |
| Standard → Diagnostics | Reply to key post | 9.80 → 9.04 (-7.7%) | 25.14 → 22.43 (-10.8%) | — |
| Standard → Diagnostics | Key post to display | 8.15 → 10.55 (+29.4%) | 19.65 → 26.51 (+34.9%) | — |
| Standard → Diagnostics | Stop to visible text | 562.67 → 768.34 (+36.6%) | 1,275.11 → 1,235.41 (-3.1%) | -21.1% to +10.7% |
| Standard → Diagnostics | External stop request to receipt | 563.49 → 769.56 (+36.6%) | 1,276.45 → 1,237.14 (-3.1%) | — |
| Earlier optimization → Standard | Launch to ready | 384.56 → 277.98 (-27.7%) | 479.44 → 412.82 (-13.9%) | -25.8% to +15.2% |
| Earlier optimization → Standard | Launch through first delivery | 4,535.53 → 4,350.38 (-4.1%) | 4,942.45 → 4,781.33 (-3.3%) | — |
| Earlier optimization → Standard | Start to initial panel visibility check | 17.09 → 9.40 (-45.0%) | 31.72 → 16.58 (-47.7%) | — |
| Earlier optimization → Standard | Helper inference | 899.82 → 853.05 (-5.2%) | 1,282.89 → 1,100.39 (-14.2%) | -21.9% to +5.1% |
| Earlier optimization → Standard | Other transcription service | 3.78 → 2.20 (-41.9%) | 14.89 → 5.24 (-64.8%) | — |
| Earlier optimization → Standard | Remaining app and observer | 39.84 → 37.87 (-5.0%) | 63.04 → 71.03 (+12.7%) | — |
| Earlier optimization → Standard | Outside inference | 45.19 → 40.32 (-10.8%) | 68.18 → 74.16 (+8.8%) | -17.9% to +540.5% |
| Earlier optimization → Standard | Reply to key post | 12.86 → 14.28 (+11.1%) | 20.40 → 20.75 (+1.7%) | — |
| Earlier optimization → Standard | Key post to display | 12.56 → 12.61 (+0.4%) | 18.78 → 31.06 (+65.4%) | — |
| Earlier optimization → Standard | Stop to visible text | 955.65 → 885.68 (-7.3%) | 1,331.54 → 1,191.00 (-10.6%) | -19.7% to +5.9% |
| Earlier optimization → Standard | External stop request to receipt | 961.12 → 886.66 (-7.7%) | 1,333.15 → 1,192.20 (-10.6%) | — |

### Warm process

| Comparison | Stage in ms | p50 | p95 | p95 resampling range |
| --- | ---: | ---: | ---: | ---: |
| Main → Standard | Start to initial panel visibility check | 3.99 → 1.70 (-57.5%) | 6.36 → 3.99 (-37.3%) | — |
| Main → Standard | Helper inference | 382.63 → 371.81 (-2.8%) | 1,094.64 → 1,196.40 (+9.3%) | -4.5% to +19.0% |
| Main → Standard | Other transcription service | 7.63 → 2.57 (-66.4%) | 15.06 → 7.48 (-50.3%) | — |
| Main → Standard | Remaining app and observer | 24.39 → 16.95 (-30.5%) | 42.37 → 43.29 (+2.2%) | — |
| Main → Standard | Outside inference | 32.47 → 19.87 (-38.8%) | 59.29 → 51.09 (-13.8%) | -35.9% to +2.3% |
| Main → Standard | Reply to key post | 6.26 → 5.36 (-14.4%) | 13.27 → 10.39 (-21.8%) | — |
| Main → Standard | Key post to display | 5.95 → 6.10 (+2.5%) | 17.08 → 22.52 (+31.9%) | — |
| Main → Standard | Stop to visible text | 413.20 → 391.73 (-5.2%) | 1,153.93 → 1,254.83 (+8.7%) | -4.5% to +18.4% |
| Main → Standard | External stop request to receipt | 415.29 → 392.64 (-5.5%) | 1,156.18 → 1,257.03 (+8.7%) | — |
| Main → Diagnostics | Start to initial panel visibility check | 4.05 → 1.73 (-57.1%) | 7.99 → 4.39 (-45.1%) | — |
| Main → Diagnostics | Helper inference | 339.86 → 318.00 (-6.4%) | 1,053.37 → 936.68 (-11.1%) | -33.8% to +1.0% |
| Main → Diagnostics | Other transcription service | 6.92 → 2.75 (-60.2%) | 15.53 → 6.91 (-55.5%) | — |
| Main → Diagnostics | Remaining app and observer | 21.40 → 15.86 (-25.9%) | 45.83 → 33.01 (-28.0%) | — |
| Main → Diagnostics | Outside inference | 28.39 → 18.86 (-33.6%) | 61.97 → 39.50 (-36.3%) | -51.9% to -22.9% |
| Main → Diagnostics | Reply to key post | 5.07 → 4.44 (-12.5%) | 11.41 → 9.22 (-19.2%) | — |
| Main → Diagnostics | Key post to display | 4.89 → 5.26 (+7.5%) | 15.41 → 14.69 (-4.7%) | — |
| Main → Diagnostics | Stop to visible text | 367.07 → 338.63 (-7.7%) | 1,115.34 → 975.52 (-12.5%) | -34.0% to +1.4% |
| Main → Diagnostics | External stop request to receipt | 368.87 → 340.14 (-7.8%) | 1,117.32 → 976.73 (-12.6%) | — |
| Standard → Diagnostics | Start to initial panel visibility check | 1.99 → 1.77 (-11.3%) | 5.67 → 4.67 (-17.8%) | — |
| Standard → Diagnostics | Helper inference | 464.09 → 477.26 (+2.8%) | 1,194.20 → 1,212.76 (+1.6%) | -7.9% to +15.5% |
| Standard → Diagnostics | Other transcription service | 3.30 → 3.39 (+2.8%) | 9.88 → 10.31 (+4.3%) | — |
| Standard → Diagnostics | Remaining app and observer | 18.38 → 20.25 (+10.2%) | 47.46 → 49.92 (+5.2%) | — |
| Standard → Diagnostics | Outside inference | 22.07 → 24.03 (+8.9%) | 56.60 → 57.40 (+1.4%) | -10.4% to +34.1% |
| Standard → Diagnostics | Reply to key post | 5.97 → 5.77 (-3.4%) | 13.06 → 11.50 (-12.0%) | — |
| Standard → Diagnostics | Key post to display | 7.31 → 7.80 (+6.7%) | 21.86 → 23.42 (+7.1%) | — |
| Standard → Diagnostics | Stop to visible text | 486.50 → 500.73 (+2.9%) | 1,234.05 → 1,260.48 (+2.1%) | -8.8% to +18.5% |
| Standard → Diagnostics | External stop request to receipt | 487.37 → 502.38 (+3.1%) | 1,235.76 → 1,261.65 (+2.1%) | — |
| Earlier optimization → Standard | Start to initial panel visibility check | 2.57 → 2.52 (-1.9%) | 7.27 → 5.90 (-18.8%) | — |
| Earlier optimization → Standard | Helper inference | 639.45 → 705.15 (+10.3%) | 1,215.91 → 1,256.82 (+3.4%) | -4.9% to +17.1% |
| Earlier optimization → Standard | Other transcription service | 6.36 → 4.11 (-35.3%) | 13.96 → 15.78 (+13.1%) | — |
| Earlier optimization → Standard | Remaining app and observer | 24.40 → 25.27 (+3.6%) | 54.02 → 65.82 (+21.9%) | — |
| Earlier optimization → Standard | Outside inference | 31.94 → 30.14 (-5.6%) | 68.09 → 79.77 (+17.2%) | -9.3% to +58.9% |
| Earlier optimization → Standard | Reply to key post | 5.68 → 6.98 (+22.8%) | 12.02 → 20.72 (+72.3%) | — |
| Earlier optimization → Standard | Key post to display | 8.85 → 10.93 (+23.5%) | 25.17 → 35.63 (+41.5%) | — |
| Earlier optimization → Standard | Stop to visible text | 667.39 → 733.91 (+10.0%) | 1,290.51 → 1,334.67 (+3.4%) | -5.2% to +19.1% |
| Earlier optimization → Standard | External stop request to receipt | 668.36 → 735.46 (+10.0%) | 1,291.74 → 1,336.31 (+3.5%) | — |

The range describes sensitivity to the mix of paired trials on the same host. Variation between physical machines remains unknown. For each job the linked results also give timing by audio length, CPU by clip, first-to-last memory windows, warm peak samples, per-order data, cold resource percentiles and a separate distributed request after idle.

## Do the same trials slow down?

These are matched counts at identical positions in the input schedule, including differences smaller than 1 ms. Slower means the second arm took more time. Simultaneous increases can overlap. This is a check on the direction of changes across individual takes. It cannot assign a cause or establish a perceptible difference. Per-trial changes in the last two columns are in ms. They are different from the changes in absolute percentiles above.

| Run | Comparison | Process | Trials | Slower to display | Also slower in inference | Also slower outside inference | Median change | p95 of paired change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control | Main → Standard | Cold | 48 | 21 | 21 | 6 | -10.33 | +290.85 |
| Control | Main → Standard | Warm | 100 | 48 | 48 | 13 | -4.45 | +460.91 |
| Control | Main → Diagnostics | Cold | 48 | 20 | 20 | 5 | -14.52 | +328.44 |
| Control | Main → Diagnostics | Warm | 100 | 45 | 45 | 16 | -26.65 | +413.23 |
| Control | Standard → Diagnostics | Cold | 48 | 22 | 22 | 13 | -19.64 | +528.00 |
| Control | Standard → Diagnostics | Warm | 100 | 46 | 46 | 36 | -22.70 | +529.56 |
| Control | Earlier optimization → Standard | Cold | 24 | 10 | 10 | 7 | -30.39 | +505.19 |
| Control | Earlier optimization → Standard | Warm | 50 | 28 | 28 | 17 | +7.45 | +289.33 |
| First | Main → Standard | Cold | 48 | 15 | 15 | 7 | -100.34 | +330.38 |
| First | Main → Standard | Warm | 100 | 48 | 47 | 19 | -12.01 | +535.57 |
| First | Main → Diagnostics | Cold | 48 | 19 | 19 | 1 | -11.04 | +100.14 |
| First | Main → Diagnostics | Warm | 100 | 37 | 37 | 8 | -6.84 | +179.05 |
| First | Standard → Diagnostics | Cold | 48 | 18 | 17 | 13 | -6.68 | +267.32 |
| First | Standard → Diagnostics | Warm | 100 | 44 | 43 | 33 | -5.60 | +457.55 |
| First | Earlier optimization → Standard | Cold | 24 | 12 | 11 | 7 | +2.03 | +532.05 |
| First | Earlier optimization → Standard | Warm | 50 | 25 | 25 | 15 | +0.47 | +361.67 |
| Final | Main → Standard | Cold | 48 | 21 | 21 | 10 | -11.95 | +522.38 |
| Final | Main → Standard | Warm | 100 | 48 | 48 | 19 | -7.87 | +539.63 |
| Final | Main → Diagnostics | Cold | 48 | 25 | 24 | 11 | +3.29 | +472.96 |
| Final | Main → Diagnostics | Warm | 100 | 36 | 35 | 9 | -29.39 | +224.77 |
| Final | Standard → Diagnostics | Cold | 48 | 31 | 31 | 19 | +37.07 | +521.20 |
| Final | Standard → Diagnostics | Warm | 100 | 50 | 49 | 33 | -1.08 | +437.98 |
| Final | Earlier optimization → Standard | Cold | 24 | 11 | 10 | 7 | -40.04 | +339.95 |
| Final | Earlier optimization → Standard | Warm | 50 | 29 | 28 | 21 | +31.47 | +690.68 |

## Limits set by measured work

Each entry is the candidate-side contribution. Inference shares sum the measured times over the same trials. A quantile bound uses each take’s own non-negative time outside the helper. It asks what latency would remain if **every** other stage took zero time. This is a limit with the measured helper unchanged. Scheduling or the model itself could change that limit.

| Comparison | Helper share of total RSS | Share of physical footprint | Share of active CPU | Share of cold stop time | Share of warm stop time |
| --- | ---: | ---: | ---: | ---: | ---: |
| Main → Standard | 96.87% | 56.43% | 90.98% | 94.66% | 95.61% |
| Main → Diagnostics | 96.81% | 58.61% | 88.59% | 94.98% | 95.13% |
| Standard → Diagnostics | 96.81% | 57.14% | 90.97% | 95.26% | 95.58% |
| Earlier optimization → Standard | 96.81% | 56.40% | 91.58% | 93.54% | 95.15% |

| Comparison | Metric | Target | Candidate | Helper alone | Amount above budget in helper alone |
| --- | ---: | ---: | ---: | ---: | ---: |
| Main → Standard | Total RSS MiB | 154.249 | 1376.688 | 1333.562 | 1179.313 |
| Main → Standard | Physical footprint MiB | 20.882 | 26.365 | 14.879 | 0.000 |
| Main → Standard | Active CPU ms/min | 3366.133 | 10121.885 | 9208.519 | 5842.386 |
| Main → Standard | Post-delivery CPU ms | 3.227 | 9.139 | 0.569 | 0.000 |
| Main → Standard | Cold p50 ms | 243.199 | 440.868 | 416.462 | 173.263 |
| Main → Standard | Cold p95 ms | 518.474 | 913.512 | 883.196 | 364.722 |
| Main → Standard | Warm p50 ms | 206.601 | 391.726 | 371.810 | 165.209 |
| Main → Standard | Warm p95 ms | 576.966 | 1254.828 | 1196.403 | 619.438 |
| Main → Diagnostics | Total RSS MiB | 154.198 | 1376.453 | 1332.578 | 1178.380 |
| Main → Diagnostics | Physical footprint MiB | 18.796 | 27.505 | 16.121 | 0.000 |
| Main → Diagnostics | Active CPU ms/min | 3121.862 | 8537.051 | 7562.745 | 4440.883 |
| Main → Diagnostics | Post-delivery CPU ms | 3.279 | 14.744 | 0.258 | 0.000 |
| Main → Diagnostics | Cold p50 ms | 236.217 | 459.656 | 437.092 | 200.875 |
| Main → Diagnostics | Cold p95 ms | 697.166 | 1114.442 | 1038.899 | 341.733 |
| Main → Diagnostics | Warm p50 ms | 183.533 | 338.634 | 318.001 | 134.469 |
| Main → Diagnostics | Warm p95 ms | 557.670 | 975.521 | 936.682 | 379.012 |

A zero in the last column means the helper alone would fit. It does not imply that the app can vanish. Total idle and active cost is sensitive to app work and delayed cleanup. Fresh-worker increments include libraries and allocator state, so they are estimates of model-related cost. There is no subtraction of helper pages, failed operations or the app’s journal from the combined figures.

## Was simplification responsible for any change?

Each comparison uses matched PCM and an identical model within the job. Neither the input generation command nor matching clip durations alone guarantees identical bytes across VMs. The following groups use the full content hashes from the manifests. No observations from different jobs were pooled. Only the rows with the **same generated input in all three jobs** enter the cleanup table. All other pair results stay in the tables above and in the individually linked job reports.

| PCM SHA-256 prefix | Clip lengths in seconds (brief, short, medium, long) | Jobs |
| --- | ---: | ---: |
| 7072708dd2ea6af2 | 1.40625 / 2.9218125 / 6.5444375 / 18.9265 | [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904), [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861), [150907699912](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699912), [150907699719](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699719), [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912), [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890), [150934651914](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651914), [150934651907](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651907), [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955), [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943), [150986049964](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049964) |
| 0dd058032c37eaa4 | 1.40625 / 2.9218125 / 6.486375 / 18.9265 | [150986049990](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049990) |

The final comparison against the earlier optimization uses 6.486375 seconds of medium audio versus 6.5444375 for its earlier controls. The 929-sample difference occurs between hosts. The generator uses the system voice and converter. The retained manifest cannot explain which changed, or certify samples of the other lengths across hosts. The job remains internally comparable. No comparison across input groups is used to evaluate simplification.

The two post-cleanup runs use identical product sources. Variation in matched jobs is evidence of uncertainty between hosts. It cannot assign causation to a cleanup commit. Compare both launch orders and the timing ranges in the linked tables.

| Local comparison | Metric | Control pair | First pair after cleanup | Final pair |
| --- | ---: | ---: | ---: | ---: |
| Main → Standard | App physical MiB | 13.455 → 11.619 (-13.6%) | 13.424 → 11.510 (-14.3%) | 13.424 → 11.486 (-14.4%) |
| Main → Standard | Total physical MiB | 45.647 → 26.779 (-41.3%) | 45.256 → 26.568 (-41.3%) | 41.764 → 26.365 (-36.9%) |
| Main → Standard | Total RSS MiB | 1384.617 → 1375.898 (-0.6%) | 1388.523 → 1375.445 (-0.9%) | 1388.242 → 1376.688 (-0.8%) |
| Main → Standard | Unloaded physical MiB | 13.432 → 11.588 (-13.7%) | 13.424 → 11.502 (-14.3%) | 13.440 → 11.486 (-14.5%) |
| Main → Standard | Total post CPU ms | 28.822 → 6.403 (-77.8%) | 27.461 → 6.856 (-75.0%) | 32.265 → 9.139 (-71.7%) |
| Main → Standard | App active CPU ms/min | 1312.422 → 881.635 (-32.8%) | 1341.965 → 969.918 (-27.7%) | 1291.034 → 913.366 (-29.3%) |
| Main → Standard | Total active CPU ms/min | 8610.584 → 8404.034 (-2.4%) | 10749.992 → 10017.198 (-6.8%) | 10098.399 → 10121.885 (+0.2%) |
| Main → Standard | Launch to ready p50 ms | 229.74 → 193.90 (-15.6%) | 274.24 → 196.51 (-28.3%) | 240.02 → 187.20 (-22.0%) |
| Main → Standard | Launch to ready p95 ms | 433.49 → 245.00 (-43.5%) | 475.39 → 294.65 (-38.0%) | 346.51 → 311.79 (-10.0%) |
| Main → Standard | Cold visible p50 ms | 414.15 → 421.66 (+1.8%) | 581.85 → 491.75 (-15.5%) | 486.40 → 440.87 (-9.4%) |
| Main → Standard | Cold visible p95 ms | 622.32 → 673.70 (+8.3%) | 1,245.38 → 1,100.93 (-11.6%) | 1,036.95 → 913.51 (-11.9%) |
| Main → Standard | Warm visible p50 ms | 315.71 → 328.04 (+3.9%) | 408.24 → 385.48 (-5.6%) | 413.20 → 391.73 (-5.2%) |
| Main → Standard | Warm visible p95 ms | 1,074.77 → 1,069.91 (-0.5%) | 1,154.78 → 1,221.31 (+5.8%) | 1,153.93 → 1,254.83 (+8.7%) |
| Main → Standard | Warm outside p50 ms | 27.81 → 18.00 (-35.3%) | 31.03 → 20.05 (-35.4%) | 32.47 → 19.87 (-38.8%) |
| Main → Standard | Warm outside p95 ms | 58.79 → 39.76 (-32.4%) | 55.34 → 45.74 (-17.4%) | 59.29 → 51.09 (-13.8%) |
| Main → Diagnostics | App physical MiB | 13.408 → 11.525 (-14.0%) | 13.369 → 11.588 (-13.3%) | 13.361 → 11.384 (-14.8%) |
| Main → Diagnostics | Total physical MiB | 40.717 → 26.560 (-34.8%) | 40.537 → 26.474 (-34.7%) | 37.592 → 27.505 (-26.8%) |
| Main → Diagnostics | Total RSS MiB | 1388.594 → 1375.016 (-1.0%) | 1388.711 → 1375.367 (-1.0%) | 1387.781 → 1376.453 (-0.8%) |
| Main → Diagnostics | Unloaded physical MiB | 13.416 → 11.572 (-13.7%) | 13.330 → 11.588 (-13.1%) | 13.330 → 11.408 (-14.4%) |
| Main → Diagnostics | Total post CPU ms | 37.642 → 25.031 (-33.5%) | 24.474 → 20.109 (-17.8%) | 32.786 → 14.744 (-55.0%) |
| Main → Diagnostics | App active CPU ms/min | 1349.084 → 1030.869 (-23.6%) | 1305.739 → 1007.266 (-22.9%) | 1270.435 → 974.306 (-23.3%) |
| Main → Diagnostics | Total active CPU ms/min | 12877.298 → 12299.066 (-4.5%) | 7461.654 → 6977.259 (-6.5%) | 9365.586 → 8537.051 (-8.8%) |
| Main → Diagnostics | Launch to ready p50 ms | 214.46 → 188.28 (-12.2%) | 184.04 → 146.36 (-20.5%) | 229.87 → 192.33 (-16.3%) |
| Main → Diagnostics | Launch to ready p95 ms | 492.69 → 354.90 (-28.0%) | 389.21 → 322.05 (-17.3%) | 429.86 → 407.21 (-5.3%) |
| Main → Diagnostics | Cold visible p50 ms | 424.90 → 405.70 (-4.5%) | 324.62 → 305.89 (-5.8%) | 472.43 → 459.66 (-2.7%) |
| Main → Diagnostics | Cold visible p95 ms | 1,167.66 → 1,258.61 (+7.8%) | 912.50 → 589.84 (-35.4%) | 1,394.33 → 1,114.44 (-20.1%) |
| Main → Diagnostics | Warm visible p50 ms | 506.93 → 565.59 (+11.6%) | 267.83 → 264.63 (-1.2%) | 367.07 → 338.63 (-7.7%) |
| Main → Diagnostics | Warm visible p95 ms | 1,511.95 → 1,385.23 (-8.4%) | 865.00 → 788.34 (-8.9%) | 1,115.34 → 975.52 (-12.5%) |
| Main → Diagnostics | Warm outside p50 ms | 35.56 → 26.11 (-26.6%) | 26.60 → 16.16 (-39.2%) | 28.39 → 18.86 (-33.6%) |
| Main → Diagnostics | Warm outside p95 ms | 89.54 → 67.36 (-24.8%) | 44.39 → 30.84 (-30.5%) | 61.97 → 39.50 (-36.3%) |
| Standard → Diagnostics | App physical MiB | 11.533 → 11.447 (-0.7%) | 11.549 → 11.541 (-0.1%) | 11.603 → 11.494 (-0.9%) |
| Standard → Diagnostics | Total physical MiB | 27.263 → 26.287 (-3.6%) | 27.326 → 27.373 (+0.2%) | 26.693 → 26.818 (+0.5%) |
| Standard → Diagnostics | Total RSS MiB | 1376.516 → 1376.633 (+0.0%) | 1377.383 → 1376.094 (-0.1%) | 1376.133 → 1377.148 (+0.1%) |
| Standard → Diagnostics | Unloaded physical MiB | 11.580 → 11.478 (-0.9%) | 11.541 → 11.595 (+0.5%) | 11.619 → 11.478 (-1.2%) |
| Standard → Diagnostics | Total post CPU ms | 18.993 → 19.417 (+2.2%) | 16.888 → 20.433 (+21.0%) | 14.466 → 27.284 (+88.6%) |
| Standard → Diagnostics | App active CPU ms/min | 997.513 → 1063.628 (+6.6%) | 946.335 → 1034.760 (+9.3%) | 1008.001 → 1084.701 (+7.6%) |
| Standard → Diagnostics | Total active CPU ms/min | 13756.346 → 13451.258 (-2.2%) | 11673.697 → 11469.610 (-1.7%) | 11344.720 → 12017.133 (+5.9%) |
| Standard → Diagnostics | Launch to ready p50 ms | 248.69 → 261.84 (+5.3%) | 142.40 → 145.48 (+2.2%) | 214.62 → 233.71 (+8.9%) |
| Standard → Diagnostics | Launch to ready p95 ms | 420.68 → 389.30 (-7.5%) | 298.23 → 256.27 (-14.1%) | 460.32 → 366.72 (-20.3%) |
| Standard → Diagnostics | Cold visible p50 ms | 755.24 → 702.45 (-7.0%) | 341.74 → 328.25 (-3.9%) | 562.67 → 768.34 (+36.6%) |
| Standard → Diagnostics | Cold visible p95 ms | 1,371.23 → 1,282.56 (-6.5%) | 688.70 → 690.42 (+0.2%) | 1,275.11 → 1,235.41 (-3.1%) |
| Standard → Diagnostics | Warm visible p50 ms | 682.46 → 681.25 (-0.2%) | 536.45 → 539.09 (+0.5%) | 486.50 → 500.73 (+2.9%) |
| Standard → Diagnostics | Warm visible p95 ms | 1,480.75 → 1,449.25 (-2.1%) | 1,545.08 → 1,417.08 (-8.3%) | 1,234.05 → 1,260.48 (+2.1%) |
| Standard → Diagnostics | Warm outside p50 ms | 25.59 → 27.42 (+7.1%) | 22.51 → 23.04 (+2.4%) | 22.07 → 24.03 (+8.9%) |
| Standard → Diagnostics | Warm outside p95 ms | 69.90 → 61.73 (-11.7%) | 75.48 → 64.15 (-15.0%) | 56.60 → 57.40 (+1.4%) |

## Sensitivity to order and idle floor

One job, two separate app histories per comparison with both orders, except the earlier optimization which has a single order. The figures use the recorded first arm, then rotate which app runs first. Paired values are always printed in the direction of the comparison heading. The sleeping process is separate. The self-read is a process-counter calibration bracket in µs, with no subtraction from measured CPU.

| Comparison | First | Post CPU ms | Shared idle CPU ms | Warm visible p95 ms | Sleeper ms | Self-read median µs | 10 µs median µs | 100 ms energy nJ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Main → Standard | main | 30.505 → 10.683 (-65.0%) | 11.10463 → 0.54442 (-95.1%) | 1153.932 → 1238.232 (+7.3%) | 0 | 0.917 | 10.729 | 0 |
| Main → Standard | candidate | 34.026 → 7.596 (-77.7%) | 22.774 → 1.328 (-94.2%) | 1175.147 → 1256.214 (+6.9%) | 0 | 4.729 | 11.000 | 0 |
| Main → Diagnostics | main | 35.803 → 13.294 (-62.9%) | 13.960 → 5.057 (-63.8%) | 1051.876 → 1054.938 (+0.3%) | 0 | 0.917 | 10.458 | 0 |
| Main → Diagnostics | candidate | 29.769 → 16.193 (-45.6%) | 14.749 → 8.007 (-45.7%) | 1147.505 → 932.772 (-18.7%) | 0 | 2.188 | 11.229 | 0 |
| Standard → Diagnostics | twin | 15.560 → 24.501 (+57.5%) | 4.540 → 3.738 (-17.7%) | 1284.655 → 1295.389 (+0.8%) | 0 | 0.854 | 10.479 | 0 |
| Standard → Diagnostics | candidate | 13.371 → 30.067 (+124.9%) | 1.692 → 12.386 (+632.1%) | 1228.353 → 1221.371 (-0.6%) | 0 | 0.896 | 10.396 | 0 |
| Earlier optimization → Standard | candidate | 19.455 → 10.106 (-48.1%) | 12.709 → 1.344 (-89.4%) | 1290.506 → 1334.672 (+3.4%) | 0 | 2.125 | 10.750 | 0 |

### Tails in each launch order

The p95 is the second largest of 24 cold samples and third largest of 50 warm samples in an order. After pooling the two orders it is the third largest of 48 cold samples and sixth largest of 100 warm samples. A small number of unusually long requests can reverse the apparent direction. All values below are stop-to-visible times in ms. See [the final findings](../findings.md#why-the-pooled-cold-result-reverses-direction).

| Comparison | First | Cold p50 | Cold p95 | Warm p50 | Warm p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Main → Standard | main | 427.606 → 393.505 (-8.0%) | 1111.785 → 1459.591 (+31.3%) | 345.544 → 363.553 (+5.2%) | 1153.932 → 1238.232 (+7.3%) |
| Main → Standard | candidate | 495.829 → 473.735 (-4.5%) | 722.445 → 913.249 (+26.4%) | 485.042 → 429.411 (-11.5%) | 1175.147 → 1256.214 (+6.9%) |
| Main → Diagnostics | main | 360.992 → 388.083 (+7.5%) | 892.963 → 569.149 (-36.3%) | 345.463 → 326.667 (-5.4%) | 1051.876 → 1054.938 (+0.3%) |
| Main → Diagnostics | candidate | 575.082 → 779.496 (+35.5%) | 1394.332 → 1141.641 (-18.1%) | 422.067 → 359.901 (-14.7%) | 1147.505 → 932.772 (-18.7%) |
| Standard → Diagnostics | twin | 960.065 → 1068.474 (+11.3%) | 1370.949 → 1280.753 (-6.6%) | 557.454 → 609.815 (+9.4%) | 1284.655 → 1295.389 (+0.8%) |
| Standard → Diagnostics | candidate | 320.255 → 327.609 (+2.3%) | 571.137 → 466.122 (-18.4%) | 448.407 → 438.563 (-2.2%) | 1228.353 → 1221.371 (-0.6%) |
| Earlier optimization → Standard | candidate | 955.645 → 885.685 (-7.3%) | 1331.540 → 1191.003 (-10.6%) | 667.392 → 733.907 (+10.0%) | 1290.506 → 1334.672 (+3.4%) |

## How much work precedes the shared idle sample?

Each row uses one matched order against main. All columns are CPU milliseconds for app plus worker. The primary 600 seconds begin on that arm’s final warm receipt. The shared 600 seconds start later, after both arms complete their integrity checks. The primary interval ends first. These windows overlap. Subtracting shared CPU from primary CPU excludes the overlap and also subtracts the extra work at the end of the shared interval. The positive part therefore gives a **lower bound** on the work between receipt and the start of shared sampling, up to counter rounding. That period can include time waiting for the other arm. It does not measure one specific callback.

| Run | Comparison | First | Main from receipt | 90% budget | Candidate from receipt | Candidate shared | Minimum before shared | Shared after 10 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control | Main → Standard | main | 26.410 | 2.641 | 4.511 | 0.566 | 3.945 | 0.000 |
| Control | Main → Standard | candidate | 31.234 | 3.123 | 8.295 | 1.624 | 6.671 | 0.000 |
| Control | Main → Diagnostics | main | 43.637 | 4.364 | 28.875 | 17.340 | 11.535 | 17.222 |
| Control | Main → Diagnostics | candidate | 31.648 | 3.165 | 21.187 | 7.503 | 13.684 | 6.754 |
| First | Main → Standard | main | 26.424 | 2.642 | 5.064 | 0.137 | 4.927 | 0.000 |
| First | Main → Standard | candidate | 28.497 | 2.850 | 8.649 | 1.553 | 7.096 | 0.000 |
| First | Main → Diagnostics | main | 25.090 | 2.509 | 26.075 | 15.284 | 10.791 | 14.867 |
| First | Main → Diagnostics | candidate | 23.857 | 2.386 | 14.142 | 5.072 | 9.070 | 4.710 |
| Final | Main → Standard | main | 30.505 | 3.050 | 10.683 | 0.544 | 10.138 | 0.133 |
| Final | Main → Standard | candidate | 34.026 | 3.403 | 7.596 | 1.328 | 6.268 | 0.343 |
| Final | Main → Diagnostics | main | 35.803 | 3.580 | 13.294 | 5.057 | 8.237 | 3.714 |
| Final | Main → Diagnostics | candidate | 29.769 | 2.977 | 16.193 | 8.007 | 8.186 | 7.190 |

When the minimum already exceeds the 90% budget, eliminating all subsequent idle CPU would still miss the target on that order unless the earlier work changed too. A zero at the displayed precision cannot exclude a smaller cost. Moving required work across the receipt boundary could also change the latency or active charge. See those measures alongside this bound. The two windows must never be added.

## Numerical gates by order

| Comparison | Target | Orders meeting it | Orders tested |
| --- | ---: | ---: | ---: |
| Main → Standard | Post-delivery CPU ms | 0 | 2 |
| Main → Standard | Active CPU ms/min | 0 | 2 |
| Main → Standard | Resident MiB | 0 | 2 |
| Main → Standard | Physical footprint MiB | 0 | 2 |
| Main → Standard | Application footprint MiB | 0 | 2 |
| Main → Standard | Unloaded footprint MiB | 2 | 2 |
| Main → Standard | Application RSS MiB | 0 | 2 |
| Main → Standard | Unloaded RSS MiB | 0 | 2 |
| Main → Standard | Cold visible p50 ms | 0 | 2 |
| Main → Standard | Cold visible p95 ms | 0 | 2 |
| Main → Standard | Warm visible p50 ms | 0 | 2 |
| Main → Standard | Warm visible p95 ms | 0 | 2 |
| Main → Diagnostics | Post-delivery CPU ms | 0 | 2 |
| Main → Diagnostics | Active CPU ms/min | 0 | 2 |
| Main → Diagnostics | Resident MiB | 0 | 2 |
| Main → Diagnostics | Physical footprint MiB | 0 | 2 |
| Main → Diagnostics | Application footprint MiB | 0 | 2 |
| Main → Diagnostics | Unloaded footprint MiB | 2 | 2 |
| Main → Diagnostics | Application RSS MiB | 0 | 2 |
| Main → Diagnostics | Unloaded RSS MiB | 0 | 2 |
| Main → Diagnostics | Cold visible p50 ms | 0 | 2 |
| Main → Diagnostics | Cold visible p95 ms | 0 | 2 |
| Main → Diagnostics | Warm visible p50 ms | 0 | 2 |
| Main → Diagnostics | Warm visible p95 ms | 0 | 2 |

Use the comparison links at the top for the underlying scoring input and each order’s budget. Absolute goals apply independently. Clearing one ceiling cannot compensate for missing another.

## First popup and delivery after inference

Two costs can be easy to miss in the aggregate response time. The [original controller](https://github.com/imraghavojha/lightstt/blob/6090f82c45e584e778ac696627fb43e2e1238eeb/Sources/LightTTS/AppController.swift#L189) prepared the recording panel at startup. The [candidate presenter](../../../Sources/LightTTS/Views/Popup/PopupPresenter.swift) creates it on first display. The [initial visibility marker](../../../scripts/lab/observe.py) verifies visibility after the first show call, before file capture. It cannot establish pixel scanout, when a microphone opens or the time to a first audible sample. Launch-to-ready and this first call are disjoint. Their per-trial sum accounts for both intervals and excludes intervening fixture setup. Launch through first receipt is elapsed time including that setup and recording.

After the helper replies, [main](https://github.com/imraghavojha/lightstt/blob/6090f82c45e584e778ac696627fb43e2e1238eeb/Sources/LightTTS/FocusTarget.swift#L129) posts to the session and waits 10 ms between key down and up. The [new focus guard](../../../Sources/LightTTS/FocusTarget.swift#L273) rechecks publication and targets one process. The test validates the same receiver and the same foreground owner on both arms just before the post. The confirmation used here comes from the separate AppKit receiver after checking the whole text. The outcome can arrive before all sender work has finished. These measurements cover the whole path, including host scheduling and the destination. They do not isolate the cost of changing the posting API.

All numbers are ms, main → candidate. Slower counts compare corresponding trials. The columns for each summed interval use the same individual trial before taking a percentile. They are never sums of percentiles. In each job there are 48 new processes and 100 warm trials per arm.

### Main → Standard by stage

| Job | Interval | p50 | p95 | Slower |
| --- | ---: | ---: | ---: | ---: |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | First panel | 4.36 → 6.23 (+42.8%) | 8.43 → 10.68 (+26.7%) | 39 / 48 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Launch to ready + first panel | 234.44 → 199.09 (-15.1%) | 437.73 → 254.56 (-41.8%) | 12 / 48 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Launch through first receipt | 3,825.89 → 3,790.57 (-0.9%) | 4,137.28 → 4,093.34 (-1.1%) | 17 / 48 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Warm panel | 4.21 → 1.68 (-60.0%) | 7.81 → 3.63 (-53.5%) | 4 / 100 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Cold reply to display | 16.11 → 17.56 (+9.0%) | 25.56 → 34.22 (+33.9%) | 27 / 48 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Warm reply to post | 4.62 → 4.12 (-10.8%) | 9.84 → 8.26 (-16.1%) | 31 / 100 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Warm post to display | 3.99 → 5.23 (+30.9%) | 12.57 → 13.67 (+8.8%) | 63 / 100 |
| [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) | Warm reply to display | 9.26 → 9.40 (+1.6%) | 25.51 → 20.43 (-19.9%) | 51 / 100 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | First panel | 4.45 → 6.27 (+40.8%) | 14.18 → 11.91 (-16.0%) | 37 / 48 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Launch to ready + first panel | 284.44 → 204.82 (-28.0%) | 486.99 → 303.64 (-37.6%) | 9 / 48 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Launch through first receipt | 4,075.87 → 3,876.49 (-4.9%) | 5,049.91 → 4,611.07 (-8.7%) | 11 / 48 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Warm panel | 3.89 → 1.87 (-51.8%) | 9.77 → 4.00 (-59.0%) | 19 / 100 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Cold reply to display | 20.78 → 19.30 (-7.1%) | 41.50 → 41.32 (-0.4%) | 17 / 48 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Warm reply to post | 5.74 → 4.87 (-15.2%) | 13.35 → 10.29 (-23.0%) | 35 / 100 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Warm post to display | 5.05 → 6.24 (+23.6%) | 18.24 → 16.74 (-8.2%) | 55 / 100 |
| [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) | Warm reply to display | 10.96 → 11.26 (+2.8%) | 29.24 → 25.44 (-13.0%) | 44 / 100 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | First panel | 4.04 → 5.42 (+34.3%) | 6.89 → 13.55 (+96.8%) | 39 / 48 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Launch to ready + first panel | 243.81 → 192.38 (-21.1%) | 351.50 → 318.45 (-9.4%) | 13 / 48 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Launch through first receipt | 3,916.47 → 3,830.28 (-2.2%) | 4,522.18 → 4,604.65 (+1.8%) | 20 / 48 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Warm panel | 3.99 → 1.70 (-57.5%) | 6.36 → 3.99 (-37.3%) | 13 / 100 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Cold reply to display | 17.55 → 16.83 (-4.1%) | 32.48 → 37.83 (+16.5%) | 21 / 48 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Warm reply to post | 6.26 → 5.36 (-14.4%) | 13.27 → 10.39 (-21.8%) | 31 / 100 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Warm post to display | 5.95 → 6.10 (+2.5%) | 17.08 → 22.52 (+31.9%) | 56 / 100 |
| [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) | Warm reply to display | 12.83 → 11.59 (-9.6%) | 29.89 → 32.14 (+7.5%) | 43 / 100 |

### Main → Diagnostics by stage

| Job | Interval | p50 | p95 | Slower |
| --- | ---: | ---: | ---: | ---: |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | First panel | 3.81 → 5.73 (+50.2%) | 7.29 → 12.57 (+72.3%) | 40 / 48 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Launch to ready + first panel | 219.08 → 193.66 (-11.6%) | 497.18 → 367.47 (-26.1%) | 15 / 48 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Launch through first receipt | 3,850.43 → 3,785.56 (-1.7%) | 4,768.36 → 4,887.39 (+2.5%) | 17 / 48 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Warm panel | 4.44 → 1.84 (-58.6%) | 7.78 → 4.65 (-40.2%) | 10 / 100 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Cold reply to display | 16.03 → 14.20 (-11.4%) | 45.89 → 39.50 (-13.9%) | 14 / 48 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Warm reply to post | 6.92 → 6.55 (-5.3%) | 23.60 → 13.75 (-41.7%) | 37 / 100 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Warm post to display | 7.80 → 8.04 (+3.0%) | 28.37 → 29.15 (+2.8%) | 52 / 100 |
| [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) | Warm reply to display | 14.76 → 14.49 (-1.9%) | 52.09 → 42.19 (-19.0%) | 45 / 100 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | First panel | 3.42 → 4.58 (+33.9%) | 7.86 → 8.72 (+11.0%) | 42 / 48 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Launch to ready + first panel | 187.34 → 151.30 (-19.2%) | 394.20 → 328.56 (-16.7%) | 3 / 48 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Launch through first receipt | 3,725.33 → 3,647.75 (-2.1%) | 4,516.62 → 4,058.95 (-10.1%) | 15 / 48 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Warm panel | 3.96 → 1.67 (-57.9%) | 7.19 → 3.17 (-55.9%) | 7 / 100 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Cold reply to display | 12.22 → 10.24 (-16.2%) | 29.16 → 27.63 (-5.3%) | 14 / 48 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Warm reply to post | 4.10 → 3.29 (-19.7%) | 8.13 → 7.00 (-14.0%) | 23 / 100 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Warm post to display | 3.16 → 3.82 (+21.0%) | 11.25 → 11.60 (+3.1%) | 70 / 100 |
| [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) | Warm reply to display | 7.28 → 7.33 (+0.7%) | 19.62 → 16.04 (-18.3%) | 39 / 100 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | First panel | 4.34 → 5.85 (+34.7%) | 8.34 → 14.36 (+72.2%) | 42 / 48 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Launch to ready + first panel | 235.48 → 200.13 (-15.0%) | 437.86 → 415.09 (-5.2%) | 11 / 48 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Launch through first receipt | 3,884.91 → 3,853.92 (-0.8%) | 4,926.86 → 4,820.97 (-2.1%) | 22 / 48 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Warm panel | 4.05 → 1.73 (-57.1%) | 7.99 → 4.39 (-45.1%) | 12 / 100 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Cold reply to display | 16.12 → 17.17 (+6.6%) | 42.09 → 37.59 (-10.7%) | 19 / 48 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Warm reply to post | 5.07 → 4.44 (-12.5%) | 11.41 → 9.22 (-19.2%) | 27 / 100 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Warm post to display | 4.89 → 5.26 (+7.5%) | 15.41 → 14.69 (-4.7%) | 55 / 100 |
| [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) | Warm reply to display | 10.40 → 10.43 (+0.3%) | 27.65 → 21.23 (-23.2%) | 44 / 100 |

The first panel median increased in all six comparisons, including 4.04 → 5.42 ms in final Standard. The final first-panel p95 went from 6.89 to 13.55 ms. The earlier post-cleanup host had a smaller first-panel p95 than main. The combined launch-to-ready and first-panel median and p95 decreased on all six guests. The final Standard p95 from launch all the way to first receipt nevertheless rose 1.8%. Treat the first-panel increase as a real tradeoff. The faster ready marker alone overstates the first-use benefit. Warm panel medians and p95s decreased on every guest.

Warm reply-to-post medians fell and post-to-display medians rose on all six guests. Final Standard’s complete reply-to-display p95 rose 29.89 → 32.14 ms (+7.5%). On both earlier Standard guests that p95 fell. The net effect is inconsistent. Targeting the tested receiver protects against some wrong-recipient edits. It cannot prevent every [missed paste or late confirmation](../delivery.md#focus-changes-in-the-final-call).
