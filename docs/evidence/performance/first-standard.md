# main Standard → candidate Standard

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) · **failure** · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Measurement validation passed. The numerical gate rejected 22 of 24 checks. Use `--rows 150934651912` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../first-checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 548.127 → 458.928 (-16.3%) | 1185.171 → 1020.715 (-13.9%) | -36.0% to +4.1% |
| Other transcription service | 4.344 → 1.718 (-60.5%) | 8.177 → 6.049 (-26.0%) | — |
| Remaining app and observer | 32.429 → 26.305 (-18.9%) | 71.192 → 59.195 (-16.9%) | — |
| Outside inference | 36.638 → 28.440 (-22.4%) | 76.969 → 61.169 (-20.5%) | -80.3% to +33.2% |
| Stop to visible text | 581.854 → 491.754 (-15.5%) | 1245.381 → 1100.926 (-11.6%) | -37.1% to +2.4% |
| External stop request to receipt | 583.035 → 492.889 (-15.5%) | 1247.641 → 1102.290 (-11.7%) | -37.1% to +2.4% |
| Start to initial panel visibility check | 4.450 → 6.267 (+40.8%) | 14.175 → 11.906 (-16.0%) | — |
| Reply to key post | 12.695 → 10.357 (-18.4%) | 20.725 → 18.151 (-12.4%) | — |
| Key post to display | 8.590 → 8.740 (+1.7%) | 18.802 → 20.701 (+10.1%) | — |
| Launch to ready | 274.244 → 196.510 (-28.3%) | 475.394 → 294.648 (-38.0%) | -42.6% to -18.7% |
| Launch through first delivery | 4075.872 → 3876.489 (-4.9%) | 5049.906 → 4611.074 (-8.7%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 378.911 → 369.053 (-2.6%) | 1102.807 → 1165.901 (+5.7%) | -8.0% to +16.2% |
| Other transcription service | 7.129 → 3.395 (-52.4%) | 12.486 → 8.664 (-30.6%) | — |
| Remaining app and observer | 23.625 → 16.732 (-29.2%) | 46.259 → 38.440 (-16.9%) | — |
| Outside inference | 31.026 → 20.046 (-35.4%) | 55.345 → 45.735 (-17.4%) | -30.7% to +5.9% |
| Stop to visible text | 408.241 → 385.480 (-5.6%) | 1154.780 → 1221.307 (+5.8%) | -7.3% to +14.6% |
| External stop request to receipt | 410.278 → 386.229 (-5.9%) | 1158.294 → 1223.082 (+5.6%) | -7.4% to +14.1% |
| Start to initial panel visibility check | 3.893 → 1.875 (-51.8%) | 9.769 → 4.004 (-59.0%) | — |
| Reply to key post | 5.737 → 4.867 (-15.2%) | 13.352 → 10.287 (-23.0%) | — |
| Key post to display | 5.050 → 6.245 (+23.6%) | 18.240 → 16.743 (-8.2%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 294.692 → 307.295 (+4.3%) | 957.609 → 1165.901 (+21.8%) | 28.981 → 17.404 (-39.9%) | 46.876 → 56.997 (+21.6%) | 318.506 → 324.690 (+1.9%) | 1004.485 → 1222.898 (+21.7%) |
| 2.922 | 52 | 395.169 → 338.577 (-14.3%) | 1037.321 → 1052.843 (+1.5%) | 29.887 → 20.046 (-32.9%) | 60.228 → 45.735 (-24.1%) | 425.780 → 359.986 (-15.5%) | 1099.759 → 1098.579 (-0.1%) |
| 6.544 | 14 | 558.706 → 482.537 (-13.6%) | 1213.174 → 1155.034 (-4.8%) | 36.024 → 22.920 (-36.4%) | 55.345 → 42.248 (-23.7%) | 604.496 → 503.351 (-16.7%) | 1266.142 → 1191.849 (-5.9%) |
| 18.927 | 8 | 1098.635 → 1086.153 (-1.1%) | 1334.913 → 1304.589 (-2.3%) | 50.391 → 39.962 (-20.7%) | 82.557 → 52.896 (-35.9%) | 1154.033 → 1126.286 (-2.4%) | 1417.470 → 1348.960 (-4.8%) |

## Measurement 1
Mini popup with confirmation.

main `6090f82c45e5` then candidate `a867d0340da7`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 26.424 → 5.064 (-80.8%) | 2.64241 | 0.11787 | Missed |
| Active CPU ms/min | 9617.386 → 8289.006 (-13.8%) | 3205.79537 | 7371.39068 | Missed |
| Resident MiB | 1388.750 → 1375.828 (-0.9%) | 154.30556 | 1332.00000 | Missed |
| Physical footprint MiB | 45.662 → 26.427 (-42.1%) | 22.83118 | 14.94141 | Missed |
| Application footprint MiB | 13.533 → 11.486 (-15.1%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.518 → 11.455 (-15.3%) | 19.07349 | — | Met |
| Application RSS MiB | 53.484 → 43.828 (-18.1%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.438 → 43.797 (-18.0%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 410.751 → 370.818 (-9.7%) | 205.37550 | 351.92400 | Missed |
| Cold visible p95 ms | 1347.543 → 1100.926 (-18.3%) | 673.77150 | 1020.71500 | Missed |
| Warm visible p50 ms | 346.624 → 335.086 (-3.3%) | 173.31200 | 315.53600 | Missed |
| Warm visible p95 ms | 1153.287 → 948.062 (-17.8%) | 576.64350 | 920.60100 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.019 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.708 / 8.792 µs over 16 samples. Median at 10 µs requested work 10.458 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 26.299 → 4.946 (-81.2%) | 0.12471 → 0.11787 (-5.5%) | 26.424 → 5.064 (-80.8%) |
| 600 s after visible delivery · Interrupt wakes | 28.000 → 6.000 (-78.6%) | 1.000 → 1.000 (+0.0%) | 29.000 → 7.000 (-75.9%) |
| 600 s after visible delivery · Package wakes | 9.00000 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 9.00000 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.533 → 11.486 (-15.1%) | 32.129 → 14.941 (-53.5%) | 45.662 → 26.427 (-42.1%) |
| 600 s after visible delivery · RSS MiB | 53.484 → 43.828 (-18.1%) | 1335.266 → 1332.000 (-0.2%) | 1388.750 → 1375.828 (-0.9%) |
| 600 s after visible delivery · Disk read MiB | 0.04688 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.04688 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 12.98396 → 0.13679 (-98.9%) | 0.12471 → 0.00000 (-100.0%) | 13.10867 → 0.13679 (-99.0%) |
| 600 s shared idle · Interrupt wakes | 24.000 → 1.000 (-95.8%) | 1.00000 → 0.00000 (-100.0%) | 25.000 → 1.000 (-96.0%) |
| 600 s shared idle · Package wakes | 8.00000 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 8.00000 → 0.00000 (-100.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.533 → 11.486 (-15.1%) | 32.129 → 14.941 (-53.5%) | 45.662 → 26.427 (-42.1%) |
| 600 s shared idle · RSS MiB | 53.484 → 43.828 (-18.1%) | 1335.266 → 1332.000 (-0.2%) | 1388.750 → 1375.828 (-0.9%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 10.10258 → 0.63158 (-93.7%) | Exited | 10.10258 → 0.63158 (-93.7%) |
| 60 s unloaded · Interrupt wakes | 4.000 → 4.000 (+0.0%) | Exited | 4.000 → 4.000 (+0.0%) |
| 60 s unloaded · Package wakes | 2.000 → 2.000 (+0.0%) | Exited | 2.000 → 2.000 (+0.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.518 → 11.455 (-15.3%) | Exited | 13.518 → 11.455 (-15.3%) |
| 60 s unloaded · RSS MiB | 53.438 → 43.797 (-18.0%) | Exited | 53.438 → 43.797 (-18.0%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1286.229 → 917.616 (-28.7%) | 8331.157 → 7371.391 (-11.5%) | 9617.386 → 8289.006 (-13.8%) |
| Per input minute · Interrupt wakes | 874.005 → 910.989 (+4.2%) | 13.904 → 13.070 (-6.0%) | 887.909 → 924.059 (+4.1%) |
| Per input minute · Package wakes | 387.365 → 423.794 (+9.4%) | 5.005 → 5.005 (+0.0%) | 392.371 → 428.799 (+9.3%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.705 → 11.658 (-14.9%) | 32.160 → 14.941 (-53.5%) | 45.865 → 26.599 (-42.0%) |
| Per input minute · RSS MiB | 53.594 → 43.953 (-18.0%) | 1335.297 → 1332.000 (-0.2%) | 1388.891 → 1375.953 (-0.9%) |
| Per input minute · Disk read MiB | 0.16837 → 0.22485 (+33.5%) | 0.00000 → 0.00217 (—) | 0.16837 → 0.22702 (+34.8%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.518 → 12.814 (-17.4%) | 149.926 → 123.551 (-17.6%) | 164.537 → 135.396 (-17.7%) |
| RSS | — | — | 1390.922 → 1378.734 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.157 → 2.251 (+4.3%) | 10.953 → 11.109 (+1.4%) |
| Model loaded | 33.486 → 11.564 (-65.5%) | 69.828 → 41.984 (-39.9%) |
| After all inputs | 50.785 → 19.191 (-62.2%) | 1359.469 → 1332.016 (-2.0%) |
| Model load increment | 31.329 → 9.313 (-70.3%) | 58.875 → 30.875 (-47.6%) |
| Model and inference increment | 48.628 → 16.940 (-65.2%) | 1348.516 → 1320.906 (-2.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 780.680 → 291.785 (-62.6%) | 57.919 → 20.740 (-64.2%) | 838.600 → 312.526 (-62.7%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2478.107 → 1577.697 (-36.3%) | 14260.757 → 17466.964 (+22.5%) | 16738.865 → 19044.662 (+13.8%) | 1020.718 → 1040.410 (+1.9%) | 479.179 → 410.256 (-14.4%) |
| short | 1594.560 → 1120.898 (-29.7%) | 9978.478 → 8638.403 (-13.4%) | 11573.038 → 9759.301 (-15.7%) | 916.976 → 898.810 (-2.0%) | 384.640 → 423.341 (+10.1%) |
| medium | 1031.622 → 753.449 (-27.0%) | 5159.496 → 4375.748 (-15.2%) | 6191.117 → 5129.197 (-17.2%) | 829.057 → 838.225 (+1.1%) | 354.936 → 403.396 (+13.7%) |
| long | 822.430 → 613.940 (-25.4%) | 7158.613 → 5463.226 (-23.7%) | 7981.044 → 6077.166 (-23.9%) | 794.917 → 805.220 (+1.3%) | 367.738 → 351.095 (-4.5%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.940 → 11.392 (-18.3%) | 34.863 → 15.379 (-55.9%) | 50.656 → 43.625 (-13.9%) | 1263.227 → 1262.828 (-0.0%) |
| 11–20 | 13.205 → 11.424 (-13.5%) | 43.746 → 16.613 (-62.0%) | 53.109 → 43.719 (-17.7%) | 1329.781 → 1329.586 (-0.0%) |
| 21–30 | 13.330 → 11.470 (-14.0%) | 27.778 → 13.980 (-49.7%) | 53.250 → 43.758 (-17.8%) | 1330.906 → 1329.773 (-0.1%) |
| 31–40 | 13.455 → 11.564 (-14.1%) | 31.488 → 14.551 (-53.8%) | 53.391 → 43.836 (-17.9%) | 1334.625 → 1331.594 (-0.2%) |
| 41–50 | 13.588 → 11.627 (-14.4%) | 31.676 → 14.785 (-53.3%) | 53.523 → 43.922 (-17.9%) | 1334.797 → 1331.812 (-0.2%) |

## Measurement 2
Mini popup with confirmation.

candidate `a867d0340da7` then main `6090f82c45e5`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 28.497 → 8.649 (-69.7%) | 2.84973 | 0.68917 | Missed |
| Active CPU ms/min | 11882.598 → 11745.389 (-1.2%) | 3960.86605 | 10723.16802 | Missed |
| Resident MiB | 1388.297 → 1375.062 (-1.0%) | 154.25521 | 1331.15625 | Missed |
| Physical footprint MiB | 44.850 → 26.709 (-40.4%) | 22.42493 | 15.17578 | Missed |
| Application footprint MiB | 13.315 → 11.533 (-13.4%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.330 → 11.549 (-13.4%) | 19.07349 | — | Met |
| Application RSS MiB | 53.266 → 43.906 (-17.6%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.250 → 43.891 (-17.6%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 879.870 → 602.844 (-31.5%) | 439.93500 | 562.91500 | Missed |
| Cold visible p95 ms | 1211.264 → 796.276 (-34.3%) | 605.63200 | 758.57700 | Missed |
| Warm visible p50 ms | 485.141 → 582.957 (+20.2%) | 242.57050 | 555.91200 | Missed |
| Warm visible p95 ms | 1177.551 → 1222.898 (+3.9%) | 588.77550 | 1178.34500 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.106 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.833 / 2.312 / 22.917 µs over 16 samples. Median at 10 µs requested work 11.292 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 28.257 → 7.960 (-71.8%) | 0.24021 → 0.68917 (+186.9%) | 28.497 → 8.649 (-69.7%) |
| 600 s after visible delivery · Interrupt wakes | 29.000 → 6.000 (-79.3%) | 1.000 → 2.000 (+100.0%) | 30.000 → 8.000 (-73.3%) |
| 600 s after visible delivery · Package wakes | 15.000 → 1.000 (-93.3%) | 0.00000 → 1.00000 (—) | 15.000 → 2.000 (-86.7%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.315 → 11.533 (-13.4%) | 31.535 → 15.176 (-51.9%) | 44.850 → 26.709 (-40.4%) |
| 600 s after visible delivery · RSS MiB | 53.266 → 43.906 (-17.6%) | 1335.031 → 1331.156 (-0.3%) | 1388.297 → 1375.062 (-1.0%) |
| 600 s after visible delivery · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 13.96100 → 0.86337 (-93.8%) | 0.00000 → 0.68917 (—) | 13.961 → 1.553 (-88.9%) |
| 600 s shared idle · Interrupt wakes | 25.000 → 2.000 (-92.0%) | 0.00000 → 2.00000 (—) | 25.000 → 4.000 (-84.0%) |
| 600 s shared idle · Package wakes | 11.00000 → 0.00000 (-100.0%) | 0.00000 → 1.00000 (—) | 11.000 → 1.000 (-90.9%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.315 → 11.533 (-13.4%) | 31.535 → 15.176 (-51.9%) | 44.850 → 26.709 (-40.4%) |
| 600 s shared idle · RSS MiB | 53.266 → 43.906 (-17.6%) | 1335.031 → 1331.156 (-0.3%) | 1388.297 → 1375.062 (-1.0%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 4.11317 → 0.39029 (-90.5%) | Exited | 4.11317 → 0.39029 (-90.5%) |
| 60 s unloaded · Interrupt wakes | 6.000 → 2.000 (-66.7%) | Exited | 6.000 → 2.000 (-66.7%) |
| 60 s unloaded · Package wakes | 4.00000 → 0.00000 (-100.0%) | Exited | 4.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.330 → 11.549 (-13.4%) | Exited | 13.330 → 11.549 (-13.4%) |
| 60 s unloaded · RSS MiB | 53.250 → 43.891 (-17.6%) | Exited | 53.250 → 43.891 (-17.6%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1397.700 → 1022.221 (-26.9%) | 10484.898 → 10723.168 (+2.3%) | 11882.598 → 11745.389 (-1.2%) |
| Per input minute · Interrupt wakes | 868.443 → 870.390 (+0.2%) | 13.626 → 14.182 (+4.1%) | 882.069 → 884.572 (+0.3%) |
| Per input minute · Package wakes | 396.264 → 394.317 (-0.5%) | 5.005 → 5.284 (+5.6%) | 401.269 → 399.601 (-0.4%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.424 → 11.720 (-12.7%) | 31.535 → 15.254 (-51.6%) | 44.959 → 26.974 (-40.0%) |
| Per input minute · RSS MiB | 53.406 → 44.016 (-17.6%) | 1335.031 → 1331.234 (-0.3%) | 1388.438 → 1375.250 (-0.9%) |
| Per input minute · Disk read MiB | 0.77124 → 0.51597 (-33.1%) | 1.10472 → 0.67999 (-38.4%) | 1.876 → 1.196 (-36.2%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.768 → 12.830 (-18.6%) | 153.832 → 123.660 (-19.6%) | 166.975 → 135.256 (-19.0%) |
| RSS | — | — | 1390.672 → 1378.297 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.157 → 2.251 (+4.3%) | 10.953 → 11.094 (+1.3%) |
| Model loaded | 28.424 → 11.533 (-59.4%) | 42.109 → 41.953 (-0.4%) |
| After all inputs | 46.473 → 18.457 (-60.3%) | 1332.547 → 1331.891 (-0.0%) |
| Model load increment | 26.266 → 9.282 (-64.7%) | 31.156 → 30.859 (-1.0%) |
| Model and inference increment | 44.315 → 16.206 (-63.4%) | 1321.594 → 1320.797 (-0.1%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 365.324 → 1659.849 (+354.4%) | 29.283 → 60.833 (+107.7%) | 394.607 → 1720.682 (+336.0%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2872.448 → 1801.793 (-37.3%) | 21051.029 → 22763.390 (+8.1%) | 23923.476 → 24565.183 (+2.7%) | 1001.026 → 1024.000 (+2.3%) | 456.205 → 410.256 (-10.1%) |
| short | 1723.636 → 1294.290 (-24.9%) | 12118.115 → 12247.690 (+1.1%) | 13841.751 → 13541.980 (-2.2%) | 874.326 → 897.230 (+2.6%) | 427.290 → 433.609 (+1.5%) |
| medium | 1088.761 → 848.030 (-22.1%) | 8165.267 → 8480.458 (+3.9%) | 9254.028 → 9328.488 (+0.8%) | 836.916 → 836.916 (+0.0%) | 293.379 → 403.396 (+37.5%) |
| long | 868.305 → 640.227 (-26.3%) | 7684.381 → 7629.435 (-0.7%) | 8552.686 → 8269.662 (-3.3%) | 814.731 → 817.901 (+0.4%) | 395.477 → 343.170 (-13.2%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.830 → 11.244 (-18.7%) | 34.910 → 15.504 (-55.6%) | 50.633 → 43.484 (-14.1%) | 1263.266 → 1262.820 (-0.0%) |
| 11–20 | 13.893 → 11.392 (-18.0%) | 43.738 → 16.770 (-61.7%) | 53.016 → 43.695 (-17.6%) | 1329.750 → 1329.633 (-0.0%) |
| 21–30 | 13.174 → 11.431 (-13.2%) | 46.645 → 14.223 (-69.5%) | 53.109 → 43.750 (-17.6%) | 1332.680 → 1330.031 (-0.2%) |
| 31–40 | 13.330 → 11.580 (-13.1%) | 30.965 → 14.793 (-52.2%) | 53.234 → 43.898 (-17.5%) | 1334.453 → 1330.789 (-0.3%) |
| 41–50 | 13.354 → 11.689 (-12.5%) | 31.176 → 14.988 (-51.9%) | 53.320 → 44.000 (-17.5%) | 1334.664 → 1330.984 (-0.3%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 325.024 → 242.342 (-25.4%) | 592.161 → 598.764 (+1.1%) | 916.374 → 837.018 (-8.7%) |
| CPU ms | p95 | 608.429 → 433.272 (-28.8%) | 1724.425 → 1403.554 (-18.6%) | 2344.486 → 1806.182 (-23.0%) |
| Interrupt wakes | p50 | 435.000 → 434.000 (-0.2%) | 2.000 → 2.000 (+0.0%) | 437.000 → 436.000 (-0.2%) |
| Interrupt wakes | p95 | 531.000 → 521.000 (-1.9%) | 3.000 → 2.000 (-33.3%) | 533.000 → 523.000 (-1.9%) |
| Package wakes | p50 | 256.000 → 272.500 (+6.4%) | 1.000 → 2.000 (+100.0%) | 257.500 → 274.000 (+6.4%) |
| Package wakes | p95 | 310.000 → 302.000 (-2.6%) | 2.000 → 2.000 (+0.0%) | 310.000 → 303.000 (-2.3%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.486 → 11.322 (-16.0%) | 32.574 → 14.285 (-56.1%) | 46.053 → 25.599 (-44.4%) |
| Physical footprint MiB | p95 | 13.580 → 11.377 (-16.2%) | 32.629 → 14.301 (-56.2%) | 46.193 → 25.677 (-44.4%) |
| Lifetime peak MiB | p50 | 13.564 → 11.486 (-15.3%) | 85.613 → 67.629 (-21.0%) | 99.178 → 79.115 (-20.2%) |
| Lifetime peak MiB | p95 | 13.658 → 11.564 (-15.3%) | 85.660 → 67.660 (-21.0%) | 99.287 → 79.209 (-20.2%) |
| RSS MiB | p50 | 49.648 → 43.516 (-12.4%) | 1260.438 → 1260.109 (-0.0%) | 1310.078 → 1303.625 (-0.5%) |
| RSS MiB | p95 | 49.719 → 43.562 (-12.4%) | 1260.453 → 1260.125 (-0.0%) | 1310.172 → 1303.672 (-0.5%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.13700 → 0.34800 (+154.0%) | 0.64100 → 0.50400 (-21.4%) | 0.77700 → 0.85200 (+9.7%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.37817 → 0.13679 (-63.8%) | 0.12471 → 0.00000 (-100.0%) | 0.50288 → 0.13679 (-72.8%) |
| 30 s | 0.84379 → 0.13679 (-83.8%) | 0.12471 → 0.00000 (-100.0%) | 0.96850 → 0.13679 (-85.9%) |
| 60 s | 0.88713 → 0.13679 (-84.6%) | 0.12471 → 0.00000 (-100.0%) | 1.01184 → 0.13679 (-86.5%) |
| 120 s | 3.02633 → 0.13679 (-95.5%) | 0.12471 → 0.00000 (-100.0%) | 3.15104 → 0.13679 (-95.7%) |
| 300 s | 10.93829 → 0.13679 (-98.7%) | 0.12471 → 0.00000 (-100.0%) | 11.06300 → 0.13679 (-98.8%) |
| 600 s | 12.98396 → 0.13679 (-98.9%) | 0.12471 → 0.00000 (-100.0%) | 13.10867 → 0.13679 (-99.0%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4608.0325 | 4222 | 2473 | 20.22083 | 21.61145 | 92.5625 |

The individual post-delivery windows were 600.028 s and 600.022 s. Unloaded time was 60.020 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 404.969 → 319.808 (-21.0%) | 1119.294 → 844.818 (-24.5%) | 1546.683 → 1139.416 (-26.3%) |
| CPU ms | p95 | 524.335 → 408.191 (-22.2%) | 1443.720 → 1047.156 (-27.5%) | 1909.099 → 1455.346 (-23.8%) |
| Interrupt wakes | p50 | 471.000 → 445.500 (-5.4%) | 2.000 → 2.000 (+0.0%) | 473.000 → 447.500 (-5.4%) |
| Interrupt wakes | p95 | 538.000 → 534.000 (-0.7%) | 2.000 → 2.000 (+0.0%) | 540.000 → 536.000 (-0.7%) |
| Package wakes | p50 | 242.500 → 259.500 (+7.0%) | 2.000 → 1.000 (-50.0%) | 243.000 → 260.500 (+7.2%) |
| Package wakes | p95 | 294.000 → 299.000 (+1.7%) | 2.000 → 2.000 (+0.0%) | 296.000 → 301.000 (+1.7%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.502 → 11.338 (-16.0%) | 32.582 → 14.293 (-56.1%) | 46.092 → 25.638 (-44.4%) |
| Physical footprint MiB | p95 | 13.564 → 11.439 (-15.7%) | 32.629 → 14.348 (-56.0%) | 46.147 → 25.740 (-44.2%) |
| Lifetime peak MiB | p50 | 13.580 → 11.494 (-15.4%) | 85.629 → 67.644 (-21.0%) | 99.217 → 79.146 (-20.2%) |
| Lifetime peak MiB | p95 | 13.643 → 11.595 (-15.0%) | 85.660 → 67.676 (-21.0%) | 99.287 → 79.240 (-20.2%) |
| RSS MiB | p50 | 49.664 → 43.547 (-12.3%) | 1260.438 → 1260.125 (-0.0%) | 1310.109 → 1303.656 (-0.5%) |
| RSS MiB | p95 | 49.719 → 43.609 (-12.3%) | 1260.469 → 1260.156 (-0.0%) | 1310.141 → 1303.750 (-0.5%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.01200 → 0.00400 (-66.7%) | 0.000 → 0.000 (—) | 0.01200 → 0.00400 (-66.7%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.40696 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.40696 → 0.00000 (-100.0%) |
| 3 s | 0.40696 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.40696 → 0.00000 (-100.0%) |
| 10 s | 1.25929 → 0.86337 (-31.4%) | 0.00000 → 0.68917 (—) | 1.259 → 1.553 (+23.3%) |
| 30 s | 3.09967 → 0.86337 (-72.1%) | 0.00000 → 0.68917 (—) | 3.100 → 1.553 (-49.9%) |
| 60 s | 3.09967 → 0.86337 (-72.1%) | 0.00000 → 0.68917 (—) | 3.100 → 1.553 (-49.9%) |
| 120 s | 6.08904 → 0.86337 (-85.8%) | 0.00000 → 0.68917 (—) | 6.089 → 1.553 (-74.5%) |
| 300 s | 13.49783 → 0.86337 (-93.6%) | 0.00000 → 0.68917 (—) | 13.498 → 1.553 (-88.5%) |
| 600 s | 13.96100 → 0.86337 (-93.8%) | 0.00000 → 0.68917 (—) | 13.961 → 1.553 (-88.9%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5198.00942 | 4470 | 2561 | 20.18958 | 22.18958 | 92.17188 |

The individual post-delivery windows were 600.140 s and 600.079 s. Unloaded time was 60.018 s. The unloaded sleeping process used 0.00000 ms CPU.
