# previous Standard → candidate Standard

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150907699719](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699719) · **success** · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Measurement validation passed. Use `--rows 150907699719` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../control-checks.md) for any failure outside measurement validation.

One paired run with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 433.954 → 506.268 (+16.7%) | 1169.655 → 1074.069 (-8.2%) | -16.6% to +10.7% |
| Other transcription service | 2.675 → 1.456 (-45.6%) | 9.119 → 2.742 (-69.9%) | — |
| Remaining app and observer | 25.775 → 24.398 (-5.3%) | 53.236 → 56.024 (+5.2%) | — |
| Outside inference | 29.028 → 25.741 (-11.3%) | 84.827 → 57.633 (-32.1%) | -84.2% to +671.5% |
| Stop to visible text | 461.731 → 542.822 (+17.6%) | 1254.481 → 1130.256 (-9.9%) | -16.4% to +31.4% |
| External stop request to receipt | 462.449 → 543.957 (+17.6%) | 1255.741 → 1131.552 (-9.9%) | -16.4% to +31.3% |
| Start to initial panel visibility check | 11.023 → 6.369 (-42.2%) | 25.584 → 13.239 (-48.3%) | — |
| Reply to key post | 8.926 → 9.733 (+9.0%) | 17.172 → 23.240 (+35.3%) | — |
| Key post to display | 6.734 → 8.746 (+29.9%) | 19.443 → 25.907 (+33.2%) | — |
| Launch to ready | 277.995 → 191.445 (-31.1%) | 566.527 → 298.668 (-47.3%) | -47.6% to +12.1% |
| Launch through first delivery | 3903.014 → 3934.109 (+0.8%) | 5049.265 → 4623.917 (-8.4%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 340.241 → 376.430 (+10.6%) | 1165.753 → 980.114 (-15.9%) | -47.3% to +41.0% |
| Other transcription service | 4.755 → 3.191 (-32.9%) | 10.537 → 7.648 (-27.4%) | — |
| Remaining app and observer | 15.570 → 16.801 (+7.9%) | 47.359 → 46.457 (-1.9%) | — |
| Outside inference | 20.340 → 20.080 (-1.3%) | 57.896 → 51.921 (-10.3%) | -38.4% to +72.1% |
| Stop to visible text | 362.892 → 396.350 (+9.2%) | 1196.250 → 1032.035 (-13.7%) | -46.7% to +39.5% |
| External stop request to receipt | 363.971 → 397.355 (+9.2%) | 1197.695 → 1033.982 (-13.7%) | -46.7% to +39.5% |
| Start to initial panel visibility check | 1.773 → 1.974 (+11.3%) | 4.774 → 5.134 (+7.5%) | — |
| Reply to key post | 4.010 → 5.392 (+34.5%) | 7.824 → 10.200 (+30.4%) | — |
| Key post to display | 5.130 → 6.230 (+21.4%) | 17.603 → 14.650 (-16.8%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 13 | 278.490 → 281.804 (+1.2%) | 381.849 → 456.478 (+19.5%) | 18.483 → 17.702 (-4.2%) | 29.625 → 31.383 (+5.9%) | 298.482 → 303.182 (+1.6%) | 406.397 → 487.861 (+20.0%) |
| 2.922 | 26 | 336.494 → 387.474 (+15.2%) | 500.962 → 619.133 (+23.6%) | 20.192 → 18.337 (-9.2%) | 26.079 → 39.346 (+50.9%) | 359.679 → 414.087 (+15.1%) | 525.205 → 655.126 (+24.7%) |
| 6.544 | 7 | 569.466 → 499.056 (-12.4%) | 1188.318 → 980.114 (-17.5%) | 25.679 → 31.012 (+20.8%) | 71.390 → 51.921 (-27.3%) | 599.384 → 519.233 (-13.4%) | 1253.227 → 1032.035 (-17.6%) |
| 18.927 | 4 | 1111.194 → 993.049 (-10.6%) | 1663.159 → 1460.783 (-12.2%) | 44.440 → 36.140 (-18.7%) | 57.896 → 60.513 (+4.5%) | 1148.686 → 1028.892 (-10.4%) | 1721.056 → 1521.296 (-11.6%) |

## Measurement 1
Mini popup set to close immediately.

candidate `c74c77011845` then previous `b2012aa8b7b4`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.041 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.854 / 9.583 µs over 16 samples. Median at 10 µs requested work 10.583 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 13.153 → 9.906 (-24.7%) | 1.04079 → 0.27871 (-73.2%) | 14.194 → 10.184 (-28.2%) |
| 600 s after visible delivery · Interrupt wakes | 25.000 → 5.000 (-80.0%) | 1.000 → 1.000 (+0.0%) | 26.000 → 6.000 (-76.9%) |
| 600 s after visible delivery · Package wakes | 11.000 → 4.000 (-63.6%) | 1.000 → 1.000 (+0.0%) | 12.000 → 5.000 (-58.3%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 12.783 → 11.423 (-10.6%) | 34.098 → 15.082 (-55.8%) | 46.881 → 26.505 (-43.5%) |
| 600 s after visible delivery · RSS MiB | 52.078 → 43.812 (-15.9%) | 1335.109 → 1332.766 (-0.2%) | 1387.188 → 1376.578 (-0.8%) |
| 600 s after visible delivery · Disk read MiB | 0.00391 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00391 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Disk written MiB | 0.03906 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.03906 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 7.738 → 1.089 (-85.9%) | 0.00000 → 0.27871 (—) | 7.738 → 1.367 (-82.3%) |
| 600 s shared idle · Interrupt wakes | 22.000 → 2.000 (-90.9%) | 0.00000 → 1.00000 (—) | 22.000 → 3.000 (-86.4%) |
| 600 s shared idle · Package wakes | 9.000 → 1.000 (-88.9%) | 0.00000 → 1.00000 (—) | 9.000 → 2.000 (-77.8%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 12.783 → 11.423 (-10.6%) | 34.098 → 15.082 (-55.8%) | 46.881 → 26.505 (-43.5%) |
| 600 s shared idle · RSS MiB | 52.078 → 43.812 (-15.9%) | 1335.109 → 1332.766 (-0.2%) | 1387.188 → 1376.578 (-0.8%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 1.49979 → 0.35071 (-76.6%) | Exited | 1.49979 → 0.35071 (-76.6%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 1.000 (-66.7%) | Exited | 3.000 → 1.000 (-66.7%) |
| 60 s unloaded · Package wakes | 1.00000 → 0.00000 (-100.0%) | Exited | 1.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 12.830 → 11.455 (-10.7%) | Exited | 12.830 → 11.455 (-10.7%) |
| 60 s unloaded · RSS MiB | 52.156 → 43.844 (-15.9%) | Exited | 52.156 → 43.844 (-15.9%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1023.205 → 901.536 (-11.9%) | 8139.322 → 8099.352 (-0.5%) | 9162.527 → 9000.888 (-1.8%) |
| Per input minute · Interrupt wakes | 870.668 → 852.871 (-2.0%) | 14.738 → 13.626 (-7.5%) | 885.406 → 866.497 (-2.1%) |
| Per input minute · Package wakes | 419.344 → 390.980 (-6.8%) | 7.508 → 5.840 (-22.2%) | 426.852 → 396.820 (-7.0%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 12.861 → 11.611 (-9.7%) | 34.098 → 15.113 (-55.7%) | 46.959 → 26.724 (-43.1%) |
| Per input minute · RSS MiB | 52.188 → 43.984 (-15.7%) | 1335.109 → 1332.797 (-0.2%) | 1387.297 → 1376.781 (-0.8%) |
| Per input minute · Disk read MiB | 0.77667 → 0.60939 (-21.5%) | 1.546 → 1.517 (-1.8%) | 2.322 → 2.127 (-8.4%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.252 → 12.799 (-16.1%) | 141.004 → 123.832 (-12.2%) | 153.818 → 136.443 (-11.3%) |
| RSS | — | — | 1390.438 → 1379.781 (-0.8%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.173 → 2.157 (-0.7%) | 10.953 → 11.062 (+1.0%) |
| Model loaded | 28.548 → 14.064 (-50.7%) | 42.266 → 63.234 (+49.6%) |
| After all inputs | 44.926 → 21.863 (-51.3%) | 1330.984 → 1353.156 (+1.7%) |
| Model load increment | 26.375 → 11.907 (-54.9%) | 31.312 → 52.172 (+66.6%) |
| Model and inference increment | 42.753 → 19.706 (-53.9%) | 1320.031 → 1342.094 (+1.7%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 283.737 → 817.600 (+188.2%) | 21.224 → 21.780 (+2.6%) | 304.960 → 839.380 (+175.2%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1704.728 → 1477.932 (-13.3%) | 13508.988 → 13986.977 (+3.5%) | 15213.716 → 15464.909 (+1.7%) | 981.333 → 964.923 (-1.7%) | 449.641 → 390.564 (-13.1%) |
| short | 1172.845 → 1101.071 (-6.1%) | 8276.829 → 9345.608 (+12.9%) | 9449.674 → 10446.679 (+10.6%) | 869.587 → 884.593 (+1.7%) | 420.972 → 407.545 (-3.2%) |
| medium | 1005.646 → 778.089 (-22.6%) | 6977.025 → 6320.941 (-9.4%) | 7982.671 → 7099.030 (-11.1%) | 805.482 → 831.677 (+3.3%) | 386.370 → 371.963 (-3.7%) |
| long | 689.178 → 611.545 (-11.3%) | 7398.430 → 6493.069 (-12.2%) | 8087.609 → 7104.614 (-12.2%) | 802.843 → 795.710 (-0.9%) | 397.855 → 378.041 (-5.0%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.385 → 11.275 (-15.8%) | 32.402 → 15.574 (-51.9%) | 49.469 → 43.594 (-11.9%) | 1263.039 → 1262.758 (-0.0%) |
| 11–20 | 12.518 → 11.298 (-9.7%) | 29.848 → 16.715 (-44.0%) | 51.797 → 43.664 (-15.7%) | 1330.852 → 1329.477 (-0.1%) |
| 21–30 | 12.611 → 11.384 (-9.7%) | 33.723 → 14.184 (-57.9%) | 51.875 → 43.742 (-15.7%) | 1334.727 → 1329.727 (-0.4%) |
| 31–40 | 12.705 → 11.494 (-9.5%) | 33.723 → 14.738 (-56.3%) | 52.000 → 43.852 (-15.7%) | 1334.734 → 1332.438 (-0.2%) |
| 41–50 | 12.783 → 11.611 (-9.2%) | 33.949 → 14.941 (-56.0%) | 52.102 → 43.961 (-15.6%) | 1334.938 → 1332.633 (-0.2%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 304.440 → 296.538 (-2.6%) | 685.159 → 800.531 (+16.8%) | 986.638 → 1077.279 (+9.2%) |
| CPU ms | p95 | 579.552 → 417.636 (-27.9%) | 1596.491 → 1434.800 (-10.1%) | 2183.935 → 1852.437 (-15.2%) |
| Interrupt wakes | p50 | 443.500 → 441.000 (-0.6%) | 2.000 → 2.000 (+0.0%) | 445.500 → 443.000 (-0.6%) |
| Interrupt wakes | p95 | 539.000 → 499.000 (-7.4%) | 2.000 → 2.000 (+0.0%) | 541.000 → 501.000 (-7.4%) |
| Package wakes | p50 | 251.500 → 242.500 (-3.6%) | 2.000 → 2.000 (+0.0%) | 252.500 → 244.000 (-3.4%) |
| Package wakes | p95 | 307.000 → 294.000 (-4.2%) | 2.000 → 2.000 (+0.0%) | 309.000 → 296.000 (-4.2%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 12.893 → 11.291 (-12.4%) | 32.566 → 14.332 (-56.0%) | 45.459 → 25.607 (-43.7%) |
| Physical footprint MiB | p95 | 12.986 → 11.345 (-12.6%) | 32.598 → 14.410 (-55.8%) | 45.568 → 25.709 (-43.6%) |
| Lifetime peak MiB | p50 | 12.978 → 11.486 (-11.5%) | 85.582 → 67.660 (-20.9%) | 98.568 → 79.138 (-19.7%) |
| Lifetime peak MiB | p95 | 13.064 → 11.580 (-11.4%) | 85.613 → 67.722 (-20.9%) | 98.646 → 79.255 (-19.7%) |
| RSS MiB | p50 | 48.422 → 43.531 (-10.1%) | 1260.422 → 1260.141 (-0.0%) | 1308.844 → 1303.672 (-0.4%) |
| RSS MiB | p95 | 48.484 → 43.578 (-10.1%) | 1260.453 → 1260.203 (-0.0%) | 1308.922 → 1303.750 (-0.4%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.16000 → 0.31600 (+97.5%) | 0.52300 → 0.07800 (-85.1%) | 0.66000 → 0.85500 (+29.5%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.83546 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.83546 → 0.00000 (-100.0%) |
| 3 s | 0.83546 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.83546 → 0.00000 (-100.0%) |
| 10 s | 1.120 → 1.089 (-2.8%) | 0.00000 → 0.27871 (—) | 1.120 → 1.367 (+22.1%) |
| 30 s | 2.024 → 1.089 (-46.2%) | 0.00000 → 0.27871 (—) | 2.024 → 1.367 (-32.4%) |
| 60 s | 3.170 → 1.089 (-65.7%) | 0.00000 → 0.27871 (—) | 3.170 → 1.367 (-56.9%) |
| 120 s | 4.833 → 1.089 (-77.5%) | 0.00000 → 0.27871 (—) | 4.833 → 1.367 (-71.7%) |
| 300 s | 6.991 → 1.089 (-84.4%) | 0.00000 → 0.27871 (—) | 6.991 → 1.367 (-80.4%) |
| 600 s | 7.738 → 1.089 (-85.9%) | 0.00000 → 0.27871 (—) | 7.738 → 1.367 (-82.3%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4943.58208 | 4262 | 2430 | 19.98651 | 21.36151 | 87.90625 |

The individual post-delivery windows were 600.020 s and 600.010 s. Unloaded time was 60.024 s. The unloaded sleeping process used 0.00000 ms CPU.
