# main Standard → candidate Standard

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) · **success** · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Measurement validation passed. The control workflow graded measurement validity only. I reapplied the final numerical budget to these observations offline. The numerical gate rejected 22 of 24 checks. Use `--rows 150907699904` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../control-checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 379.729 → 391.476 (+3.1%) | 592.048 → 628.632 (+6.2%) | -38.7% to +48.3% |
| Other transcription service | 3.864 → 1.246 (-67.8%) | 5.016 → 2.205 (-56.0%) | — |
| Remaining app and observer | 26.919 → 22.924 (-14.8%) | 36.224 → 38.979 (+7.6%) | — |
| Outside inference | 30.660 → 24.316 (-20.7%) | 41.777 → 40.416 (-3.3%) | -86.6% to +47.8% |
| Stop to visible text | 414.146 → 421.665 (+1.8%) | 622.316 → 673.697 (+8.3%) | -46.4% to +46.2% |
| External stop request to receipt | 415.243 → 422.850 (+1.8%) | 623.769 → 674.514 (+8.1%) | -46.4% to +46.2% |
| Start to initial panel visibility check | 4.358 → 6.226 (+42.8%) | 8.430 → 10.678 (+26.7%) | — |
| Reply to key post | 9.936 → 9.503 (-4.4%) | 15.713 → 14.784 (-5.9%) | — |
| Key post to display | 6.308 → 7.469 (+18.4%) | 8.806 → 14.019 (+59.2%) | — |
| Launch to ready | 229.740 → 193.898 (-15.6%) | 433.485 → 244.998 (-43.5%) | -66.9% to -8.8% |
| Launch through first delivery | 3825.887 → 3790.567 (-0.9%) | 4137.278 → 4093.339 (-1.1%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 290.794 → 309.251 (+6.3%) | 1030.954 → 1031.568 (+0.1%) | -15.2% to +30.1% |
| Other transcription service | 6.442 → 2.506 (-61.1%) | 13.281 → 7.429 (-44.1%) | — |
| Remaining app and observer | 21.391 → 15.335 (-28.3%) | 45.565 → 32.835 (-27.9%) | — |
| Outside inference | 27.809 → 17.997 (-35.3%) | 58.787 → 39.765 (-32.4%) | -45.2% to +19.5% |
| Stop to visible text | 315.707 → 328.043 (+3.9%) | 1074.773 → 1069.910 (-0.5%) | -15.6% to +28.6% |
| External stop request to receipt | 319.065 → 329.047 (+3.1%) | 1076.841 → 1071.084 (-0.5%) | -15.6% to +28.1% |
| Start to initial panel visibility check | 4.211 → 1.684 (-60.0%) | 7.807 → 3.633 (-53.5%) | — |
| Reply to key post | 4.623 → 4.123 (-10.8%) | 9.843 → 8.256 (-16.1%) | — |
| Key post to display | 3.994 → 5.229 (+30.9%) | 12.567 → 13.671 (+8.8%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 261.072 → 235.212 (-9.9%) | 724.344 → 626.197 (-13.5%) | 27.165 → 17.466 (-35.7%) | 43.301 → 23.408 (-45.9%) | 289.225 → 253.101 (-12.5%) | 767.645 → 644.234 (-16.1%) |
| 2.922 | 52 | 285.002 → 284.116 (-0.3%) | 984.229 → 965.356 (-1.9%) | 27.526 → 17.997 (-34.6%) | 58.787 → 39.765 (-32.4%) | 309.303 → 300.427 (-2.9%) | 1050.488 → 986.889 (-6.1%) |
| 6.544 | 14 | 362.225 → 376.380 (+3.9%) | 1030.954 → 1432.644 (+39.0%) | 27.660 → 19.050 (-31.1%) | 43.820 → 73.031 (+66.7%) | 388.933 → 393.534 (+1.2%) | 1074.773 → 1505.676 (+40.1%) |
| 18.927 | 8 | 811.606 → 658.962 (-18.8%) | 1356.504 → 1118.678 (-17.5%) | 40.551 → 21.968 (-45.8%) | 75.257 → 38.342 (-49.1%) | 848.786 → 681.784 (-19.7%) | 1429.268 → 1153.024 (-19.3%) |

## Measurement 1
Mini popup with confirmation.

main `6090f82c45e5` then candidate `c74c77011845`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 26.410 → 4.511 (-82.9%) | 2.64099 | 0.11854 | Missed |
| Active CPU ms/min | 9334.308 → 9298.070 (-0.4%) | 3111.43601 | 8399.60407 | Missed |
| Resident MiB | 1384.594 → 1375.422 (-0.7%) | 153.84375 | 1331.50000 | Missed |
| Physical footprint MiB | 48.178 → 26.771 (-44.4%) | 24.08890 | 15.17578 | Missed |
| Application footprint MiB | 13.424 → 11.595 (-13.6%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.393 → 11.549 (-13.8%) | 19.07349 | — | Met |
| Application RSS MiB | 53.266 → 43.922 (-17.5%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.234 → 43.875 (-17.6%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 399.760 → 414.890 (+3.8%) | 199.88000 | 389.19500 | Missed |
| Cold visible p95 ms | 550.928 → 583.194 (+5.9%) | 275.46400 | 562.28200 | Missed |
| Warm visible p50 ms | 356.984 → 368.851 (+3.3%) | 178.49200 | 350.83700 | Missed |
| Warm visible p95 ms | 1074.773 → 1153.024 (+7.3%) | 537.38650 | 1118.67800 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.001 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.708 / 10.458 µs over 16 samples. Median at 10 µs requested work 10.792 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 25.880 → 4.392 (-83.0%) | 0.53013 → 0.11854 (-77.6%) | 26.410 → 4.511 (-82.9%) |
| 600 s after visible delivery · Interrupt wakes | 28.000 → 6.000 (-78.6%) | 1.000 → 1.000 (+0.0%) | 29.000 → 7.000 (-75.9%) |
| 600 s after visible delivery · Package wakes | 13.00000 → 0.00000 (-100.0%) | 1.00000 → 0.00000 (-100.0%) | 14.00000 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.424 → 11.595 (-13.6%) | 34.754 → 15.176 (-56.3%) | 48.178 → 26.771 (-44.4%) |
| 600 s after visible delivery · RSS MiB | 53.266 → 43.922 (-17.5%) | 1331.328 → 1331.500 (+0.0%) | 1384.594 → 1375.422 (-0.7%) |
| 600 s after visible delivery · Disk read MiB | 0.03906 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.03906 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 14.33763 → 0.56608 (-96.1%) | 0.53013 → 0.00000 (-100.0%) | 14.86776 → 0.56608 (-96.2%) |
| 600 s shared idle · Interrupt wakes | 24.000 → 1.000 (-95.8%) | 1.00000 → 0.00000 (-100.0%) | 25.000 → 1.000 (-96.0%) |
| 600 s shared idle · Package wakes | 13.00000 → 0.00000 (-100.0%) | 1.00000 → 0.00000 (-100.0%) | 14.00000 → 0.00000 (-100.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.424 → 11.595 (-13.6%) | 34.754 → 15.176 (-56.3%) | 48.178 → 26.771 (-44.4%) |
| 600 s shared idle · RSS MiB | 53.266 → 43.922 (-17.5%) | 1331.328 → 1331.500 (+0.0%) | 1384.594 → 1375.422 (-0.7%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 1.07475 → 0.71192 (-33.8%) | Exited | 1.07475 → 0.71192 (-33.8%) |
| 60 s unloaded · Interrupt wakes | 4.000 → 3.000 (-25.0%) | Exited | 4.000 → 3.000 (-25.0%) |
| 60 s unloaded · Package wakes | 2.000 → 2.000 (+0.0%) | Exited | 2.000 → 2.000 (+0.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.393 → 11.549 (-13.8%) | Exited | 13.393 → 11.549 (-13.8%) |
| 60 s unloaded · RSS MiB | 53.234 → 43.875 (-17.6%) | Exited | 53.234 → 43.875 (-17.6%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1327.877 → 898.465 (-32.3%) | 8006.431 → 8399.604 (+4.9%) | 9334.308 → 9298.070 (-0.4%) |
| Per input minute · Interrupt wakes | 882.069 → 896.251 (+1.6%) | 13.904 → 13.626 (-2.0%) | 895.973 → 909.877 (+1.6%) |
| Per input minute · Package wakes | 417.120 → 377.632 (-9.5%) | 3.615 → 5.284 (+46.2%) | 420.735 → 382.916 (-9.0%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.518 → 11.736 (-13.2%) | 34.785 → 15.176 (-56.4%) | 48.303 → 26.912 (-44.3%) |
| Per input minute · RSS MiB | 53.406 → 44.047 (-17.5%) | 1331.375 → 1331.500 (+0.0%) | 1384.781 → 1375.547 (-0.7%) |
| Per input minute · Disk read MiB | 0.14882 → 0.28568 (+92.0%) | 0.11297 → 0.05323 (-52.9%) | 0.26179 → 0.33891 (+29.5%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.471 → 12.845 (-17.0%) | 141.598 → 123.019 (-13.1%) | 155.053 → 135.255 (-12.8%) |
| RSS | — | — | 1386.922 → 1378.766 (-0.6%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.142 → 2.189 (+2.2%) | 10.969 → 11.156 (+1.7%) |
| Model loaded | 33.392 → 11.220 (-66.4%) | 69.766 → 41.969 (-39.8%) |
| After all inputs | 51.910 → 18.473 (-64.4%) | 1360.594 → 1333.594 (-2.0%) |
| Model load increment | 31.250 → 9.032 (-71.1%) | 58.797 → 30.812 (-47.6%) |
| Model and inference increment | 49.769 → 16.284 (-67.3%) | 1349.625 → 1322.438 (-2.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 1402.865 → 1000.294 (-28.7%) | 77.439 → 32.080 (-58.6%) | 1480.303 → 1032.375 (-30.3%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2789.342 → 1662.728 (-40.4%) | 18107.036 → 16129.692 (-10.9%) | 20896.378 → 17792.420 (-14.9%) | 987.897 → 1017.436 (+3.0%) | 590.769 → 446.359 (-24.4%) |
| short | 1679.660 → 1101.896 (-34.4%) | 9141.946 → 9788.223 (+7.1%) | 10821.606 → 10890.118 (+0.6%) | 909.077 → 905.918 (-0.3%) | 418.602 → 418.602 (+0.0%) |
| medium | 933.127 → 769.949 (-17.5%) | 5303.323 → 7720.085 (+45.6%) | 6236.450 → 8490.034 (+36.1%) | 864.420 → 832.987 (-3.6%) | 344.458 → 290.759 (-15.6%) |
| long | 832.868 → 550.276 (-33.9%) | 6052.087 → 5540.637 (-8.5%) | 6884.955 → 6090.913 (-11.5%) | 811.561 → 794.917 (-2.1%) | 404.988 → 291.655 (-28.0%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.424 → 11.377 (-21.1%) | 33.449 → 15.308 (-54.2%) | 50.656 → 43.688 (-13.8%) | 1263.391 → 1262.906 (-0.0%) |
| 11–20 | 13.486 → 11.424 (-15.3%) | 33.254 → 16.668 (-49.9%) | 52.992 → 43.750 (-17.4%) | 1329.812 → 1330.039 (+0.0%) |
| 21–30 | 13.268 → 11.455 (-13.7%) | 33.598 → 14.957 (-55.5%) | 53.094 → 43.773 (-17.6%) | 1330.156 → 1331.062 (+0.1%) |
| 31–40 | 13.385 → 11.580 (-13.5%) | 34.332 → 14.785 (-56.9%) | 53.211 → 43.859 (-17.6%) | 1330.898 → 1331.078 (+0.0%) |
| 41–50 | 13.447 → 11.642 (-13.4%) | 34.543 → 14.996 (-56.6%) | 53.312 → 43.977 (-17.5%) | 1331.117 → 1331.281 (+0.0%) |

## Measurement 2
Mini popup with confirmation.

candidate `c74c77011845` then main `6090f82c45e5`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 31.234 → 8.295 (-73.4%) | 3.12336 | 0.24954 | Missed |
| Active CPU ms/min | 7886.860 → 7509.998 (-4.8%) | 2628.95340 | 6645.19319 | Missed |
| Resident MiB | 1384.641 → 1376.375 (-0.6%) | 153.84896 | 1332.39062 | Missed |
| Physical footprint MiB | 43.115 → 26.787 (-37.9%) | 21.55771 | 15.14453 | Missed |
| Application footprint MiB | 13.486 → 11.642 (-13.7%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.471 → 11.627 (-13.7%) | 19.07349 | — | Met |
| Application RSS MiB | 53.328 → 43.984 (-17.5%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.312 → 43.969 (-17.5%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 443.001 → 432.182 (-2.4%) | 221.50050 | 397.92800 | Missed |
| Cold visible p95 ms | 622.316 → 791.169 (+27.1%) | 311.15800 | 744.65200 | Missed |
| Warm visible p50 ms | 293.845 → 269.839 (-8.2%) | 146.92250 | 254.39600 | Missed |
| Warm visible p95 ms | 1111.972 → 1034.447 (-7.0%) | 555.98600 | 994.29900 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.005 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.792 / 3.021 / 18.292 µs over 16 samples. Median at 10 µs requested work 12.021 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 30.677 → 8.045 (-73.8%) | 0.55708 → 0.24954 (-55.2%) | 31.234 → 8.295 (-73.4%) |
| 600 s after visible delivery · Interrupt wakes | 29.000 → 7.000 (-75.9%) | 1.000 → 1.000 (+0.0%) | 30.000 → 8.000 (-73.3%) |
| 600 s after visible delivery · Package wakes | 11.000 → 2.000 (-81.8%) | 0.000 → 0.000 (—) | 11.000 → 2.000 (-81.8%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.486 → 11.642 (-13.7%) | 29.629 → 15.145 (-48.9%) | 43.115 → 26.787 (-37.9%) |
| 600 s after visible delivery · RSS MiB | 53.328 → 43.984 (-17.5%) | 1331.312 → 1332.391 (+0.1%) | 1384.641 → 1376.375 (-0.6%) |
| 600 s after visible delivery · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 15.182 → 1.374 (-90.9%) | 0.00000 → 0.24954 (—) | 15.182 → 1.624 (-89.3%) |
| 600 s shared idle · Interrupt wakes | 23.000 → 2.000 (-91.3%) | 0.00000 → 1.00000 (—) | 23.000 → 3.000 (-87.0%) |
| 600 s shared idle · Package wakes | 11.000 → 1.000 (-90.9%) | 0.000 → 0.000 (—) | 11.000 → 1.000 (-90.9%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.486 → 11.642 (-13.7%) | 29.629 → 15.145 (-48.9%) | 43.115 → 26.787 (-37.9%) |
| 600 s shared idle · RSS MiB | 53.328 → 43.984 (-17.5%) | 1331.312 → 1332.391 (+0.1%) | 1384.641 → 1376.375 (-0.6%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 1.248 → 1.366 (+9.5%) | Exited | 1.248 → 1.366 (+9.5%) |
| 60 s unloaded · Interrupt wakes | 5.000 → 1.000 (-80.0%) | Exited | 5.000 → 1.000 (-80.0%) |
| 60 s unloaded · Package wakes | 3.00000 → 0.00000 (-100.0%) | Exited | 3.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.471 → 11.627 (-13.7%) | Exited | 13.471 → 11.627 (-13.7%) |
| 60 s unloaded · RSS MiB | 53.312 → 43.969 (-17.5%) | Exited | 53.312 → 43.969 (-17.5%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1296.968 → 864.805 (-33.3%) | 6589.893 → 6645.193 (+0.8%) | 7886.860 → 7509.998 (-4.8%) |
| Per input minute · Interrupt wakes | 897.641 → 864.272 (-3.7%) | 13.348 → 14.738 (+10.4%) | 910.989 → 879.010 (-3.5%) |
| Per input minute · Package wakes | 455.217 → 399.044 (-12.3%) | 8.064 → 6.118 (-24.1%) | 463.281 → 405.162 (-12.5%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.502 → 11.814 (-12.5%) | 29.629 → 15.207 (-48.7%) | 43.131 → 27.021 (-37.4%) |
| Per input minute · RSS MiB | 53.359 → 44.109 (-17.3%) | 1331.312 → 1332.453 (+0.1%) | 1384.672 → 1376.562 (-0.6%) |
| Per input minute · Disk read MiB | 0.67456 → 0.59418 (-11.9%) | 0.89072 → 0.74408 (-16.5%) | 1.565 → 1.338 (-14.5%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 16.861 → 12.970 (-23.1%) | 152.004 → 123.410 (-18.8%) | 165.990 → 135.959 (-18.1%) |
| RSS | — | — | 1386.969 → 1379.797 (-0.5%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.173 → 2.189 (+0.7%) | 10.984 → 11.156 (+1.6%) |
| Model loaded | 28.345 → 11.220 (-60.4%) | 42.062 → 42.000 (-0.1%) |
| After all inputs | 46.520 → 18.316 (-60.6%) | 1332.578 → 1332.172 (-0.0%) |
| Model load increment | 26.172 → 9.031 (-65.5%) | 31.078 → 30.844 (-0.8%) |
| Model and inference increment | 44.347 → 16.128 (-63.6%) | 1321.594 → 1321.016 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 296.687 → 954.514 (+221.7%) | 30.921 → 44.539 (+44.0%) | 327.608 → 999.053 (+205.0%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2508.193 → 1605.613 (-36.0%) | 12567.410 → 12370.558 (-1.6%) | 15075.603 → 13976.171 (-7.3%) | 1033.846 → 997.744 (-3.5%) | 508.718 → 587.487 (+15.5%) |
| short | 1559.654 → 1051.494 (-32.6%) | 7557.870 → 8192.652 (+8.4%) | 9117.525 → 9244.145 (+1.4%) | 892.491 → 898.020 (+0.6%) | 419.392 → 409.124 (-2.4%) |
| medium | 1090.476 → 782.119 (-28.3%) | 4610.376 → 5126.503 (+11.2%) | 5700.852 → 5908.621 (+3.6%) | 843.464 → 848.703 (+0.6%) | 419.113 → 420.422 (+0.3%) |
| long | 831.247 → 533.863 (-35.8%) | 5364.657 → 4621.082 (-13.9%) | 6195.904 → 5154.945 (-16.8%) | 814.731 → 798.087 (-2.0%) | 434.312 → 325.734 (-25.0%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.127 → 11.439 (-19.0%) | 35.020 → 15.254 (-56.4%) | 50.688 → 43.672 (-13.8%) | 1263.391 → 1262.852 (-0.0%) |
| 11–20 | 13.283 → 11.548 (-13.1%) | 43.746 → 16.629 (-62.0%) | 53.023 → 43.820 (-17.4%) | 1329.781 → 1329.875 (+0.0%) |
| 21–30 | 13.408 → 11.564 (-13.8%) | 36.676 → 14.207 (-61.3%) | 53.188 → 43.852 (-17.6%) | 1330.906 → 1330.336 (-0.0%) |
| 31–40 | 13.510 → 11.666 (-13.7%) | 29.262 → 14.754 (-49.6%) | 53.297 → 43.945 (-17.5%) | 1330.914 → 1331.094 (+0.0%) |
| 41–50 | 13.518 → 11.783 (-12.8%) | 29.449 → 14.949 (-49.2%) | 53.359 → 44.070 (-17.4%) | 1331.102 → 1331.289 (+0.0%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 346.167 → 276.240 (-20.2%) | 625.551 → 667.261 (+6.7%) | 972.736 → 945.319 (-2.8%) |
| CPU ms | p95 | 394.622 → 313.943 (-20.4%) | 834.384 → 803.474 (-3.7%) | 1197.240 → 1081.657 (-9.7%) |
| Interrupt wakes | p50 | 418.500 → 436.500 (+4.3%) | 2.000 → 2.000 (+0.0%) | 420.500 → 438.500 (+4.3%) |
| Interrupt wakes | p95 | 479.000 → 540.000 (+12.7%) | 2.000 → 2.000 (+0.0%) | 481.000 → 542.000 (+12.7%) |
| Package wakes | p50 | 279.500 → 236.000 (-15.6%) | 2.000 → 1.500 (-25.0%) | 280.500 → 236.000 (-15.9%) |
| Package wakes | p95 | 302.000 → 299.000 (-1.0%) | 2.000 → 2.000 (+0.0%) | 304.000 → 301.000 (-1.0%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.588 → 11.447 (-15.8%) | 32.660 → 13.972 (-57.2%) | 46.248 → 25.404 (-45.1%) |
| Physical footprint MiB | p95 | 13.689 → 11.517 (-15.9%) | 32.707 → 14.019 (-57.1%) | 46.350 → 25.537 (-44.9%) |
| Lifetime peak MiB | p50 | 13.674 → 11.611 (-15.1%) | 85.645 → 67.293 (-21.4%) | 99.334 → 78.888 (-20.6%) |
| Lifetime peak MiB | p95 | 13.752 → 11.689 (-15.0%) | 85.691 → 67.316 (-21.4%) | 99.412 → 79.005 (-20.5%) |
| RSS MiB | p50 | 49.672 → 43.656 (-12.1%) | 1260.531 → 1260.141 (-0.0%) | 1310.211 → 1303.781 (-0.5%) |
| RSS MiB | p95 | 49.766 → 43.703 (-12.2%) | 1260.562 → 1260.172 (-0.0%) | 1310.297 → 1303.859 (-0.5%) |
| Disk read MiB | p50 | 0.00400 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00400 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.24600 → 0.23800 (-3.3%) | 0.53100 → 0.50000 (-5.8%) | 0.77700 → 0.74200 (-4.5%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 1.21958 → 0.56608 (-53.6%) | 0.53013 → 0.00000 (-100.0%) | 1.74971 → 0.56608 (-67.6%) |
| 30 s | 2.97854 → 0.56608 (-81.0%) | 0.53013 → 0.00000 (-100.0%) | 3.50867 → 0.56608 (-83.9%) |
| 60 s | 3.00037 → 0.56608 (-81.1%) | 0.53013 → 0.00000 (-100.0%) | 3.53050 → 0.56608 (-84.0%) |
| 120 s | 6.94025 → 0.56608 (-91.8%) | 0.53013 → 0.00000 (-100.0%) | 7.47038 → 0.56608 (-92.4%) |
| 300 s | 12.78775 → 0.56608 (-95.6%) | 0.53013 → 0.00000 (-100.0%) | 13.31788 → 0.56608 (-95.7%) |
| 600 s | 14.33763 → 0.56608 (-96.1%) | 0.53013 → 0.00000 (-100.0%) | 14.86776 → 0.56608 (-96.2%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4624.95321 | 4207 | 2383 | 20.23645 | 21.61145 | 91.54688 |

The individual post-delivery windows were 600.096 s and 600.019 s. Unloaded time was 60.053 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 331.961 → 271.852 (-18.1%) | 635.025 → 658.979 (+3.8%) | 972.206 → 934.451 (-3.9%) |
| CPU ms | p95 | 380.676 → 328.350 (-13.7%) | 854.627 → 1040.259 (+21.7%) | 1226.532 → 1375.756 (+12.2%) |
| Interrupt wakes | p50 | 438.000 → 438.500 (+0.1%) | 2.000 → 2.000 (+0.0%) | 440.000 → 440.500 (+0.1%) |
| Interrupt wakes | p95 | 532.000 → 530.000 (-0.4%) | 2.000 → 2.000 (+0.0%) | 534.000 → 532.000 (-0.4%) |
| Package wakes | p50 | 254.000 → 238.500 (-6.1%) | 2.000 → 2.000 (+0.0%) | 255.000 → 240.500 (-5.7%) |
| Package wakes | p95 | 295.000 → 304.000 (+3.1%) | 2.000 → 2.000 (+0.0%) | 297.000 → 306.000 (+3.0%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.611 → 11.424 (-16.1%) | 32.660 → 13.980 (-57.2%) | 46.279 → 25.412 (-45.1%) |
| Physical footprint MiB | p95 | 13.705 → 11.548 (-15.7%) | 32.691 → 14.035 (-57.1%) | 46.365 → 25.537 (-44.9%) |
| Lifetime peak MiB | p50 | 13.689 → 11.595 (-15.3%) | 85.645 → 67.301 (-21.4%) | 99.334 → 78.904 (-20.6%) |
| Lifetime peak MiB | p95 | 13.783 → 11.720 (-15.0%) | 85.691 → 67.332 (-21.4%) | 99.443 → 79.021 (-20.5%) |
| RSS MiB | p50 | 49.703 → 43.617 (-12.2%) | 1260.531 → 1260.141 (-0.0%) | 1310.234 → 1303.766 (-0.5%) |
| RSS MiB | p95 | 49.797 → 43.719 (-12.2%) | 1260.562 → 1260.156 (-0.0%) | 1310.359 → 1303.859 (-0.5%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.01600 → 0.01200 (-25.0%) | 0.000 → 0.000 (—) | 0.01600 → 0.01200 (-25.0%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 2.851 → 1.374 (-51.8%) | 0.00000 → 0.24954 (—) | 2.851 → 1.624 (-43.0%) |
| 30 s | 3.773 → 1.374 (-63.6%) | 0.00000 → 0.24954 (—) | 3.773 → 1.624 (-57.0%) |
| 60 s | 5.177 → 1.374 (-73.5%) | 0.00000 → 0.24954 (—) | 5.177 → 1.624 (-68.6%) |
| 120 s | 7.087 → 1.374 (-80.6%) | 0.00000 → 0.24954 (—) | 7.087 → 1.624 (-77.1%) |
| 300 s | 13.457 → 1.374 (-89.8%) | 0.00000 → 0.24954 (—) | 13.457 → 1.624 (-87.9%) |
| 600 s | 15.182 → 1.374 (-90.9%) | 0.00000 → 0.24954 (—) | 15.182 → 1.624 (-89.3%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4097.17512 | 4341 | 2653 | 20.36151 | 22.18964 | 91.10938 |

The individual post-delivery windows were 600.085 s and 600.058 s. Unloaded time was 60.077 s. The unloaded sleeping process used 0.00000 ms CPU.
