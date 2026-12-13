# main Standard → candidate Diagnostics

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) · **failure** · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Measurement validation passed. The numerical gate rejected 22 of 24 checks. Use `--rows 150934651890` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../first-checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 298.302 → 289.215 (-3.0%) | 861.205 → 568.080 (-34.0%) | -42.4% to +15.3% |
| Other transcription service | 3.791 → 1.185 (-68.7%) | 5.323 → 1.857 (-65.1%) | — |
| Remaining app and observer | 23.482 → 15.524 (-33.9%) | 47.602 → 36.802 (-22.7%) | — |
| Outside inference | 27.857 → 16.749 (-39.9%) | 53.473 → 39.248 (-26.6%) | -85.2% to +16.2% |
| Stop to visible text | 324.620 → 305.892 (-5.8%) | 912.502 → 589.835 (-35.4%) | -41.9% to +16.2% |
| External stop request to receipt | 325.802 → 306.469 (-5.9%) | 914.568 → 590.577 (-35.4%) | -41.8% to +16.1% |
| Start to initial panel visibility check | 3.424 → 4.585 (+33.9%) | 7.858 → 8.720 (+11.0%) | — |
| Reply to key post | 7.421 → 5.186 (-30.1%) | 17.498 → 11.107 (-36.5%) | — |
| Key post to display | 4.895 → 5.115 (+4.5%) | 11.667 → 18.968 (+62.6%) | — |
| Launch to ready | 184.043 → 146.360 (-20.5%) | 389.214 → 322.050 (-17.3%) | -37.3% to -5.9% |
| Launch through first delivery | 3725.326 → 3647.755 (-2.1%) | 4516.620 → 4058.951 (-10.1%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 240.269 → 244.370 (+1.7%) | 831.639 → 764.888 (-8.0%) | -39.8% to +24.1% |
| Other transcription service | 6.874 → 2.581 (-62.5%) | 11.177 → 5.284 (-52.7%) | — |
| Remaining app and observer | 19.107 → 13.546 (-29.1%) | 36.669 → 25.962 (-29.2%) | — |
| Outside inference | 26.597 → 16.161 (-39.2%) | 44.393 → 30.836 (-30.5%) | -46.9% to -7.6% |
| Stop to visible text | 267.834 → 264.634 (-1.2%) | 864.998 → 788.345 (-8.9%) | -40.6% to +22.1% |
| External stop request to receipt | 269.711 → 265.666 (-1.5%) | 866.602 → 789.305 (-8.9%) | -40.7% to +21.7% |
| Start to initial panel visibility check | 3.964 → 1.670 (-57.9%) | 7.192 → 3.174 (-55.9%) | — |
| Reply to key post | 4.096 → 3.287 (-19.7%) | 8.133 → 6.998 (-14.0%) | — |
| Key post to display | 3.156 → 3.819 (+21.0%) | 11.251 → 11.597 (+3.1%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 234.319 → 207.253 (-11.6%) | 831.639 → 764.888 (-8.0%) | 25.529 → 14.282 (-44.1%) | 33.413 → 28.512 (-14.7%) | 262.611 → 218.791 (-16.7%) | 864.998 → 793.400 (-8.3%) |
| 2.922 | 52 | 230.003 → 239.263 (+4.0%) | 765.747 → 521.857 (-31.8%) | 25.435 → 15.819 (-37.8%) | 39.326 → 27.291 (-30.6%) | 253.111 → 254.491 (+0.5%) | 805.072 → 551.369 (-31.5%) |
| 6.544 | 14 | 309.336 → 272.536 (-11.9%) | 1106.355 → 475.575 (-57.0%) | 30.222 → 17.934 (-40.7%) | 64.409 → 30.836 (-52.1%) | 339.196 → 284.749 (-16.1%) | 1170.764 → 497.132 (-57.5%) |
| 18.927 | 8 | 616.588 → 730.830 (+18.5%) | 1851.147 → 1176.796 (-36.4%) | 35.669 → 22.810 (-36.1%) | 60.225 → 55.042 (-8.6%) | 648.521 → 757.234 (+16.8%) | 1911.372 → 1231.838 (-35.6%) |

## Measurement 1
Mini popup with confirmation.

main `6090f82c45e5` then candidate `a867d0340da7`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 25.090 → 26.075 (+3.9%) | 2.50901 | 0.65162 | Missed |
| Active CPU ms/min | 5762.325 → 5740.614 (-0.4%) | 1920.77515 | 4701.34751 | Missed |
| Resident MiB | 1388.594 → 1374.844 (-1.0%) | 154.28819 | 1330.95312 | Missed |
| Physical footprint MiB | 36.006 → 26.396 (-26.7%) | 18.00296 | 14.91010 | Missed |
| Application footprint MiB | 13.314 → 11.486 (-13.7%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.268 → 11.455 (-13.7%) | 19.07349 | — | Met |
| Application RSS MiB | 53.188 → 43.891 (-17.5%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.141 → 43.859 (-17.5%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 300.185 → 298.135 (-0.7%) | 150.09250 | 281.58100 | Missed |
| Cold visible p95 ms | 349.805 → 458.507 (+31.1%) | 174.90250 | 442.06900 | Missed |
| Warm visible p50 ms | 232.042 → 226.298 (-2.5%) | 116.02100 | 210.37500 | Missed |
| Warm visible p95 ms | 516.947 → 546.163 (+5.7%) | 258.47350 | 530.76100 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.122 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.625 / 0.688 / 13.833 µs over 16 samples. Median at 10 µs requested work 10.188 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 24.729 → 25.424 (+2.8%) | 0.36133 → 0.65162 (+80.3%) | 25.090 → 26.075 (+3.9%) |
| 600 s after visible delivery · Interrupt wakes | 28.000 → 10.000 (-64.3%) | 1.000 → 1.000 (+0.0%) | 29.000 → 11.000 (-62.1%) |
| 600 s after visible delivery · Package wakes | 16.000 → 7.000 (-56.2%) | 0.000 → 0.000 (—) | 16.000 → 7.000 (-56.2%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.314 → 11.486 (-13.7%) | 22.692 → 14.910 (-34.3%) | 36.006 → 26.396 (-26.7%) |
| 600 s after visible delivery · RSS MiB | 53.188 → 43.891 (-17.5%) | 1335.406 → 1330.953 (-0.3%) | 1388.594 → 1374.844 (-1.0%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 11.005 → 15.284 (+38.9%) | 0.36133 → 0.00000 (-100.0%) | 11.366 → 15.284 (+34.5%) |
| 600 s shared idle · Interrupt wakes | 23.000 → 6.000 (-73.9%) | 1.00000 → 0.00000 (-100.0%) | 24.000 → 6.000 (-75.0%) |
| 600 s shared idle · Package wakes | 12.000 → 3.000 (-75.0%) | 0.000 → 0.000 (—) | 12.000 → 3.000 (-75.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.314 → 11.486 (-13.7%) | 22.692 → 14.910 (-34.3%) | 36.006 → 26.396 (-26.7%) |
| 600 s shared idle · RSS MiB | 53.188 → 43.891 (-17.5%) | 1335.406 → 1330.953 (-0.3%) | 1388.594 → 1374.844 (-1.0%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 3.058 → 6.618 (+116.4%) | Exited | 3.058 → 6.618 (+116.4%) |
| 60 s unloaded · Interrupt wakes | 4.000 → 6.000 (+50.0%) | Exited | 4.000 → 6.000 (+50.0%) |
| 60 s unloaded · Package wakes | 3.000 → 1.000 (-66.7%) | Exited | 3.000 → 1.000 (-66.7%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.268 → 11.455 (-13.7%) | Exited | 13.268 → 11.455 (-13.7%) |
| 60 s unloaded · RSS MiB | 53.141 → 43.859 (-17.5%) | Exited | 53.141 → 43.859 (-17.5%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1352.894 → 1039.266 (-23.2%) | 4409.432 → 4701.348 (+6.6%) | 5762.325 → 5740.614 (-0.4%) |
| Per input minute · Interrupt wakes | 881.791 → 920.722 (+4.4%) | 15.851 → 16.129 (+1.8%) | 897.641 → 936.851 (+4.4%) |
| Per input minute · Package wakes | 374.573 → 399.879 (+6.8%) | 6.396 → 5.005 (-21.7%) | 380.969 → 404.884 (+6.3%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.486 → 11.674 (-13.4%) | 22.723 → 14.910 (-34.4%) | 36.209 → 26.584 (-26.6%) |
| Per input minute · RSS MiB | 53.328 → 44.062 (-17.4%) | 1335.438 → 1330.953 (-0.3%) | 1388.766 → 1375.016 (-1.0%) |
| Per input minute · Disk read MiB | 0.20856 → 0.27591 (+32.3%) | 0.000 → 0.000 (—) | 0.20856 → 0.27591 (+32.3%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 16.018 → 12.830 (-19.9%) | 149.160 → 123.426 (-17.3%) | 165.022 → 135.271 (-18.0%) |
| RSS | — | — | 1390.938 → 1378.281 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.173 → 2.157 (-0.7%) | 11.000 → 11.000 (+0.0%) |
| Model loaded | 31.549 → 11.392 (-63.9%) | 68.000 → 41.891 (-38.4%) |
| After all inputs | 48.598 → 19.301 (-60.3%) | 1357.359 → 1332.000 (-1.9%) |
| Model load increment | 29.375 → 9.235 (-68.6%) | 57.000 → 30.891 (-45.8%) |
| Model and inference increment | 46.425 → 17.143 (-63.1%) | 1346.359 → 1321.000 (-1.9%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 1069.499 → 427.500 (-60.0%) | 50.126 → 19.975 (-60.2%) | 1119.624 → 447.475 (-60.0%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2213.596 → 1634.225 (-26.2%) | 9697.826 → 9660.266 (-0.4%) | 11911.422 → 11294.491 (-5.2%) | 997.744 → 1046.974 (+4.9%) | 410.256 → 479.179 (+16.8%) |
| short | 1614.847 → 1284.154 (-20.5%) | 5004.737 → 5254.091 (+5.0%) | 6619.583 → 6538.245 (-1.2%) | 909.077 → 908.288 (-0.1%) | 364.105 → 390.169 (+7.2%) |
| medium | 1279.600 → 898.338 (-29.8%) | 2848.924 → 2858.394 (+0.3%) | 4128.524 → 3756.733 (-9.0%) | 878.827 → 867.039 (-1.3%) | 398.157 → 388.989 (-2.3%) |
| long | 912.990 → 706.418 (-22.6%) | 3471.869 → 4055.025 (+16.8%) | 4384.859 → 4761.443 (+8.6%) | 809.975 → 807.598 (-0.3%) | 349.510 → 337.622 (-3.4%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.291 → 11.431 (-20.0%) | 34.816 → 15.222 (-56.3%) | 50.578 → 43.750 (-13.5%) | 1263.211 → 1262.711 (-0.0%) |
| 11–20 | 13.166 → 11.424 (-13.2%) | 43.942 → 16.371 (-62.7%) | 52.930 → 43.812 (-17.2%) | 1330.016 → 1329.320 (-0.1%) |
| 21–30 | 13.228 → 11.502 (-13.1%) | 28.637 → 13.934 (-51.3%) | 53.016 → 43.859 (-17.3%) | 1332.102 → 1329.781 (-0.2%) |
| 31–40 | 13.314 → 11.588 (-13.0%) | 29.410 → 14.551 (-50.5%) | 53.125 → 43.969 (-17.2%) | 1332.875 → 1330.570 (-0.2%) |
| 41–50 | 13.408 → 11.658 (-13.1%) | 27.145 → 14.769 (-45.6%) | 53.219 → 44.031 (-17.3%) | 1333.094 → 1330.789 (-0.2%) |

## Measurement 2
Mini popup with confirmation.

candidate `a867d0340da7` then main `6090f82c45e5`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 23.857 → 14.142 (-40.7%) | 2.38572 | 0.15392 | Missed |
| Active CPU ms/min | 9160.983 → 8213.904 (-10.3%) | 3053.66099 | 7238.63865 | Missed |
| Resident MiB | 1388.828 → 1375.891 (-0.9%) | 154.31424 | 1331.87500 | Missed |
| Physical footprint MiB | 45.068 → 26.552 (-41.1%) | 22.53418 | 14.86322 | Missed |
| Application footprint MiB | 13.424 → 11.689 (-12.9%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.393 → 11.720 (-12.5%) | 19.07349 | — | Met |
| Application RSS MiB | 53.250 → 44.016 (-17.3%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.219 → 44.047 (-17.2%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 371.417 → 342.111 (-7.9%) | 185.70850 | 325.06800 | Missed |
| Cold visible p95 ms | 1243.539 → 784.464 (-36.9%) | 621.76950 | 745.21700 | Missed |
| Warm visible p50 ms | 344.129 → 332.813 (-3.3%) | 172.06450 | 318.57900 | Missed |
| Warm visible p95 ms | 1078.834 → 831.011 (-23.0%) | 539.41700 | 809.87200 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.145 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.708 / 0.938 / 9.125 µs over 16 samples. Median at 10 µs requested work 10.479 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 23.666 → 13.988 (-40.9%) | 0.19108 → 0.15392 (-19.4%) | 23.857 → 14.142 (-40.7%) |
| 600 s after visible delivery · Interrupt wakes | 29.000 → 9.000 (-69.0%) | 2.000 → 1.000 (-50.0%) | 31.000 → 10.000 (-67.7%) |
| 600 s after visible delivery · Package wakes | 11.000 → 7.000 (-36.4%) | 1.000 → 1.000 (+0.0%) | 12.000 → 8.000 (-33.3%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.424 → 11.689 (-12.9%) | 31.645 → 14.863 (-53.0%) | 45.068 → 26.552 (-41.1%) |
| 600 s after visible delivery · RSS MiB | 53.250 → 44.016 (-17.3%) | 1335.578 → 1331.875 (-0.3%) | 1388.828 → 1375.891 (-0.9%) |
| 600 s after visible delivery · Disk read MiB | 0.01172 → 0.01953 (+66.6%) | 0.000 → 0.000 (—) | 0.01172 → 0.01953 (+66.6%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 9.196 → 4.918 (-46.5%) | 0.00000 → 0.15392 (—) | 9.196 → 5.072 (-44.8%) |
| 600 s shared idle · Interrupt wakes | 24.000 → 4.000 (-83.3%) | 0.00000 → 1.00000 (—) | 24.000 → 5.000 (-79.2%) |
| 600 s shared idle · Package wakes | 10.000 → 3.000 (-70.0%) | 0.00000 → 1.00000 (—) | 10.000 → 4.000 (-60.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.424 → 11.689 (-12.9%) | 31.645 → 14.863 (-53.0%) | 45.068 → 26.552 (-41.1%) |
| 600 s shared idle · RSS MiB | 53.250 → 44.016 (-17.3%) | 1335.578 → 1331.875 (-0.3%) | 1388.828 → 1375.891 (-0.9%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 1.766 → 1.336 (-24.3%) | Exited | 1.766 → 1.336 (-24.3%) |
| 60 s unloaded · Interrupt wakes | 5.000 → 1.000 (-80.0%) | Exited | 5.000 → 1.000 (-80.0%) |
| 60 s unloaded · Package wakes | 2.000 → 1.000 (-50.0%) | Exited | 2.000 → 1.000 (-50.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.393 → 11.720 (-12.5%) | Exited | 13.393 → 11.720 (-12.5%) |
| 60 s unloaded · RSS MiB | 53.219 → 44.047 (-17.2%) | Exited | 53.219 → 44.047 (-17.2%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1258.585 → 975.265 (-22.5%) | 7902.398 → 7238.639 (-8.4%) | 9160.983 → 8213.904 (-10.3%) |
| Per input minute · Interrupt wakes | 880.122 → 874.561 (-0.6%) | 14.460 → 14.182 (-1.9%) | 894.583 → 888.743 (-0.7%) |
| Per input minute · Package wakes | 405.440 → 437.419 (+7.9%) | 7.786 → 6.674 (-14.3%) | 413.227 → 444.093 (+7.5%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.502 → 11.767 (-12.8%) | 31.645 → 14.894 (-52.9%) | 45.146 → 26.662 (-40.9%) |
| Per input minute · RSS MiB | 53.375 → 44.172 (-17.2%) | 1335.578 → 1331.922 (-0.3%) | 1388.953 → 1376.094 (-0.9%) |
| Per input minute · Disk read MiB | 0.81469 → 0.62677 (-23.1%) | 1.07865 → 0.74517 (-30.9%) | 1.893 → 1.372 (-27.5%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.736 → 12.877 (-18.2%) | 154.066 → 122.723 (-20.3%) | 167.146 → 135.240 (-19.1%) |
| RSS | — | — | 1391.016 → 1379.141 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.173 → 2.189 (+0.7%) | 10.984 → 11.016 (+0.3%) |
| Model loaded | 28.345 → 11.314 (-60.1%) | 42.078 → 41.891 (-0.4%) |
| After all inputs | 46.238 → 18.238 (-60.6%) | 1332.312 → 1331.797 (-0.0%) |
| Model load increment | 26.172 → 9.125 (-65.1%) | 31.094 → 30.875 (-0.7%) |
| Model and inference increment | 44.065 → 16.049 (-63.6%) | 1321.328 → 1320.781 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 395.797 → 888.171 (+124.4%) | 41.830 → 31.117 (-25.6%) | 437.627 → 919.287 (+110.1%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2610.928 → 1918.337 (-26.5%) | 18169.827 → 17625.500 (-3.0%) | 20780.755 → 19543.837 (-6.0%) | 1040.410 → 1024.000 (-1.6%) | 469.333 → 525.128 (+11.9%) |
| short | 1513.859 → 1201.321 (-20.6%) | 7968.783 → 8164.267 (+2.5%) | 9482.642 → 9365.588 (-1.2%) | 879.064 → 913.027 (+3.9%) | 364.105 → 463.622 (+27.3%) |
| medium | 1052.919 → 782.805 (-25.7%) | 5689.874 → 4365.800 (-23.3%) | 6742.794 → 5148.605 (-23.6%) | 831.677 → 831.677 (+0.0%) | 428.281 → 412.564 (-3.7%) |
| long | 780.585 → 617.964 (-20.8%) | 6684.440 → 5528.929 (-17.3%) | 7465.025 → 6146.893 (-17.7%) | 811.561 → 816.316 (+0.6%) | 378.041 → 398.647 (+5.5%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.143 → 11.361 (-19.7%) | 34.848 → 15.246 (-56.2%) | 50.555 → 43.781 (-13.4%) | 1263.273 → 1262.711 (-0.0%) |
| 11–20 | 13.064 → 11.424 (-12.6%) | 43.957 → 16.457 (-62.6%) | 52.930 → 43.836 (-17.2%) | 1330.016 → 1329.414 (-0.0%) |
| 21–30 | 13.221 → 11.533 (-12.8%) | 46.270 → 14.746 (-68.1%) | 53.086 → 43.953 (-17.2%) | 1334.883 → 1331.531 (-0.3%) |
| 31–40 | 13.346 → 11.666 (-12.6%) | 31.301 → 14.535 (-53.6%) | 53.188 → 44.070 (-17.1%) | 1335.211 → 1331.516 (-0.3%) |
| 41–50 | 13.400 → 11.720 (-12.5%) | 31.496 → 14.723 (-53.3%) | 53.258 → 44.125 (-17.1%) | 1335.406 → 1331.703 (-0.3%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 281.005 → 237.524 (-15.5%) | 459.759 → 485.108 (+5.5%) | 737.987 → 726.190 (-1.6%) |
| CPU ms | p95 | 304.405 → 256.857 (-15.6%) | 533.763 → 619.631 (+16.1%) | 806.348 → 854.875 (+6.0%) |
| Interrupt wakes | p50 | 398.000 → 407.000 (+2.3%) | 2.000 → 2.000 (+0.0%) | 400.000 → 409.000 (+2.2%) |
| Interrupt wakes | p95 | 472.000 → 452.000 (-4.2%) | 3.000 → 2.000 (-33.3%) | 474.000 → 454.000 (-4.2%) |
| Package wakes | p50 | 270.000 → 255.000 (-5.6%) | 2.000 → 1.500 (-25.0%) | 271.000 → 256.000 (-5.5%) |
| Package wakes | p95 | 292.000 → 292.000 (+0.0%) | 2.000 → 2.000 (+0.0%) | 294.000 → 293.000 (-0.3%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.424 → 11.455 (-14.7%) | 32.535 → 14.035 (-56.9%) | 45.990 → 25.482 (-44.6%) |
| Physical footprint MiB | p95 | 13.533 → 11.533 (-14.8%) | 32.582 → 14.082 (-56.8%) | 46.053 → 25.584 (-44.4%) |
| Lifetime peak MiB | p50 | 13.510 → 11.627 (-13.9%) | 85.582 → 67.394 (-21.3%) | 99.099 → 79.021 (-20.3%) |
| Lifetime peak MiB | p95 | 13.611 → 11.689 (-14.1%) | 85.644 → 67.441 (-21.3%) | 99.193 → 79.115 (-20.2%) |
| RSS MiB | p50 | 49.555 → 43.766 (-11.7%) | 1260.438 → 1260.000 (-0.0%) | 1309.977 → 1303.758 (-0.5%) |
| RSS MiB | p95 | 49.625 → 43.828 (-11.7%) | 1260.469 → 1260.031 (-0.0%) | 1310.047 → 1303.844 (-0.5%) |
| Disk read MiB | p50 | 0.00800 → 0.01200 (+50.0%) | 0.000 → 0.000 (—) | 0.00800 → 0.01200 (+50.0%) |
| Disk read MiB | p95 | 0.30500 → 0.42600 (+39.7%) | 0.64100 → 0.50800 (-20.7%) | 0.93800 → 0.87100 (-7.1%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.00000 → 0.25808 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.25808 (—) |
| 3 s | 0.00000 → 0.25808 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.25808 (—) |
| 10 s | 0.92733 → 0.41771 (-55.0%) | 0.36133 → 0.00000 (-100.0%) | 1.28866 → 0.41771 (-67.6%) |
| 30 s | 1.34096 → 0.41771 (-68.8%) | 0.36133 → 0.00000 (-100.0%) | 1.70229 → 0.41771 (-75.5%) |
| 60 s | 1.68342 → 0.41771 (-75.2%) | 0.36133 → 0.00000 (-100.0%) | 2.04475 → 0.41771 (-79.6%) |
| 120 s | 2.63029 → 0.41771 (-84.1%) | 0.36133 → 0.00000 (-100.0%) | 2.99162 → 0.41771 (-86.0%) |
| 300 s | 6.369 → 4.226 (-33.7%) | 0.36133 → 0.00000 (-100.0%) | 6.731 → 4.226 (-37.2%) |
| 600 s | 11.005 → 15.284 (+38.9%) | 0.36133 → 0.00000 (-100.0%) | 11.366 → 15.284 (+34.5%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4085.76333 | 4174 | 2525 | 20.36145 | 21.73645 | 91.35938 |

The individual post-delivery windows were 600.068 s and 600.148 s. Unloaded time was 60.069 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 294.765 → 247.122 (-16.2%) | 576.248 → 527.381 (-8.5%) | 865.769 → 754.391 (-12.9%) |
| CPU ms | p95 | 514.341 → 338.289 (-34.2%) | 1499.677 → 1019.499 (-32.0%) | 2049.631 → 1357.788 (-33.8%) |
| Interrupt wakes | p50 | 419.500 → 413.500 (-1.4%) | 2.000 → 2.000 (+0.0%) | 421.500 → 415.500 (-1.4%) |
| Interrupt wakes | p95 | 531.000 → 529.000 (-0.4%) | 2.000 → 2.000 (+0.0%) | 532.000 → 531.000 (-0.2%) |
| Package wakes | p50 | 257.000 → 266.500 (+3.7%) | 2.000 → 1.500 (-25.0%) | 258.000 → 268.000 (+3.9%) |
| Package wakes | p95 | 297.000 → 292.000 (-1.7%) | 2.000 → 2.000 (+0.0%) | 299.000 → 294.000 (-1.7%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.447 → 11.455 (-14.8%) | 32.535 → 14.043 (-56.8%) | 45.982 → 25.490 (-44.6%) |
| Physical footprint MiB | p95 | 13.518 → 11.517 (-14.8%) | 32.566 → 14.082 (-56.8%) | 46.053 → 25.599 (-44.4%) |
| Lifetime peak MiB | p50 | 13.525 → 11.627 (-14.0%) | 85.582 → 67.387 (-21.3%) | 99.115 → 79.021 (-20.3%) |
| Lifetime peak MiB | p95 | 13.611 → 11.705 (-14.0%) | 85.629 → 67.426 (-21.3%) | 99.240 → 79.115 (-20.3%) |
| RSS MiB | p50 | 49.555 → 43.750 (-11.7%) | 1260.422 → 1260.000 (-0.0%) | 1309.992 → 1303.758 (-0.5%) |
| RSS MiB | p95 | 49.625 → 43.828 (-11.7%) | 1260.453 → 1260.047 (-0.0%) | 1310.062 → 1303.828 (-0.5%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.01600 → 0.01600 (+0.0%) | 0.000 → 0.000 (—) | 0.01600 → 0.01600 (+0.0%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.50242 → 0.20754 (-58.7%) | 0.00000 → 0.15392 (—) | 0.50242 → 0.36146 (-28.1%) |
| 30 s | 1.48342 → 0.20754 (-86.0%) | 0.00000 → 0.15392 (—) | 1.48342 → 0.36146 (-75.6%) |
| 60 s | 2.44696 → 0.20754 (-91.5%) | 0.00000 → 0.15392 (—) | 2.44696 → 0.36146 (-85.2%) |
| 120 s | 3.33675 → 0.20754 (-93.8%) | 0.00000 → 0.15392 (—) | 3.33675 → 0.36146 (-89.2%) |
| 300 s | 7.07875 → 0.92354 (-87.0%) | 0.00000 → 0.15392 (—) | 7.079 → 1.077 (-84.8%) |
| 600 s | 9.196 → 4.918 (-46.5%) | 0.00000 → 0.15392 (—) | 9.196 → 5.072 (-44.8%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4243.53371 | 4405 | 2468 | 20.42389 | 22.36139 | 90.89062 |

The individual post-delivery windows were 600.029 s and 600.032 s. Unloaded time was 60.037 s. The unloaded sleeping process used 0.00000 ms CPU.
