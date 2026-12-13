# previous Standard → candidate Standard

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150934651907](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651907) · **success** · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Measurement validation passed. Use `--rows 150934651907` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../first-checks.md) for any failure outside measurement validation.

One paired run with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 496.738 → 467.588 (-5.9%) | 1112.191 → 1010.993 (-9.1%) | -24.0% to +46.2% |
| Other transcription service | 2.379 → 1.372 (-42.3%) | 8.820 → 2.927 (-66.8%) | — |
| Remaining app and observer | 26.522 → 26.846 (+1.2%) | 81.995 → 66.917 (-18.4%) | — |
| Outside inference | 28.837 → 28.020 (-2.8%) | 87.764 → 73.194 (-16.6%) | -35.5% to +445.0% |
| Stop to visible text | 524.284 → 495.151 (-5.6%) | 1199.954 → 1084.980 (-9.6%) | -24.3% to +41.6% |
| External stop request to receipt | 524.868 → 495.926 (-5.5%) | 1201.845 → 1086.144 (-9.6%) | -24.0% to +41.8% |
| Start to initial panel visibility check | 11.949 → 6.073 (-49.2%) | 17.652 → 18.167 (+2.9%) | — |
| Reply to key post | 9.374 → 9.937 (+6.0%) | 19.642 → 20.623 (+5.0%) | — |
| Key post to display | 8.082 → 8.775 (+8.6%) | 26.851 → 24.759 (-7.8%) | — |
| Launch to ready | 282.050 → 193.610 (-31.4%) | 472.949 → 468.430 (-1.0%) | -31.1% to +106.1% |
| Launch through first delivery | 4000.532 → 3834.519 (-4.1%) | 5038.591 → 5357.738 (+6.3%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 327.474 → 338.157 (+3.3%) | 1123.891 → 1071.230 (-4.7%) | -20.8% to +4.2% |
| Other transcription service | 4.486 → 2.832 (-36.9%) | 10.816 → 6.840 (-36.8%) | — |
| Remaining app and observer | 14.154 → 16.766 (+18.5%) | 29.926 → 44.055 (+47.2%) | — |
| Outside inference | 18.308 → 19.712 (+7.7%) | 40.339 → 50.140 (+24.3%) | -17.6% to +62.4% |
| Stop to visible text | 347.736 → 360.960 (+3.8%) | 1154.365 → 1120.733 (-2.9%) | -20.1% to +3.3% |
| External stop request to receipt | 348.746 → 362.281 (+3.9%) | 1155.743 → 1122.698 (-2.9%) | -20.1% to +3.3% |
| Start to initial panel visibility check | 1.781 → 1.877 (+5.4%) | 5.033 → 3.733 (-25.8%) | — |
| Reply to key post | 3.698 → 4.280 (+15.7%) | 7.858 → 8.415 (+7.1%) | — |
| Key post to display | 5.302 → 6.142 (+15.8%) | 16.586 → 18.345 (+10.6%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 13 | 265.799 → 290.374 (+9.2%) | 1069.034 → 1071.230 (+0.2%) | 16.116 → 18.074 (+12.1%) | 53.033 → 49.503 (-6.7%) | 281.915 → 307.831 (+9.2%) | 1122.067 → 1120.733 (-0.1%) |
| 2.922 | 26 | 320.822 → 317.480 (-1.0%) | 471.880 → 730.090 (+54.7%) | 18.391 → 18.903 (+2.8%) | 25.181 → 33.224 (+31.9%) | 340.946 → 338.336 (-0.8%) | 494.478 → 759.412 (+53.6%) |
| 6.544 | 7 | 433.886 → 391.006 (-9.9%) | 842.729 → 878.072 (+4.2%) | 20.909 → 22.114 (+5.8%) | 36.024 → 36.562 (+1.5%) | 463.659 → 414.960 (-10.5%) | 878.753 → 907.999 (+3.3%) |
| 18.927 | 4 | 1022.775 → 816.565 (-20.2%) | 1741.131 → 1408.271 (-19.1%) | 35.407 → 37.197 (+5.1%) | 58.826 → 53.827 (-8.5%) | 1052.491 → 855.485 (-18.7%) | 1799.957 → 1458.411 (-19.0%) |

## Measurement 1
Mini popup set to close immediately.

candidate `a867d0340da7` then previous `b2012aa8b7b4`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.017 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.708 / 0.750 / 9.958 µs over 16 samples. Median at 10 µs requested work 10.375 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 40.506 → 23.940 (-40.9%) | 1.156 → 1.834 (+58.7%) | 41.662 → 25.775 (-38.1%) |
| 600 s after visible delivery · Interrupt wakes | 30.000 → 9.000 (-70.0%) | 1.000 → 1.000 (+0.0%) | 31.000 → 10.000 (-67.7%) |
| 600 s after visible delivery · Package wakes | 12.000 → 7.000 (-41.7%) | 1.00000 → 0.00000 (-100.0%) | 13.000 → 7.000 (-46.2%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 12.986 → 11.439 (-11.9%) | 29.660 → 15.363 (-48.2%) | 42.647 → 26.802 (-37.2%) |
| 600 s after visible delivery · RSS MiB | 51.828 → 43.375 (-16.3%) | 1331.375 → 1334.984 (+0.3%) | 1383.203 → 1378.359 (-0.4%) |
| 600 s after visible delivery · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 36.050 → 15.892 (-55.9%) | 0.00000 → 1.83413 (—) | 36.050 → 17.726 (-50.8%) |
| 600 s shared idle · Interrupt wakes | 26.000 → 6.000 (-76.9%) | 0.00000 → 1.00000 (—) | 26.000 → 7.000 (-73.1%) |
| 600 s shared idle · Package wakes | 12.000 → 4.000 (-66.7%) | 0.000 → 0.000 (—) | 12.000 → 4.000 (-66.7%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 12.986 → 11.439 (-11.9%) | 29.660 → 15.363 (-48.2%) | 42.647 → 26.802 (-37.2%) |
| 600 s shared idle · RSS MiB | 51.828 → 43.375 (-16.3%) | 1331.375 → 1334.984 (+0.3%) | 1383.203 → 1378.359 (-0.4%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 1.78937 → 0.64233 (-64.1%) | Exited | 1.78937 → 0.64233 (-64.1%) |
| 60 s unloaded · Interrupt wakes | 6.000 → 2.000 (-66.7%) | Exited | 6.000 → 2.000 (-66.7%) |
| 60 s unloaded · Package wakes | 3.000 → 1.000 (-66.7%) | Exited | 3.000 → 1.000 (-66.7%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 12.940 → 11.439 (-11.6%) | Exited | 12.940 → 11.439 (-11.6%) |
| 60 s unloaded · RSS MiB | 51.781 → 43.375 (-16.2%) | Exited | 51.781 → 43.375 (-16.2%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1015.053 → 886.052 (-12.7%) | 7899.109 → 7655.629 (-3.1%) | 8914.162 → 8541.680 (-4.2%) |
| Per input minute · Interrupt wakes | 872.614 → 838.689 (-3.9%) | 15.294 → 14.738 (-3.6%) | 887.909 → 853.427 (-3.9%) |
| Per input minute · Package wakes | 417.954 → 389.868 (-6.7%) | 6.118 → 6.674 (+9.1%) | 424.072 → 396.542 (-6.5%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.111 → 11.642 (-11.2%) | 29.660 → 15.394 (-48.1%) | 42.772 → 27.037 (-36.8%) |
| Per input minute · RSS MiB | 51.953 → 43.531 (-16.2%) | 1331.375 → 1335.016 (+0.3%) | 1383.328 → 1378.547 (-0.3%) |
| Per input minute · Disk read MiB | 0.82120 → 0.67673 (-17.6%) | 1.11775 → 0.97654 (-12.6%) | 1.939 → 1.653 (-14.7%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.549 → 12.783 (-17.8%) | 149.816 → 123.973 (-17.3%) | 163.756 → 136.427 (-16.7%) |
| RSS | — | — | 1386.438 → 1380.969 (-0.4%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.157 → 2.189 (+1.4%) | 10.953 → 11.109 (+1.4%) |
| Model loaded | 28.345 → 14.705 (-48.1%) | 42.094 → 62.500 (+48.5%) |
| After all inputs | 45.941 → 21.613 (-53.0%) | 1332.016 → 1352.781 (+1.6%) |
| Model load increment | 26.188 → 12.516 (-52.2%) | 31.141 → 51.391 (+65.0%) |
| Model and inference increment | 43.784 → 19.425 (-55.6%) | 1321.062 → 1341.672 (+1.6%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 224.687 → 730.805 (+225.3%) | 18.768 → 50.964 (+171.5%) | 243.455 → 781.768 (+221.1%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1718.058 → 1464.370 (-14.8%) | 17562.124 → 17670.854 (+0.6%) | 19280.181 → 19135.224 (-0.8%) | 958.359 → 958.359 (+0.0%) | 449.641 → 443.077 (-1.5%) |
| short | 1172.981 → 1059.494 (-9.7%) | 8180.464 → 8563.685 (+4.7%) | 9353.445 → 9623.179 (+2.9%) | 879.064 → 865.638 (-1.5%) | 378.322 → 383.850 (+1.5%) |
| medium | 884.118 → 771.185 (-12.8%) | 4866.236 → 5678.231 (+16.7%) | 5750.353 → 6449.416 (+12.2%) | 827.748 → 808.102 (-2.4%) | 416.493 → 433.520 (+4.1%) |
| long | 740.085 → 620.252 (-16.2%) | 7109.652 → 5513.094 (-22.5%) | 7849.736 → 6133.346 (-21.9%) | 786.992 → 795.710 (+1.1%) | 393.892 → 354.265 (-10.1%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.900 → 11.314 (-18.6%) | 34.535 → 15.605 (-54.8%) | 49.148 → 43.203 (-12.1%) | 1262.930 → 1262.656 (-0.0%) |
| 11–20 | 12.744 → 11.392 (-10.6%) | 43.887 → 17.887 (-59.2%) | 51.500 → 43.297 (-15.9%) | 1329.945 → 1330.727 (+0.1%) |
| 21–30 | 12.799 → 11.439 (-10.6%) | 29.098 → 14.418 (-50.5%) | 51.617 → 43.344 (-16.0%) | 1330.812 → 1333.836 (+0.2%) |
| 31–40 | 12.924 → 11.517 (-10.9%) | 29.270 → 15.004 (-48.7%) | 51.766 → 43.430 (-16.1%) | 1330.969 → 1334.609 (+0.3%) |
| 41–50 | 12.994 → 11.611 (-10.6%) | 29.465 → 15.199 (-48.4%) | 51.852 → 43.500 (-16.1%) | 1331.172 → 1334.812 (+0.3%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 326.319 → 270.260 (-17.2%) | 732.927 → 703.939 (-4.0%) | 1064.824 → 963.658 (-9.5%) |
| CPU ms | p95 | 474.526 → 440.151 (-7.2%) | 1483.545 → 1260.698 (-15.0%) | 1992.944 → 1663.649 (-16.5%) |
| Interrupt wakes | p50 | 464.500 → 465.000 (+0.1%) | 2.000 → 2.000 (+0.0%) | 466.500 → 467.000 (+0.1%) |
| Interrupt wakes | p95 | 535.000 → 540.000 (+0.9%) | 2.000 → 2.000 (+0.0%) | 537.000 → 542.000 (+0.9%) |
| Package wakes | p50 | 292.500 → 272.500 (-6.8%) | 1.000 → 1.000 (+0.0%) | 293.500 → 274.000 (-6.6%) |
| Package wakes | p95 | 335.000 → 323.000 (-3.6%) | 2.000 → 2.000 (+0.0%) | 337.000 → 324.000 (-3.9%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.002 → 11.322 (-12.9%) | 32.316 → 14.332 (-55.7%) | 45.318 → 25.646 (-43.4%) |
| Physical footprint MiB | p95 | 13.080 → 11.408 (-12.8%) | 32.348 → 14.379 (-55.5%) | 45.396 → 25.755 (-43.3%) |
| Lifetime peak MiB | p50 | 13.080 → 11.517 (-11.9%) | 85.379 → 67.660 (-20.8%) | 98.467 → 79.169 (-19.6%) |
| Lifetime peak MiB | p95 | 13.158 → 11.611 (-11.8%) | 85.410 → 67.707 (-20.7%) | 98.537 → 79.302 (-19.5%) |
| RSS MiB | p50 | 48.094 → 43.109 (-10.4%) | 1260.188 → 1259.961 (-0.0%) | 1308.289 → 1303.078 (-0.4%) |
| RSS MiB | p95 | 48.156 → 43.203 (-10.3%) | 1260.219 → 1260.000 (-0.0%) | 1308.344 → 1303.172 (-0.4%) |
| Disk read MiB | p50 | 0.00800 → 0.01200 (+50.0%) | 0.00000 → 0.00200 (—) | 0.01000 → 0.01600 (+60.0%) |
| Disk read MiB | p95 | 0.26600 → 0.37500 (+41.0%) | 0.67600 → 0.50800 (-24.9%) | 0.91000 → 0.88300 (-3.0%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.00000 → 0.49733 (—) | 0.00000 → 1.83413 (—) | 0.00000 → 2.33146 (—) |
| 30 s | 2.47992 → 0.49733 (-79.9%) | 0.00000 → 1.83413 (—) | 2.480 → 2.331 (-6.0%) |
| 60 s | 5.60633 → 0.49733 (-91.1%) | 0.00000 → 1.83413 (—) | 5.606 → 2.331 (-58.4%) |
| 120 s | 25.860 → 15.892 (-38.5%) | 0.00000 → 1.83413 (—) | 25.860 → 17.726 (-31.5%) |
| 300 s | 34.656 → 15.892 (-54.1%) | 0.00000 → 1.83413 (—) | 34.656 → 17.726 (-48.9%) |
| 600 s | 36.050 → 15.892 (-55.9%) | 0.00000 → 1.83413 (—) | 36.050 → 17.726 (-50.8%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4721.3275 | 4250 | 2461 | 20.33014 | 21.67389 | 91.53125 |

The individual post-delivery windows were 600.149 s and 600.002 s. Unloaded time was 60.054 s. The unloaded sleeping process used 0.00000 ms CPU.
