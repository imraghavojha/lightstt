# previous Standard → candidate Standard

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150986049990](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049990) · **success** · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Measurement validation passed. Use `--rows 150986049990` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../checks.md) for any failure outside measurement validation.

One paired run with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 899.817 → 853.046 (-5.2%) | 1282.889 → 1100.391 (-14.2%) | -21.9% to +5.1% |
| Other transcription service | 3.782 → 2.198 (-41.9%) | 14.889 → 5.242 (-64.8%) | — |
| Remaining app and observer | 39.844 → 37.868 (-5.0%) | 63.043 → 71.033 (+12.7%) | — |
| Outside inference | 45.192 → 40.324 (-10.8%) | 68.177 → 74.160 (+8.8%) | -17.9% to +540.5% |
| Stop to visible text | 955.645 → 885.685 (-7.3%) | 1331.540 → 1191.003 (-10.6%) | -19.7% to +5.9% |
| External stop request to receipt | 961.117 → 886.661 (-7.7%) | 1333.150 → 1192.202 (-10.6%) | -19.6% to +5.8% |
| Start to initial panel visibility check | 17.091 → 9.405 (-45.0%) | 31.718 → 16.579 (-47.7%) | — |
| Reply to key post | 12.859 → 14.280 (+11.1%) | 20.403 → 20.750 (+1.7%) | — |
| Key post to display | 12.559 → 12.606 (+0.4%) | 18.782 → 31.064 (+65.4%) | — |
| Launch to ready | 384.558 → 277.981 (-27.7%) | 479.438 → 412.816 (-13.9%) | -25.8% to +15.2% |
| Launch through first delivery | 4535.530 → 4350.378 (-4.1%) | 4942.450 → 4781.333 (-3.3%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 639.450 → 705.148 (+10.3%) | 1215.912 → 1256.820 (+3.4%) | -4.9% to +17.1% |
| Other transcription service | 6.359 → 4.113 (-35.3%) | 13.959 → 15.782 (+13.1%) | — |
| Remaining app and observer | 24.402 → 25.275 (+3.6%) | 54.017 → 65.824 (+21.9%) | — |
| Outside inference | 31.936 → 30.144 (-5.6%) | 68.092 → 79.775 (+17.2%) | -9.3% to +58.9% |
| Stop to visible text | 667.392 → 733.907 (+10.0%) | 1290.506 → 1334.672 (+3.4%) | -5.2% to +19.1% |
| External stop request to receipt | 668.360 → 735.464 (+10.0%) | 1291.745 → 1336.311 (+3.5%) | -5.1% to +18.9% |
| Start to initial panel visibility check | 2.575 → 2.525 (-1.9%) | 7.271 → 5.901 (-18.8%) | — |
| Reply to key post | 5.681 → 6.976 (+22.8%) | 12.023 → 20.720 (+72.3%) | — |
| Key post to display | 8.854 → 10.934 (+23.5%) | 25.173 → 35.631 (+41.5%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 13 | 339.207 → 401.953 (+18.5%) | 1215.912 → 1167.633 (-4.0%) | 21.042 → 19.283 (-8.4%) | 78.850 → 102.666 (+30.2%) | 360.249 → 415.147 (+15.2%) | 1294.761 → 1223.426 (-5.5%) |
| 2.922 | 26 | 640.644 → 632.587 (-1.3%) | 1187.442 → 1143.355 (-3.7%) | 31.936 → 30.284 (-5.2%) | 59.773 → 64.220 (+7.4%) | 673.073 → 662.795 (-1.5%) | 1227.004 → 1230.084 (+0.3%) |
| 6.486 | 7 | 753.108 → 898.574 (+19.3%) | 1131.783 → 1017.651 (-10.1%) | 43.024 → 38.368 (-10.8%) | 57.258 → 61.252 (+7.0%) | 787.394 → 946.735 (+20.2%) | 1189.042 → 1068.547 (-10.1%) |
| 18.927 | 4 | 1173.282 → 1296.627 (+10.5%) | 1258.028 → 1472.783 (+17.1%) | 53.255 → 73.918 (+38.8%) | 63.442 → 79.775 (+25.7%) | 1231.859 → 1370.545 (+11.3%) | 1303.648 → 1552.558 (+19.1%) |

## Measurement 1
Mini popup set to close immediately.

candidate `db44d0ec6a4c` then previous `b2012aa8b7b4`. Synthetic PCM digest `0dd058032c37eaa4d5c8e44f84e4cd5aaca87446a1c0e8a292603e1cc3d6759e`.

215.359 seconds of warm input per version. Shared idle 600.092 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.708 / 2.125 / 10.625 µs over 16 samples. Median at 10 µs requested work 10.750 µs. Process clock 100.001 ms vs task counter 100.002 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 19.089 → 9.878 (-48.3%) | 0.36650 → 0.22813 (-37.8%) | 19.455 → 10.106 (-48.1%) |
| 600 s after visible delivery · Interrupt wakes | 26.000 → 5.000 (-80.8%) | 1.000 → 1.000 (+0.0%) | 27.000 → 6.000 (-77.8%) |
| 600 s after visible delivery · Package wakes | 18.000 → 5.000 (-72.2%) | 1.00000 → 0.00000 (-100.0%) | 19.000 → 5.000 (-73.7%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 12.939 → 11.549 (-10.7%) | 26.113 → 14.941 (-42.8%) | 39.053 → 26.490 (-32.2%) |
| 600 s after visible delivery · RSS MiB | 52.250 → 43.891 (-16.0%) | 1335.219 → 1332.031 (-0.2%) | 1387.469 → 1375.922 (-0.8%) |
| 600 s after visible delivery · Disk read MiB | 0.00781 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00781 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Disk written MiB | 0.03906 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.03906 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 12.709 → 1.116 (-91.2%) | 0.00000 → 0.22813 (—) | 12.709 → 1.344 (-89.4%) |
| 600 s shared idle · Interrupt wakes | 23.000 → 2.000 (-91.3%) | 0.00000 → 1.00000 (—) | 23.000 → 3.000 (-87.0%) |
| 600 s shared idle · Package wakes | 15.000 → 2.000 (-86.7%) | 0.000 → 0.000 (—) | 15.000 → 2.000 (-86.7%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 12.939 → 11.549 (-10.7%) | 26.113 → 14.941 (-42.8%) | 39.053 → 26.490 (-32.2%) |
| 600 s shared idle · RSS MiB | 52.250 → 43.891 (-16.0%) | 1335.219 → 1332.031 (-0.2%) | 1387.469 → 1375.922 (-0.8%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.52800 → 0.81138 (+53.7%) | Exited | 0.52800 → 0.81138 (+53.7%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 2.000 (-33.3%) | Exited | 3.000 → 2.000 (-33.3%) |
| 60 s unloaded · Package wakes | 2.000 → 1.000 (-50.0%) | Exited | 2.000 → 1.000 (-50.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 12.908 → 11.549 (-10.5%) | Exited | 12.908 → 11.549 (-10.5%) |
| 60 s unloaded · RSS MiB | 52.250 → 43.922 (-15.9%) | Exited | 52.250 → 43.922 (-15.9%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1163.872 → 1120.757 (-3.7%) | 11642.755 → 12192.981 (+4.7%) | 12806.626 → 13313.738 (+4.0%) |
| Per input minute · Interrupt wakes | 872.868 → 862.560 (-1.2%) | 13.094 → 14.487 (+10.6%) | 885.962 → 877.047 (-1.0%) |
| Per input minute · Package wakes | 390.604 → 405.927 (+3.9%) | 4.458 → 4.458 (+0.0%) | 395.061 → 410.385 (+3.9%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.096 → 11.720 (-10.5%) | 40.004 → 14.988 (-62.5%) | 53.100 → 26.709 (-49.7%) |
| Per input minute · RSS MiB | 52.344 → 44.016 (-15.9%) | 1335.219 → 1332.078 (-0.2%) | 1387.562 → 1376.094 (-0.8%) |
| Per input minute · Disk read MiB | 0.81949 → 0.58768 (-28.3%) | 1.65748 → 0.74331 (-55.2%) | 2.477 → 1.331 (-46.3%) |
| Per input minute · Disk written MiB | 7.644 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.644 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.814 → 12.877 (-18.6%) | 146.613 → 123.426 (-15.8%) | 159.646 → 135.443 (-15.2%) |
| RSS | — | — | 1390.797 → 1379.203 (-0.8%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.126 → 2.236 (+5.1%) | 10.922 → 11.078 (+1.4%) |
| Model loaded | 28.376 → 14.142 (-50.2%) | 42.125 → 61.859 (+46.8%) |
| After all inputs | 46.098 → 20.801 (-54.9%) | 1332.156 → 1351.766 (+1.5%) |
| Model load increment | 26.250 → 11.907 (-54.6%) | 31.203 → 50.781 (+62.7%) |
| Model and inference increment | 43.972 → 18.565 (-57.8%) | 1321.234 → 1340.688 (+1.5%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 217.131 → 896.361 (+312.8%) | 10.193 → 32.752 (+221.3%) | 227.324 → 929.113 (+308.7%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2045.971 → 1842.195 (-10.0%) | 22154.317 → 23231.035 (+4.9%) | 24200.288 → 25073.230 (+3.6%) | 968.205 → 971.487 (+0.3%) | 439.795 → 370.872 (-15.7%) |
| short | 1389.455 → 1450.060 (+4.4%) | 14854.878 → 15732.594 (+5.9%) | 16244.333 → 17182.654 (+5.8%) | 884.593 → 881.434 (-0.4%) | 401.226 → 385.430 (-3.9%) |
| medium | 1037.490 → 928.212 (-10.5%) | 8703.639 → 8856.428 (+1.8%) | 9741.129 → 9784.640 (+0.4%) | 808.728 → 832.514 (+2.9%) | 389.828 → 393.792 (+1.0%) |
| long | 750.860 → 684.683 (-8.8%) | 7624.203 → 7961.300 (+4.4%) | 8375.064 → 8645.983 (+3.2%) | 794.125 → 816.316 (+2.8%) | 318.601 → 431.142 (+35.3%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.666 → 11.463 (-16.1%) | 33.910 → 15.246 (-55.0%) | 49.648 → 43.727 (-11.9%) | 1263.016 → 1262.758 (-0.0%) |
| 11–20 | 12.799 → 11.494 (-10.2%) | 36.559 → 15.660 (-57.2%) | 52.008 → 43.812 (-15.8%) | 1331.742 → 1329.781 (-0.1%) |
| 21–30 | 12.822 → 11.541 (-10.0%) | 36.582 → 14.793 (-59.6%) | 52.047 → 43.852 (-15.7%) | 1331.758 → 1331.531 (-0.0%) |
| 31–40 | 12.932 → 11.619 (-10.2%) | 37.520 → 14.598 (-61.1%) | 52.164 → 43.938 (-15.8%) | 1332.711 → 1331.648 (-0.1%) |
| 41–50 | 13.002 → 11.720 (-9.9%) | 37.723 → 14.793 (-60.8%) | 52.273 → 44.016 (-15.8%) | 1332.906 → 1331.867 (-0.1%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 400.205 → 383.571 (-4.2%) | 1196.167 → 1164.836 (-2.6%) | 1629.569 → 1539.106 (-5.6%) |
| CPU ms | p95 | 503.181 → 491.772 (-2.3%) | 1393.404 → 1442.819 (+3.5%) | 1912.822 → 1908.004 (-0.3%) |
| Interrupt wakes | p50 | 483.500 → 478.500 (-1.0%) | 2.000 → 2.000 (+0.0%) | 485.500 → 480.500 (-1.0%) |
| Interrupt wakes | p95 | 531.000 → 537.000 (+1.1%) | 2.000 → 2.000 (+0.0%) | 533.000 → 539.000 (+1.1%) |
| Package wakes | p50 | 238.000 → 245.000 (+2.9%) | 1.000 → 1.500 (+50.0%) | 239.000 → 246.000 (+2.9%) |
| Package wakes | p95 | 293.000 → 297.000 (+1.4%) | 2.000 → 2.000 (+0.0%) | 295.000 → 299.000 (+1.4%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.057 → 11.416 (-12.6%) | 32.379 → 14.090 (-56.5%) | 45.459 → 25.529 (-43.8%) |
| Physical footprint MiB | p95 | 13.158 → 11.486 (-12.7%) | 32.441 → 14.222 (-56.2%) | 45.521 → 25.662 (-43.6%) |
| Lifetime peak MiB | p50 | 13.135 → 11.627 (-11.5%) | 85.410 → 67.418 (-21.1%) | 98.553 → 79.068 (-19.8%) |
| Lifetime peak MiB | p95 | 13.236 → 11.689 (-11.7%) | 85.441 → 67.566 (-20.9%) | 98.646 → 79.208 (-19.7%) |
| RSS MiB | p50 | 48.609 → 43.680 (-10.1%) | 1260.266 → 1260.031 (-0.0%) | 1308.875 → 1303.719 (-0.4%) |
| RSS MiB | p95 | 48.656 → 43.719 (-10.1%) | 1260.297 → 1260.062 (-0.0%) | 1308.922 → 1303.750 (-0.4%) |
| Disk read MiB | p50 | 0.01400 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.02500 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.27300 → 0.37500 (+37.4%) | 0.50400 → 0.53900 (+6.9%) | 0.78100 → 0.91400 (+17.0%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.56046 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.56046 → 0.00000 (-100.0%) |
| 3 s | 0.56046 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.56046 → 0.00000 (-100.0%) |
| 10 s | 1.261 → 1.116 (-11.5%) | 0.00000 → 0.22813 (—) | 1.261 → 1.344 (+6.6%) |
| 30 s | 2.113 → 1.116 (-47.2%) | 0.00000 → 0.22813 (—) | 2.113 → 1.344 (-36.4%) |
| 60 s | 3.700 → 1.116 (-69.8%) | 0.00000 → 0.22813 (—) | 3.700 → 1.344 (-63.7%) |
| 120 s | 7.192 → 1.116 (-84.5%) | 0.00000 → 0.22813 (—) | 7.192 → 1.344 (-81.3%) |
| 300 s | 11.351 → 1.116 (-90.2%) | 0.00000 → 0.22813 (—) | 11.351 → 1.344 (-88.2%) |
| 600 s | 12.709 → 1.116 (-91.2%) | 0.00000 → 0.22813 (—) | 12.709 → 1.344 (-89.4%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 6308.38242 | 4210 | 2477 | 20.2677 | 21.6427 | 92.48438 |

The individual post-delivery windows were 600.033 s and 600.093 s. Unloaded time was 60.005 s. The unloaded sleeping process used 0.00000 ms CPU.
