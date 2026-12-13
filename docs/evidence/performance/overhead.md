# twin Standard → candidate Diagnostics

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150986049964](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049964) · **success** · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Measurement validation passed. Use `--rows 150986049964` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 533.783 → 717.567 (+34.4%) | 1175.224 → 1186.559 (+1.0%) | -10.8% to +11.7% |
| Other transcription service | 1.837 → 1.526 (-17.0%) | 4.987 → 4.643 (-6.9%) | — |
| Remaining app and observer | 27.093 → 30.145 (+11.3%) | 57.889 → 59.080 (+2.1%) | — |
| Outside inference | 28.891 → 33.007 (+14.2%) | 61.677 → 61.195 (-0.8%) | -84.7% to +45.8% |
| Stop to visible text | 562.674 → 768.338 (+36.6%) | 1275.107 → 1235.414 (-3.1%) | -21.1% to +10.7% |
| External stop request to receipt | 563.495 → 769.563 (+36.6%) | 1276.452 → 1237.142 (-3.1%) | -21.1% to +10.7% |
| Start to initial panel visibility check | 5.685 → 6.978 (+22.8%) | 14.332 → 12.895 (-10.0%) | — |
| Reply to key post | 9.796 → 9.039 (-7.7%) | 25.139 → 22.427 (-10.8%) | — |
| Key post to display | 8.151 → 10.546 (+29.4%) | 19.650 → 26.507 (+34.9%) | — |
| Launch to ready | 214.624 → 233.706 (+8.9%) | 460.321 → 366.716 (-20.3%) | -65.3% to +62.4% |
| Launch through first delivery | 3964.951 → 4239.970 (+6.9%) | 4833.791 → 4815.557 (-0.4%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 464.088 → 477.262 (+2.8%) | 1194.203 → 1212.763 (+1.6%) | -7.9% to +15.5% |
| Other transcription service | 3.295 → 3.389 (+2.8%) | 9.883 → 10.307 (+4.3%) | — |
| Remaining app and observer | 18.380 → 20.253 (+10.2%) | 47.457 → 49.921 (+5.2%) | — |
| Outside inference | 22.070 → 24.027 (+8.9%) | 56.604 → 57.404 (+1.4%) | -10.4% to +34.1% |
| Stop to visible text | 486.504 → 500.725 (+2.9%) | 1234.052 → 1260.482 (+2.1%) | -8.8% to +18.5% |
| External stop request to receipt | 487.371 → 502.378 (+3.1%) | 1235.759 → 1261.654 (+2.1%) | -8.8% to +18.4% |
| Start to initial panel visibility check | 1.994 → 1.768 (-11.3%) | 5.675 → 4.665 (-17.8%) | — |
| Reply to key post | 5.974 → 5.771 (-3.4%) | 13.060 → 11.497 (-12.0%) | — |
| Key post to display | 7.310 → 7.797 (+6.7%) | 21.863 → 23.425 (+7.1%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 334.792 → 378.958 (+13.2%) | 517.536 → 816.437 (+57.8%) | 19.373 → 19.696 (+1.7%) | 30.974 → 35.797 (+15.6%) | 353.489 → 401.115 (+13.5%) | 537.641 → 842.748 (+56.7%) |
| 2.922 | 52 | 471.571 → 428.103 (-9.2%) | 1109.470 → 1110.054 (+0.1%) | 21.955 → 22.689 (+3.3%) | 46.016 → 49.619 (+7.8%) | 487.866 → 453.498 (-7.0%) | 1154.597 → 1151.138 (-0.3%) |
| 6.544 | 14 | 925.258 → 942.694 (+1.9%) | 1277.831 → 1235.637 (-3.3%) | 37.454 → 37.434 (-0.1%) | 58.100 → 74.589 (+28.4%) | 963.858 → 981.680 (+1.8%) | 1308.949 → 1295.389 (-1.0%) |
| 18.927 | 8 | 1164.207 → 1220.482 (+4.8%) | 1317.187 → 2233.456 (+69.6%) | 45.051 → 46.832 (+4.0%) | 66.779 → 88.887 (+33.1%) | 1208.399 → 1267.314 (+4.9%) | 1354.757 → 2322.343 (+71.4%) |

## Measurement 1
Mini popup with confirmation.

twin `db44d0ec6a4c` then candidate `db44d0ec6a4c`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.038 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.854 / 10.250 µs over 16 samples. Median at 10 µs requested work 10.479 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 15.044 → 23.946 (+59.2%) | 0.51604 → 0.55538 (+7.6%) | 15.560 → 24.501 (+57.5%) |
| 600 s after visible delivery · Interrupt wakes | 7.000 → 11.000 (+57.1%) | 1.000 → 1.000 (+0.0%) | 8.000 → 12.000 (+50.0%) |
| 600 s after visible delivery · Package wakes | 6.000 → 7.000 (+16.7%) | 1.00000 → 0.00000 (-100.0%) | 7.000 → 7.000 (+0.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 11.611 → 11.486 (-1.1%) | 15.019 → 15.379 (+2.4%) | 26.630 → 26.865 (+0.9%) |
| 600 s after visible delivery · RSS MiB | 43.906 → 43.938 (+0.1%) | 1332.203 → 1333.172 (+0.1%) | 1376.109 → 1377.109 (+0.1%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 4.024 → 3.738 (-7.1%) | 0.51604 → 0.00000 (-100.0%) | 4.540 → 3.738 (-17.7%) |
| 600 s shared idle · Interrupt wakes | 3.000 → 6.000 (+100.0%) | 1.00000 → 0.00000 (-100.0%) | 4.000 → 6.000 (+50.0%) |
| 600 s shared idle · Package wakes | 2.000 → 3.000 (+50.0%) | 1.00000 → 0.00000 (-100.0%) | 3.000 → 3.000 (+0.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 11.611 → 11.486 (-1.1%) | 15.019 → 15.379 (+2.4%) | 26.630 → 26.865 (+0.9%) |
| 600 s shared idle · RSS MiB | 43.906 → 43.938 (+0.1%) | 1332.203 → 1333.172 (+0.1%) | 1376.109 → 1377.109 (+0.1%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.52088 → 0.56437 (+8.3%) | Exited | 0.52088 → 0.56437 (+8.3%) |
| 60 s unloaded · Interrupt wakes | 2.000 → 3.000 (+50.0%) | Exited | 2.000 → 3.000 (+50.0%) |
| 60 s unloaded · Package wakes | 1.000 → 3.000 (+200.0%) | Exited | 1.000 → 3.000 (+200.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.627 → 11.470 (-1.3%) | Exited | 11.627 → 11.470 (-1.3%) |
| 60 s unloaded · RSS MiB | 43.953 → 43.953 (+0.0%) | Exited | 43.953 → 43.953 (+0.0%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1051.123 → 1151.567 (+9.6%) | 10861.098 → 11615.852 (+6.9%) | 11912.221 → 12767.419 (+7.2%) |
| Per input minute · Interrupt wakes | 865.384 → 885.406 (+2.3%) | 13.070 → 13.904 (+6.4%) | 878.454 → 899.310 (+2.4%) |
| Per input minute · Package wakes | 404.328 → 407.665 (+0.8%) | 5.284 → 4.449 (-15.8%) | 409.611 → 412.114 (+0.6%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.799 → 11.658 (-1.2%) | 15.066 → 15.379 (+2.1%) | 26.865 → 27.037 (+0.6%) |
| Per input minute · RSS MiB | 44.078 → 44.062 (-0.0%) | 1332.250 → 1333.172 (+0.1%) | 1376.328 → 1377.234 (+0.1%) |
| Per input minute · Disk read MiB | 0.59635 → 0.85053 (+42.6%) | 0.80817 → 1.01673 (+25.8%) | 1.405 → 1.867 (+32.9%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 12.861 → 12.814 (-0.4%) | 124.238 → 124.082 (-0.1%) | 136.255 → 136.755 (+0.4%) |
| RSS | — | — | 1379.375 → 1380.406 (+0.1%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.189 → 2.189 (-0.0%) | 11.141 → 11.156 (+0.1%) |
| Model loaded | 14.408 → 11.439 (-20.6%) | 61.688 → 41.969 (-32.0%) |
| After all inputs | 22.035 → 19.394 (-12.0%) | 1352.578 → 1333.344 (-1.4%) |
| Model load increment | 12.219 → 9.250 (-24.3%) | 50.547 → 30.812 (-39.0%) |
| Model and inference increment | 19.846 → 17.206 (-13.3%) | 1341.438 → 1322.188 (-1.4%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 762.742 → 239.816 (-68.6%) | 28.775 → 16.829 (-41.5%) | 791.517 → 256.645 (-67.6%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1672.464 → 1999.272 (+19.5%) | 16783.197 → 21360.771 (+27.3%) | 18455.661 → 23360.043 (+26.6%) | 1043.692 → 1024.000 (-1.9%) | 344.615 → 423.385 (+22.9%) |
| short | 1285.593 → 1423.191 (+10.7%) | 13198.392 → 13552.493 (+2.7%) | 14483.985 → 14975.684 (+3.4%) | 898.020 → 903.549 (+0.6%) | 387.010 → 452.564 (+16.9%) |
| medium | 933.709 → 1045.204 (+11.9%) | 9545.712 → 10217.540 (+7.0%) | 10479.420 → 11262.744 (+7.5%) | 819.889 → 846.084 (+3.2%) | 411.254 → 392.918 (-4.5%) |
| long | 705.629 → 695.170 (-1.5%) | 7870.116 → 8151.848 (+3.6%) | 8575.745 → 8847.018 (+3.2%) | 803.635 → 806.013 (+0.3%) | 424.009 → 338.414 (-20.2%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 11.470 → 11.392 (-0.7%) | 15.285 → 15.449 (+1.1%) | 43.641 → 43.766 (+0.3%) | 1262.859 → 1262.898 (+0.0%) |
| 11–20 | 11.439 → 11.408 (-0.3%) | 15.699 → 15.965 (+1.7%) | 43.758 → 43.828 (+0.2%) | 1330.680 → 1329.875 (-0.1%) |
| 21–30 | 11.486 → 11.439 (-0.4%) | 14.824 → 14.363 (-3.1%) | 43.797 → 43.844 (+0.1%) | 1331.797 → 1330.109 (-0.1%) |
| 31–40 | 11.611 → 11.548 (-0.5%) | 14.644 → 14.988 (+2.3%) | 43.938 → 43.969 (+0.1%) | 1331.812 → 1332.758 (+0.1%) |
| 41–50 | 11.705 → 11.634 (-0.6%) | 14.848 → 15.191 (+2.3%) | 44.039 → 44.055 (+0.0%) | 1332.023 → 1332.969 (+0.1%) |

## Measurement 2
Mini popup with confirmation.

candidate `db44d0ec6a4c` then twin `db44d0ec6a4c`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.118 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.896 / 7.417 µs over 16 samples. Median at 10 µs requested work 10.396 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 12.700 → 28.254 (+122.5%) | 0.67092 → 1.81250 (+170.2%) | 13.371 → 30.067 (+124.9%) |
| 600 s after visible delivery · Interrupt wakes | 6.000 → 8.000 (+33.3%) | 1.000 → 1.000 (+0.0%) | 7.000 → 9.000 (+28.6%) |
| 600 s after visible delivery · Package wakes | 1.000 → 3.000 (+200.0%) | 0.000 → 0.000 (—) | 1.000 → 3.000 (+200.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 11.595 → 11.502 (-0.8%) | 15.160 → 15.269 (+0.7%) | 26.756 → 26.771 (+0.1%) |
| 600 s after visible delivery · RSS MiB | 43.938 → 43.953 (+0.0%) | 1332.219 → 1333.234 (+0.1%) | 1376.156 → 1377.188 (+0.1%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 1.692 → 10.574 (+525.0%) | 0.00000 → 1.81250 (—) | 1.692 → 12.386 (+632.1%) |
| 600 s shared idle · Interrupt wakes | 1.000 → 4.000 (+300.0%) | 0.00000 → 1.00000 (—) | 1.000 → 5.000 (+400.0%) |
| 600 s shared idle · Package wakes | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 11.595 → 11.502 (-0.8%) | 15.160 → 15.269 (+0.7%) | 26.756 → 26.771 (+0.1%) |
| 600 s shared idle · RSS MiB | 43.938 → 43.953 (+0.0%) | 1332.219 → 1333.234 (+0.1%) | 1376.156 → 1377.188 (+0.1%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.73825 → 0.52633 (-28.7%) | Exited | 0.73825 → 0.52633 (-28.7%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 1.000 (-66.7%) | Exited | 3.000 → 1.000 (-66.7%) |
| 60 s unloaded · Package wakes | 2.000 → 1.000 (-50.0%) | Exited | 2.000 → 1.000 (-50.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.611 → 11.486 (-1.1%) | Exited | 11.611 → 11.486 (-1.1%) |
| 60 s unloaded · RSS MiB | 43.922 → 43.969 (+0.1%) | Exited | 43.922 → 43.969 (+0.1%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 964.878 → 1017.836 (+5.5%) | 9812.341 → 10249.012 (+4.5%) | 10777.220 → 11266.848 (+4.5%) |
| Per input minute · Interrupt wakes | 902.369 → 868.999 (-3.7%) | 13.626 → 13.626 (+0.0%) | 915.995 → 882.625 (-3.6%) |
| Per input minute · Package wakes | 460.500 → 402.938 (-12.5%) | 6.674 → 7.508 (+12.5%) | 467.174 → 410.446 (-12.1%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.799 → 11.689 (-0.9%) | 15.160 → 15.301 (+0.9%) | 26.959 → 26.990 (+0.1%) |
| Per input minute · RSS MiB | 44.062 → 44.109 (+0.1%) | 1332.219 → 1333.266 (+0.1%) | 1376.281 → 1377.375 (+0.1%) |
| Per input minute · Disk read MiB | 0.55942 → 0.58657 (+4.9%) | 0.59635 → 0.79188 (+32.8%) | 1.156 → 1.378 (+19.3%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 12.939 → 12.814 (-1.0%) | 123.457 → 124.004 (+0.4%) | 135.849 → 136.677 (+0.6%) |
| RSS | — | — | 1379.234 → 1380.656 (+0.1%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.204 → 2.189 (-0.7%) | 11.172 → 11.141 (-0.3%) |
| Model loaded | 11.392 → 11.361 (-0.3%) | 41.969 → 41.953 (-0.0%) |
| After all inputs | 19.441 → 18.582 (-4.4%) | 1332.297 → 1332.203 (-0.0%) |
| Model load increment | 9.188 → 9.172 (-0.2%) | 30.797 → 30.812 (+0.1%) |
| Model and inference increment | 17.237 → 16.393 (-4.9%) | 1321.125 → 1321.062 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 322.821 → 845.701 (+162.0%) | 19.174 → 43.640 (+127.6%) | 341.996 → 889.341 (+160.0%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1648.093 → 1780.321 (+8.0%) | 17065.796 → 19398.854 (+13.7%) | 18713.889 → 21179.175 (+13.2%) | 981.333 → 1040.410 (+6.0%) | 557.949 → 456.205 (-18.2%) |
| short | 1157.330 → 1248.579 (+7.9%) | 11874.504 → 11738.573 (-1.1%) | 13031.833 → 12987.152 (-0.3%) | 890.122 → 896.440 (+0.7%) | 417.022 → 405.175 (-2.8%) |
| medium | 833.869 → 873.175 (+4.7%) | 8155.253 → 7379.974 (-9.5%) | 8989.122 → 8253.150 (-8.2%) | 825.128 → 844.774 (+2.4%) | 417.803 → 430.900 (+3.1%) |
| long | 644.698 → 658.697 (+2.2%) | 6982.542 → 8269.412 (+18.4%) | 7627.240 → 8928.108 (+17.1%) | 821.071 → 802.843 (-2.2%) | 407.365 → 368.531 (-9.5%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 11.369 → 11.338 (-0.3%) | 15.293 → 15.277 (-0.1%) | 43.633 → 43.711 (+0.2%) | 1262.906 → 1262.898 (-0.0%) |
| 11–20 | 11.463 → 11.423 (-0.3%) | 16.691 → 15.918 (-4.6%) | 43.734 → 43.852 (+0.3%) | 1329.852 → 1329.969 (+0.0%) |
| 21–30 | 11.533 → 11.502 (-0.3%) | 14.902 → 15.051 (+1.0%) | 43.805 → 43.922 (+0.3%) | 1330.820 → 1330.953 (+0.0%) |
| 31–40 | 11.681 → 11.580 (-0.9%) | 14.769 → 14.902 (+0.9%) | 43.953 → 44.000 (+0.1%) | 1330.875 → 1332.852 (+0.1%) |
| 41–50 | 11.736 → 11.650 (-0.7%) | 14.957 → 15.098 (+0.9%) | 43.992 → 44.062 (+0.2%) | 1331.078 → 1333.062 (+0.1%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 392.176 → 429.671 (+9.6%) | 1248.263 → 1363.107 (+9.2%) | 1683.614 → 1786.610 (+6.1%) |
| CPU ms | p95 | 477.035 → 467.591 (-2.0%) | 1574.717 → 1522.179 (-3.3%) | 2001.009 → 1944.796 (-2.8%) |
| Interrupt wakes | p50 | 492.500 → 507.000 (+2.9%) | 2.000 → 2.000 (+0.0%) | 494.000 → 509.000 (+3.0%) |
| Interrupt wakes | p95 | 535.000 → 534.000 (-0.2%) | 2.000 → 3.000 (+50.0%) | 537.000 → 536.000 (-0.2%) |
| Package wakes | p50 | 237.500 → 237.000 (-0.2%) | 1.000 → 1.000 (+0.0%) | 239.000 → 239.000 (+0.0%) |
| Package wakes | p95 | 301.000 → 298.000 (-1.0%) | 2.000 → 2.000 (+0.0%) | 303.000 → 299.000 (-1.3%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 11.392 → 11.345 (-0.4%) | 14.090 → 14.090 (+0.0%) | 25.482 → 25.451 (-0.1%) |
| Physical footprint MiB | p95 | 11.502 → 11.439 (-0.5%) | 14.254 → 14.254 (+0.0%) | 25.693 → 25.630 (-0.2%) |
| Lifetime peak MiB | p50 | 11.556 → 11.525 (-0.3%) | 67.387 → 67.394 (+0.0%) | 78.958 → 78.943 (-0.0%) |
| Lifetime peak MiB | p95 | 11.658 → 11.627 (-0.3%) | 67.551 → 67.566 (+0.0%) | 79.162 → 79.052 (-0.1%) |
| RSS MiB | p50 | 43.609 → 43.688 (+0.2%) | 1260.172 → 1260.203 (+0.0%) | 1303.789 → 1303.906 (+0.0%) |
| RSS MiB | p95 | 43.688 → 43.766 (+0.2%) | 1260.188 → 1260.234 (+0.0%) | 1303.875 → 1303.984 (+0.0%) |
| Disk read MiB | p50 | 0.00600 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00600 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.32000 → 0.31600 (-1.2%) | 0.50800 → 0.50800 (+0.0%) | 0.82800 → 0.82400 (-0.5%) |
| Disk written MiB | p50 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |
| Disk written MiB | p95 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 2.975 → 1.698 (-42.9%) | 0.51604 → 0.00000 (-100.0%) | 3.491 → 1.698 (-51.4%) |
| 30 s | 4.024 → 1.698 (-57.8%) | 0.51604 → 0.00000 (-100.0%) | 4.540 → 1.698 (-62.6%) |
| 60 s | 4.024 → 1.698 (-57.8%) | 0.51604 → 0.00000 (-100.0%) | 4.540 → 1.698 (-62.6%) |
| 120 s | 4.024 → 1.698 (-57.8%) | 0.51604 → 0.00000 (-100.0%) | 4.540 → 1.698 (-62.6%) |
| 300 s | 4.024 → 3.646 (-9.4%) | 0.51604 → 0.00000 (-100.0%) | 4.540 → 3.646 (-19.7%) |
| 600 s | 4.024 → 3.738 (-7.1%) | 0.51604 → 0.00000 (-100.0%) | 4.540 → 3.738 (-17.7%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 6163.82125 | 4156 | 2333 | 20.22083 | 21.59583 | 92.60938 |

The individual post-delivery windows were 600.018 s and 600.015 s. Unloaded time was 60.070 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 217.584 → 224.916 (+3.4%) | 502.500 → 521.431 (+3.8%) | 717.607 → 750.604 (+4.6%) |
| CPU ms | p95 | 303.428 → 293.201 (-3.4%) | 776.778 → 672.084 (-13.5%) | 1024.881 → 937.810 (-8.5%) |
| Interrupt wakes | p50 | 410.500 → 425.000 (+3.5%) | 2.000 → 2.000 (+0.0%) | 412.500 → 427.000 (+3.5%) |
| Interrupt wakes | p95 | 464.000 → 511.000 (+10.1%) | 2.000 → 2.000 (+0.0%) | 466.000 → 512.000 (+9.9%) |
| Package wakes | p50 | 291.500 → 279.500 (-4.1%) | 2.000 → 2.000 (+0.0%) | 293.500 → 281.000 (-4.3%) |
| Package wakes | p95 | 316.000 → 313.000 (-0.9%) | 2.000 → 2.000 (+0.0%) | 318.000 → 315.000 (-0.9%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 11.377 → 11.361 (-0.1%) | 14.082 → 14.097 (+0.1%) | 25.482 → 25.490 (+0.0%) |
| Physical footprint MiB | p95 | 11.470 → 11.423 (-0.4%) | 14.238 → 14.269 (+0.2%) | 25.724 → 25.662 (-0.2%) |
| Lifetime peak MiB | p50 | 11.533 → 11.533 (+0.0%) | 67.394 → 67.402 (+0.0%) | 78.935 → 78.974 (+0.0%) |
| Lifetime peak MiB | p95 | 11.627 → 11.580 (-0.4%) | 67.535 → 67.582 (+0.1%) | 79.162 → 79.146 (-0.0%) |
| RSS MiB | p50 | 43.578 → 43.711 (+0.3%) | 1260.180 → 1260.203 (+0.0%) | 1303.766 → 1303.922 (+0.0%) |
| RSS MiB | p95 | 43.641 → 43.781 (+0.3%) | 1260.203 → 1260.234 (+0.0%) | 1303.828 → 1304.000 (+0.0%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.01200 → 0.01200 (+0.0%) | 0.000 → 0.000 (—) | 0.01200 → 0.01200 (+0.0%) |
| Disk written MiB | p50 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |
| Disk written MiB | p95 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 1.692 → 1.894 (+11.9%) | 0.00000 → 1.81250 (—) | 1.692 → 3.706 (+119.1%) |
| 30 s | 1.692 → 1.894 (+11.9%) | 0.00000 → 1.81250 (—) | 1.692 → 3.706 (+119.1%) |
| 60 s | 1.692 → 1.894 (+11.9%) | 0.00000 → 1.81250 (—) | 1.692 → 3.706 (+119.1%) |
| 120 s | 1.692 → 1.894 (+11.9%) | 0.00000 → 1.81250 (—) | 1.692 → 3.706 (+119.1%) |
| 300 s | 1.692 → 3.128 (+84.9%) | 0.00000 → 1.81250 (—) | 1.692 → 4.941 (+192.0%) |
| 600 s | 1.692 → 10.574 (+525.0%) | 0.00000 → 1.81250 (—) | 1.692 → 12.386 (+632.1%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4488.15479 | 4319 | 2591 | 20.18958 | 21.90833 | 91.8125 |

The individual post-delivery windows were 600.151 s and 600.090 s. Unloaded time was 60.065 s. The unloaded sleeping process used 0.00000 ms CPU.
