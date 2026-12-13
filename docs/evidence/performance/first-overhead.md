# twin Standard → candidate Diagnostics

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150934651914](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651914) · **success** · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Measurement validation passed. Use `--rows 150934651914` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../first-checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 324.416 → 310.160 (-4.4%) | 659.668 → 649.969 (-1.5%) | -31.9% to +38.6% |
| Other transcription service | 0.95877 → 0.99304 (+3.6%) | 2.496 → 1.682 (-32.6%) | — |
| Remaining app and observer | 17.000 → 16.055 (-5.6%) | 43.480 → 37.581 (-13.6%) | — |
| Outside inference | 17.923 → 17.017 (-5.1%) | 46.698 → 40.448 (-13.4%) | -80.5% to +58.5% |
| Stop to visible text | 341.738 → 328.250 (-3.9%) | 688.703 → 690.417 (+0.2%) | -40.2% to +37.1% |
| External stop request to receipt | 342.316 → 328.900 (-3.9%) | 689.896 → 691.438 (+0.2%) | -40.2% to +37.0% |
| Start to initial panel visibility check | 5.019 → 4.612 (-8.1%) | 9.118 → 11.686 (+28.2%) | — |
| Reply to key post | 7.339 → 5.722 (-22.0%) | 13.769 → 12.216 (-11.3%) | — |
| Key post to display | 5.452 → 5.575 (+2.3%) | 14.857 → 11.985 (-19.3%) | — |
| Launch to ready | 142.397 → 145.480 (+2.2%) | 298.232 → 256.270 (-14.1%) | -65.6% to +15.6% |
| Launch through first delivery | 3660.131 → 3665.929 (+0.2%) | 4031.552 → 4031.334 (-0.0%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 513.764 → 516.005 (+0.4%) | 1486.916 → 1385.822 (-6.8%) | -19.8% to +4.8% |
| Other transcription service | 3.205 → 3.386 (+5.6%) | 10.634 → 7.237 (-31.9%) | — |
| Remaining app and observer | 18.805 → 19.752 (+5.0%) | 63.294 → 55.164 (-12.8%) | — |
| Outside inference | 22.507 → 23.042 (+2.4%) | 75.478 → 64.148 (-15.0%) | -34.1% to +10.3% |
| Stop to visible text | 536.455 → 539.088 (+0.5%) | 1545.076 → 1417.079 (-8.3%) | -19.8% to +5.5% |
| External stop request to receipt | 537.182 → 539.928 (+0.5%) | 1547.037 → 1417.948 (-8.3%) | -19.9% to +5.5% |
| Start to initial panel visibility check | 1.716 → 1.707 (-0.5%) | 6.445 → 6.128 (-4.9%) | — |
| Reply to key post | 5.632 → 5.528 (-1.9%) | 14.904 → 14.592 (-2.1%) | — |
| Key post to display | 7.127 → 7.492 (+5.1%) | 31.781 → 27.487 (-13.5%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 415.162 → 328.433 (-20.9%) | 1193.852 → 1045.968 (-12.4%) | 17.702 → 18.258 (+3.1%) | 39.917 → 50.670 (+26.9%) | 432.493 → 347.992 (-19.5%) | 1233.769 → 1082.987 (-12.2%) |
| 2.922 | 52 | 460.069 → 536.165 (+16.5%) | 1154.979 → 1389.294 (+20.3%) | 22.695 → 23.340 (+2.8%) | 57.090 → 48.623 (-14.8%) | 488.908 → 563.871 (+15.3%) | 1193.807 → 1464.888 (+22.7%) |
| 6.544 | 14 | 563.529 → 535.061 (-5.1%) | 1689.664 → 1318.025 (-22.0%) | 23.926 → 25.814 (+7.9%) | 86.646 → 64.134 (-26.0%) | 585.035 → 561.265 (-4.1%) | 1776.310 → 1382.160 (-22.2%) |
| 18.927 | 8 | 1466.371 → 1278.345 (-12.8%) | 2700.385 → 1559.526 (-42.2%) | 67.828 → 61.285 (-9.6%) | 112.076 → 102.986 (-8.1%) | 1532.771 → 1345.552 (-12.2%) | 2812.462 → 1631.684 (-42.0%) |

## Measurement 1
Mini popup with confirmation.

twin `a867d0340da7` then candidate `a867d0340da7`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.039 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.708 / 6.750 µs over 16 samples. Median at 10 µs requested work 10.354 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 25.944 → 25.295 (-2.5%) | 0.23958 → 0.43692 (+82.4%) | 26.184 → 25.732 (-1.7%) |
| 600 s after visible delivery · Interrupt wakes | 9.000 → 13.000 (+44.4%) | 1.000 → 1.000 (+0.0%) | 10.000 → 14.000 (+40.0%) |
| 600 s after visible delivery · Package wakes | 5.000 → 8.000 (+60.0%) | 1.000 → 1.000 (+0.0%) | 6.000 → 9.000 (+50.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 11.580 → 11.533 (-0.4%) | 15.754 → 15.832 (+0.5%) | 27.334 → 27.365 (+0.1%) |
| 600 s after visible delivery · RSS MiB | 43.938 → 44.047 (+0.2%) | 1334.891 → 1332.016 (-0.2%) | 1378.828 → 1376.062 (-0.2%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 15.675 → 13.158 (-16.1%) | 0.23958 → 0.00000 (-100.0%) | 15.915 → 13.158 (-17.3%) |
| 600 s shared idle · Interrupt wakes | 5.000 → 8.000 (+60.0%) | 1.00000 → 0.00000 (-100.0%) | 6.000 → 8.000 (+33.3%) |
| 600 s shared idle · Package wakes | 2.000 → 4.000 (+100.0%) | 1.00000 → 0.00000 (-100.0%) | 3.000 → 4.000 (+33.3%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 11.580 → 11.533 (-0.4%) | 15.754 → 15.832 (+0.5%) | 27.334 → 27.365 (+0.1%) |
| 600 s shared idle · RSS MiB | 43.938 → 44.047 (+0.2%) | 1334.891 → 1332.016 (-0.2%) | 1378.828 → 1376.062 (-0.2%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.48888 → 0.29975 (-38.7%) | Exited | 0.48888 → 0.29975 (-38.7%) |
| 60 s unloaded · Interrupt wakes | 2.000 → 2.000 (+0.0%) | Exited | 2.000 → 2.000 (+0.0%) |
| 60 s unloaded · Package wakes | 0.00000 → 2.00000 (—) | Exited | 0.00000 → 2.00000 (—) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.564 → 11.627 (+0.5%) | Exited | 11.564 → 11.627 (+0.5%) |
| 60 s unloaded · RSS MiB | 43.922 → 44.203 (+0.6%) | Exited | 43.922 → 44.203 (+0.6%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1012.355 → 1102.143 (+8.9%) | 11678.044 → 11326.237 (-3.0%) | 12690.399 → 12428.380 (-2.1%) |
| Per input minute · Interrupt wakes | 864.272 → 889.299 (+2.9%) | 14.738 → 13.070 (-11.3%) | 879.010 → 902.369 (+2.7%) |
| Per input minute · Package wakes | 388.477 → 414.617 (+6.7%) | 6.674 → 5.840 (-12.5%) | 395.151 → 420.457 (+6.4%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.752 → 11.673 (-0.7%) | 15.832 → 15.832 (+0.0%) | 27.584 → 27.505 (-0.3%) |
| Per input minute · RSS MiB | 44.031 → 44.172 (+0.3%) | 1334.969 → 1332.016 (-0.2%) | 1379.000 → 1376.188 (-0.2%) |
| Per input minute · Disk read MiB | 0.29220 → 0.64740 (+121.6%) | 0.69085 → 1.01673 (+47.2%) | 0.98305 → 1.66413 (+69.3%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 12.892 → 12.830 (-0.5%) | 124.535 → 124.238 (-0.2%) | 137.302 → 136.287 (-0.7%) |
| RSS | — | — | 1382.094 → 1379.531 (-0.2%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.204 → 2.220 (+0.7%) | 11.078 → 11.094 (+0.1%) |
| Model loaded | 14.845 → 11.767 (-20.7%) | 63.781 → 41.938 (-34.2%) |
| After all inputs | 21.316 → 19.691 (-7.6%) | 1353.328 → 1331.984 (-1.6%) |
| Model load increment | 12.641 → 9.547 (-24.5%) | 52.703 → 30.844 (-41.5%) |
| Model and inference increment | 19.112 → 17.471 (-8.6%) | 1342.250 → 1320.891 (-1.6%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 765.822 → 235.967 (-69.2%) | 25.872 → 16.282 (-37.1%) | 791.694 → 252.249 (-68.1%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1789.378 → 2242.274 (+25.3%) | 23728.580 → 24881.551 (+4.9%) | 25517.958 → 27123.825 (+6.3%) | 978.051 → 1033.846 (+5.7%) | 452.923 → 557.949 (+23.2%) |
| short | 1244.584 → 1306.331 (+5.0%) | 13525.768 → 13342.167 (-1.4%) | 14770.353 → 14648.498 (-0.8%) | 905.918 → 883.803 (-2.4%) | 405.175 → 384.640 (-5.1%) |
| medium | 867.808 → 881.424 (+1.6%) | 8097.366 → 7255.890 (-10.4%) | 8965.174 → 8137.315 (-9.2%) | 844.774 → 830.367 (-1.7%) | 433.520 → 400.777 (-7.6%) |
| long | 644.130 → 710.118 (+10.2%) | 9066.551 → 8478.826 (-6.5%) | 9710.681 → 9188.944 (-5.4%) | 794.125 → 805.220 (+1.4%) | 321.771 → 352.680 (+9.6%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 11.447 → 11.439 (-0.1%) | 15.910 → 16.004 (+0.6%) | 43.648 → 43.852 (+0.5%) | 1262.773 → 1262.828 (+0.0%) |
| 11–20 | 11.463 → 11.361 (-0.9%) | 17.348 → 17.402 (+0.3%) | 43.742 → 43.922 (+0.4%) | 1329.609 → 1329.633 (+0.0%) |
| 21–30 | 11.478 → 11.377 (-0.9%) | 15.582 → 15.621 (+0.3%) | 43.781 → 43.922 (+0.3%) | 1330.703 → 1330.539 (-0.0%) |
| 31–40 | 11.611 → 11.541 (-0.6%) | 17.269 → 15.441 (-10.6%) | 43.922 → 44.070 (+0.3%) | 1332.602 → 1331.602 (-0.1%) |
| 41–50 | 11.713 → 11.642 (-0.6%) | 17.285 → 15.652 (-9.4%) | 44.000 → 44.203 (+0.5%) | 1332.805 → 1331.805 (-0.1%) |

## Measurement 2
Mini popup with confirmation.

candidate `a867d0340da7` then twin `a867d0340da7`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.051 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.833 / 14.667 µs over 16 samples. Median at 10 µs requested work 10.604 µs. Process clock 100.000 ms vs task counter 100.000 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 7.141 → 14.886 (+108.5%) | 0.45017 → 0.24913 (-44.7%) | 7.591 → 15.135 (+99.4%) |
| 600 s after visible delivery · Interrupt wakes | 6.000 → 9.000 (+50.0%) | 1.000 → 1.000 (+0.0%) | 7.000 → 10.000 (+42.9%) |
| 600 s after visible delivery · Package wakes | 1.000 → 4.000 (+300.0%) | 0.000 → 0.000 (—) | 1.000 → 4.000 (+300.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 11.517 → 11.548 (+0.3%) | 15.801 → 15.832 (+0.2%) | 27.318 → 27.380 (+0.2%) |
| 600 s after visible delivery · RSS MiB | 43.906 → 44.062 (+0.4%) | 1332.031 → 1332.062 (+0.0%) | 1375.938 → 1376.125 (+0.0%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.01562 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01562 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 0.75250 → 4.96079 (+559.2%) | 0.00000 → 0.24913 (—) | 0.75250 → 5.20992 (+592.3%) |
| 600 s shared idle · Interrupt wakes | 1.000 → 5.000 (+400.0%) | 0.00000 → 1.00000 (—) | 1.000 → 6.000 (+500.0%) |
| 600 s shared idle · Package wakes | 1.000 → 1.000 (+0.0%) | 0.000 → 0.000 (—) | 1.000 → 1.000 (+0.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 11.517 → 11.548 (+0.3%) | 15.801 → 15.832 (+0.2%) | 27.318 → 27.380 (+0.2%) |
| 600 s shared idle · RSS MiB | 43.906 → 44.062 (+0.4%) | 1332.031 → 1332.062 (+0.0%) | 1375.938 → 1376.125 (+0.0%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.01562 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01562 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.37413 → 0.44417 (+18.7%) | Exited | 0.37413 → 0.44417 (+18.7%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 2.000 (-33.3%) | Exited | 3.000 → 2.000 (-33.3%) |
| 60 s unloaded · Package wakes | 2.000 → 1.000 (-50.0%) | Exited | 2.000 → 1.000 (-50.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.517 → 11.564 (+0.4%) | Exited | 11.517 → 11.564 (+0.4%) |
| 60 s unloaded · RSS MiB | 43.875 → 44.047 (+0.4%) | Exited | 43.875 → 44.047 (+0.4%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 880.315 → 967.377 (+9.9%) | 9776.679 → 9543.464 (-2.4%) | 10656.994 → 10510.841 (-1.4%) |
| Per input minute · Interrupt wakes | 906.818 → 872.614 (-3.8%) | 13.904 → 15.016 (+8.0%) | 920.722 → 887.631 (-3.6%) |
| Per input minute · Package wakes | 407.943 → 419.066 (+2.7%) | 6.118 → 5.562 (-9.1%) | 414.061 → 424.628 (+2.6%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.642 → 11.798 (+1.3%) | 15.801 → 15.863 (+0.4%) | 27.443 → 27.662 (+0.8%) |
| Per input minute · RSS MiB | 44.016 → 44.250 (+0.5%) | 1332.031 → 1332.109 (+0.0%) | 1376.047 → 1376.359 (+0.0%) |
| Per input minute · Disk read MiB | 0.78536 → 0.66804 (-14.9%) | 1.189 → 1.335 (+12.2%) | 1.975 → 2.003 (+1.4%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 12.752 → 12.908 (+1.2%) | 125.129 → 124.207 (-0.7%) | 136.802 → 136.380 (-0.3%) |
| RSS | — | — | 1379.344 → 1379.516 (+0.0%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.204 → 2.236 (+1.4%) | 11.078 → 11.094 (+0.1%) |
| Model loaded | 11.970 → 11.986 (+0.1%) | 41.938 → 41.953 (+0.0%) |
| After all inputs | 19.754 → 19.738 (-0.1%) | 1332.016 → 1331.984 (-0.0%) |
| Model load increment | 9.766 → 9.750 (-0.2%) | 30.859 → 30.859 (-0.0%) |
| Model and inference increment | 17.550 → 17.503 (-0.3%) | 1320.938 → 1320.891 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 379.378 → 1364.275 (+259.6%) | 18.761 → 58.095 (+209.7%) | 398.138 → 1422.370 (+257.3%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1702.426 → 1672.765 (-1.7%) | 21998.451 → 15446.462 (-29.8%) | 23700.877 → 17119.227 (-27.8%) | 1030.564 → 1040.410 (+1.0%) | 505.436 → 459.487 (-9.1%) |
| short | 1067.454 → 1217.838 (+14.1%) | 10544.767 → 12092.426 (+14.7%) | 11612.221 → 13310.264 (+14.6%) | 905.128 → 900.389 (-0.5%) | 450.985 → 409.124 (-9.3%) |
| medium | 680.206 → 810.962 (+19.2%) | 5602.490 → 6483.666 (+15.7%) | 6282.696 → 7294.628 (+16.1%) | 831.677 → 857.871 (+3.1%) | 382.440 → 424.352 (+11.0%) |
| long | 582.334 → 627.056 (+7.7%) | 8564.427 → 7402.663 (-13.6%) | 9146.761 → 8029.719 (-12.2%) | 806.805 → 806.013 (-0.1%) | 319.393 → 409.743 (+28.3%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 11.345 → 11.439 (+0.8%) | 15.957 → 15.957 (+0.0%) | 43.656 → 43.883 (+0.5%) | 1262.773 → 1262.805 (+0.0%) |
| 11–20 | 11.369 → 11.486 (+1.0%) | 18.215 → 17.402 (-4.5%) | 43.758 → 43.969 (+0.5%) | 1331.469 → 1329.617 (-0.1%) |
| 21–30 | 11.408 → 11.502 (+0.8%) | 15.644 → 15.660 (+0.1%) | 43.789 → 43.992 (+0.5%) | 1331.648 → 1330.508 (-0.1%) |
| 31–40 | 11.525 → 11.611 (+0.7%) | 15.457 → 15.465 (+0.1%) | 43.883 → 44.102 (+0.5%) | 1331.648 → 1331.656 (+0.0%) |
| 41–50 | 11.595 → 11.720 (+1.1%) | 15.621 → 15.660 (+0.3%) | 43.992 → 44.219 (+0.5%) | 1331.828 → 1331.867 (+0.0%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 236.742 → 231.135 (-2.4%) | 618.411 → 582.406 (-5.8%) | 851.939 → 818.114 (-4.0%) |
| CPU ms | p95 | 347.608 → 297.413 (-14.4%) | 912.302 → 1019.311 (+11.7%) | 1165.370 → 1316.724 (+13.0%) |
| Interrupt wakes | p50 | 446.500 → 440.500 (-1.3%) | 2.000 → 2.000 (+0.0%) | 448.500 → 442.500 (-1.3%) |
| Interrupt wakes | p95 | 539.000 → 537.000 (-0.4%) | 2.000 → 3.000 (+50.0%) | 541.000 → 541.000 (+0.0%) |
| Package wakes | p50 | 262.500 → 300.500 (+14.5%) | 2.000 → 2.000 (+0.0%) | 263.500 → 302.500 (+14.8%) |
| Package wakes | p95 | 315.000 → 324.000 (+2.9%) | 2.000 → 2.000 (+0.0%) | 317.000 → 326.000 (+2.8%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 11.439 → 11.486 (+0.4%) | 14.683 → 14.699 (+0.1%) | 26.115 → 26.169 (+0.2%) |
| Physical footprint MiB | p95 | 11.564 → 11.564 (+0.0%) | 14.769 → 14.738 (-0.2%) | 26.240 → 26.271 (+0.1%) |
| Lifetime peak MiB | p50 | 11.588 → 11.674 (+0.7%) | 68.011 → 68.027 (+0.0%) | 79.623 → 79.677 (+0.1%) |
| Lifetime peak MiB | p95 | 11.705 → 11.752 (+0.4%) | 68.066 → 68.082 (+0.0%) | 79.693 → 79.771 (+0.1%) |
| RSS MiB | p50 | 43.664 → 43.875 (+0.5%) | 1260.078 → 1260.109 (+0.0%) | 1303.750 → 1303.977 (+0.0%) |
| RSS MiB | p95 | 43.734 → 43.891 (+0.4%) | 1260.125 → 1260.141 (+0.0%) | 1303.844 → 1304.031 (+0.0%) |
| Disk read MiB | p50 | 0.01000 → 0.01000 (+0.0%) | 0.000 → 0.000 (—) | 0.01000 → 0.01400 (+40.0%) |
| Disk read MiB | p95 | 0.75800 → 0.85200 (+12.4%) | 0.56600 → 0.68000 (+20.1%) | 1.324 → 1.598 (+20.7%) |
| Disk written MiB | p50 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |
| Disk written MiB | p95 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.41592 → 0.55042 (+32.3%) | 0.23958 → 0.00000 (-100.0%) | 0.65550 → 0.55042 (-16.0%) |
| 30 s | 0.41592 → 0.55042 (+32.3%) | 0.23958 → 0.00000 (-100.0%) | 0.65550 → 0.55042 (-16.0%) |
| 60 s | 15.675 → 10.120 (-35.4%) | 0.23958 → 0.00000 (-100.0%) | 15.915 → 10.120 (-36.4%) |
| 120 s | 15.675 → 10.120 (-35.4%) | 0.23958 → 0.00000 (-100.0%) | 15.915 → 10.120 (-36.4%) |
| 300 s | 15.675 → 11.287 (-28.0%) | 0.23958 → 0.00000 (-100.0%) | 15.915 → 11.287 (-29.1%) |
| 600 s | 15.675 → 13.158 (-16.1%) | 0.23958 → 0.00000 (-100.0%) | 15.915 → 13.158 (-17.3%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5084.24771 | 4132 | 2424 | 20.29901 | 21.64276 | 88.59375 |

The individual post-delivery windows were 600.055 s and 600.021 s. Unloaded time was 60.021 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 210.355 → 209.111 (-0.6%) | 520.445 → 498.831 (-4.2%) | 728.380 → 714.047 (-2.0%) |
| CPU ms | p95 | 228.828 → 250.396 (+9.4%) | 628.696 → 769.788 (+22.4%) | 840.967 → 1038.580 (+23.5%) |
| Interrupt wakes | p50 | 424.000 → 436.500 (+2.9%) | 2.000 → 2.000 (+0.0%) | 426.000 → 438.500 (+2.9%) |
| Interrupt wakes | p95 | 492.000 → 495.000 (+0.6%) | 3.000 → 3.000 (+0.0%) | 494.000 → 498.000 (+0.8%) |
| Package wakes | p50 | 294.000 → 282.000 (-4.1%) | 2.000 → 2.000 (+0.0%) | 296.000 → 282.000 (-4.7%) |
| Package wakes | p95 | 327.000 → 327.000 (+0.0%) | 2.000 → 2.000 (+0.0%) | 329.000 → 329.000 (+0.0%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 11.416 → 11.486 (+0.6%) | 14.676 → 14.699 (+0.2%) | 26.076 → 26.162 (+0.3%) |
| Physical footprint MiB | p95 | 11.502 → 11.564 (+0.5%) | 14.738 → 14.754 (+0.1%) | 26.193 → 26.240 (+0.2%) |
| Lifetime peak MiB | p50 | 11.564 → 11.658 (+0.8%) | 67.996 → 68.027 (+0.0%) | 79.552 → 79.677 (+0.2%) |
| Lifetime peak MiB | p95 | 11.642 → 11.736 (+0.8%) | 68.066 → 68.066 (+0.0%) | 79.693 → 79.740 (+0.1%) |
| RSS MiB | p50 | 43.648 → 43.859 (+0.5%) | 1260.078 → 1260.109 (+0.0%) | 1303.734 → 1303.977 (+0.0%) |
| RSS MiB | p95 | 43.734 → 43.906 (+0.4%) | 1260.109 → 1260.156 (+0.0%) | 1303.828 → 1304.047 (+0.0%) |
| Disk read MiB | p50 | 0.00400 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00400 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.07800 → 0.01200 (-84.6%) | 0.000 → 0.000 (—) | 0.07800 → 0.01200 (-84.6%) |
| Disk written MiB | p50 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |
| Disk written MiB | p95 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.75250 → 0.52121 (-30.7%) | 0.00000 → 0.24913 (—) | 0.75250 → 0.77034 (+2.4%) |
| 30 s | 0.75250 → 0.52121 (-30.7%) | 0.00000 → 0.24913 (—) | 0.75250 → 0.77034 (+2.4%) |
| 60 s | 0.75250 → 0.52121 (-30.7%) | 0.00000 → 0.24913 (—) | 0.75250 → 0.77034 (+2.4%) |
| 120 s | 0.75250 → 0.52121 (-30.7%) | 0.00000 → 0.24913 (—) | 0.75250 → 0.77034 (+2.4%) |
| 300 s | 0.75250 → 1.36121 (+80.9%) | 0.00000 → 0.24913 (—) | 0.75250 → 1.61034 (+114.0%) |
| 600 s | 0.75250 → 4.96079 (+559.2%) | 0.00000 → 0.24913 (—) | 0.75250 → 5.20992 (+592.3%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4337.97762 | 4257 | 2635 | 20.31458 | 22.2052 | 92.15625 |

The individual post-delivery windows were 600.151 s and 600.014 s. Unloaded time was 60.022 s. The unloaded sleeping process used 0.00000 ms CPU.
