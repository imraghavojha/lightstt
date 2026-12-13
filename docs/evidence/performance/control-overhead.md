# twin Standard → candidate Diagnostics

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150907699912](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699912) · **success** · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Measurement validation passed. Use `--rows 150907699912` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../control-checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 719.575 → 674.492 (-6.3%) | 1320.503 → 1224.888 (-7.2%) | -25.9% to +14.5% |
| Other transcription service | 1.751 → 2.111 (+20.6%) | 3.353 → 4.536 (+35.3%) | — |
| Remaining app and observer | 36.338 → 33.615 (-7.5%) | 93.081 → 65.975 (-29.1%) | — |
| Outside inference | 38.397 → 36.072 (-6.1%) | 95.755 → 71.844 (-25.0%) | -76.7% to +30.8% |
| Stop to visible text | 755.242 → 702.452 (-7.0%) | 1371.230 → 1282.563 (-6.5%) | -28.2% to +16.2% |
| External stop request to receipt | 756.786 → 703.501 (-7.0%) | 1372.294 → 1284.662 (-6.4%) | -28.4% to +16.3% |
| Start to initial panel visibility check | 9.099 → 9.078 (-0.2%) | 19.253 → 24.561 (+27.6%) | — |
| Reply to key post | 14.278 → 11.330 (-20.6%) | 34.443 → 18.872 (-45.2%) | — |
| Key post to display | 12.243 → 11.778 (-3.8%) | 23.333 → 23.372 (+0.2%) | — |
| Launch to ready | 248.686 → 261.842 (+5.3%) | 420.682 → 389.299 (-7.5%) | -42.9% to +21.8% |
| Launch through first delivery | 4208.677 → 4166.197 (-1.0%) | 4961.993 → 4818.690 (-2.9%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 641.660 → 656.839 (+2.4%) | 1434.319 → 1387.436 (-3.3%) | -15.1% to +7.2% |
| Other transcription service | 3.499 → 3.729 (+6.6%) | 8.946 → 10.008 (+11.9%) | — |
| Remaining app and observer | 22.465 → 24.572 (+9.4%) | 61.946 → 51.712 (-16.5%) | — |
| Outside inference | 25.590 → 27.417 (+7.1%) | 69.900 → 61.732 (-11.7%) | -28.5% to +6.3% |
| Stop to visible text | 682.460 → 681.253 (-0.2%) | 1480.746 → 1449.250 (-2.1%) | -14.4% to +7.7% |
| External stop request to receipt | 683.869 → 682.117 (-0.3%) | 1481.851 → 1450.670 (-2.1%) | -14.3% to +7.7% |
| Start to initial panel visibility check | 2.039 → 1.978 (-3.0%) | 4.164 → 5.835 (+40.1%) | — |
| Reply to key post | 6.820 → 7.482 (+9.7%) | 17.454 → 15.497 (-11.2%) | — |
| Key post to display | 9.257 → 9.403 (+1.6%) | 33.047 → 27.923 (-15.5%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 537.146 → 503.599 (-6.2%) | 1350.579 → 1298.505 (-3.9%) | 24.971 → 25.069 (+0.4%) | 66.359 → 45.765 (-31.0%) | 560.992 → 531.880 (-5.2%) | 1452.721 → 1344.270 (-7.5%) |
| 2.922 | 52 | 538.375 → 599.631 (+11.4%) | 1391.761 → 1387.352 (-0.3%) | 22.667 → 25.063 (+10.6%) | 64.151 → 61.732 (-3.8%) | 559.059 → 635.802 (+13.7%) | 1436.159 → 1436.549 (+0.0%) |
| 6.544 | 14 | 901.002 → 973.712 (+8.1%) | 1434.319 → 1385.342 (-3.4%) | 32.327 → 41.803 (+29.3%) | 69.900 → 62.093 (-11.2%) | 930.257 → 1018.180 (+9.5%) | 1490.020 → 1426.916 (-4.2%) |
| 18.927 | 8 | 1313.930 → 1306.555 (-0.6%) | 2054.183 → 1629.738 (-20.7%) | 49.049 → 55.154 (+12.4%) | 84.441 → 77.920 (-7.7%) | 1362.337 → 1359.096 (-0.2%) | 2138.624 → 1690.096 (-21.0%) |

## Measurement 1
Mini popup with confirmation.

twin `c74c77011845` then candidate `c74c77011845`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.106 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.688 / 6.750 µs over 16 samples. Median at 10 µs requested work 10.688 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 26.076 → 24.111 (-7.5%) | 0.55200 → 0.85796 (+55.4%) | 26.628 → 24.969 (-6.2%) |
| 600 s after visible delivery · Interrupt wakes | 12.000 → 12.000 (+0.0%) | 1.000 → 1.000 (+0.0%) | 13.000 → 13.000 (+0.0%) |
| 600 s after visible delivery · Package wakes | 4.000 → 3.000 (-25.0%) | 0.000 → 0.000 (—) | 4.000 → 3.000 (-25.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 11.517 → 11.361 (-1.4%) | 14.816 → 14.832 (+0.1%) | 26.334 → 26.193 (-0.5%) |
| 600 s after visible delivery · RSS MiB | 43.875 → 43.859 (-0.0%) | 1331.234 → 1332.203 (+0.1%) | 1375.109 → 1376.062 (+0.1%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 14.728 → 15.593 (+5.9%) | 0.55200 → 0.00000 (-100.0%) | 15.280 → 15.593 (+2.1%) |
| 600 s shared idle · Interrupt wakes | 8.000 → 7.000 (-12.5%) | 1.00000 → 0.00000 (-100.0%) | 9.000 → 7.000 (-22.2%) |
| 600 s shared idle · Package wakes | 4.000 → 3.000 (-25.0%) | 0.000 → 0.000 (—) | 4.000 → 3.000 (-25.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 11.517 → 11.361 (-1.4%) | 14.816 → 14.832 (+0.1%) | 26.334 → 26.193 (-0.5%) |
| 600 s shared idle · RSS MiB | 43.875 → 43.859 (-0.0%) | 1331.234 → 1332.203 (+0.1%) | 1375.109 → 1376.062 (+0.1%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.00000 → 2.14400 (—) | Exited | 0.00000 → 2.14400 (—) |
| 60 s unloaded · Interrupt wakes | 0.00000 → 4.00000 (—) | Exited | 0.00000 → 4.00000 (—) |
| 60 s unloaded · Package wakes | 0.00000 → 1.00000 (—) | Exited | 0.00000 → 1.00000 (—) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.595 → 11.377 (-1.9%) | Exited | 11.595 → 11.377 (-1.9%) |
| 60 s unloaded · RSS MiB | 44.000 → 43.875 (-0.3%) | Exited | 44.000 → 43.875 (-0.3%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 913.875 → 995.044 (+8.9%) | 11303.826 → 11457.342 (+1.4%) | 12217.701 → 12452.386 (+1.9%) |
| Per input minute · Interrupt wakes | 871.780 → 866.218 (-0.6%) | 13.626 → 13.904 (+2.0%) | 885.406 → 880.122 (-0.6%) |
| Per input minute · Package wakes | 402.938 → 432.136 (+7.2%) | 6.118 → 5.005 (-18.2%) | 409.055 → 437.141 (+6.9%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.720 → 11.455 (-2.3%) | 14.863 → 14.832 (-0.2%) | 26.584 → 26.287 (-1.1%) |
| Per input minute · RSS MiB | 44.062 → 43.969 (-0.2%) | 1331.297 → 1332.203 (+0.1%) | 1375.359 → 1376.172 (+0.1%) |
| Per input minute · Disk read MiB | 0.68977 → 0.94504 (+37.0%) | 1.409 → 1.450 (+2.9%) | 2.099 → 2.395 (+14.1%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 12.799 → 12.642 (-1.2%) | 123.223 → 123.238 (+0.0%) | 135.037 → 135.287 (+0.2%) |
| RSS | — | — | 1378.500 → 1379.516 (+0.1%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.220 → 2.251 (+1.4%) | 11.156 → 11.188 (+0.3%) |
| Model loaded | 13.970 → 11.033 (-21.0%) | 63.516 → 42.094 (-33.7%) |
| After all inputs | 20.551 → 19.019 (-7.5%) | 1353.047 → 1332.281 (-1.5%) |
| Model load increment | 11.750 → 8.782 (-25.3%) | 52.359 → 30.906 (-41.0%) |
| Model and inference increment | 18.331 → 16.768 (-8.5%) | 1341.891 → 1321.094 (-1.5%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 1288.232 → 489.158 (-62.0%) | 55.488 → 22.290 (-59.8%) | 1343.720 → 511.448 (-61.9%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 1754.567 → 2044.426 (+16.5%) | 26093.280 → 24818.433 (-4.9%) | 27847.846 → 26862.858 (-3.5%) | 1050.256 → 1063.385 (+1.3%) | 443.077 → 485.744 (+9.6%) |
| short | 1133.774 → 1268.083 (+11.8%) | 13687.114 → 13994.631 (+2.2%) | 14820.888 → 15262.714 (+3.0%) | 899.600 → 887.752 (-1.3%) | 407.545 → 469.150 (+15.1%) |
| medium | 742.999 → 754.868 (+1.6%) | 7311.123 → 7853.183 (+7.4%) | 8054.121 → 8608.051 (+6.9%) | 847.394 → 819.889 (-3.2%) | 430.900 → 358.865 (-16.7%) |
| long | 572.400 → 585.868 (+2.4%) | 7749.422 → 7840.167 (+1.2%) | 8321.822 → 8426.035 (+1.3%) | 807.598 → 807.598 (+0.0%) | 364.568 → 422.424 (+15.9%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 11.424 → 11.322 (-0.9%) | 15.090 → 15.105 (+0.1%) | 43.695 → 43.773 (+0.2%) | 1262.969 → 1262.984 (+0.0%) |
| 11–20 | 11.345 → 11.252 (-0.8%) | 16.637 → 16.598 (-0.2%) | 43.742 → 43.797 (+0.1%) | 1329.805 → 1329.781 (-0.0%) |
| 21–30 | 11.408 → 11.252 (-1.4%) | 13.965 → 14.769 (+5.8%) | 43.789 → 43.781 (-0.0%) | 1329.953 → 1330.844 (+0.1%) |
| 31–40 | 11.517 → 11.377 (-1.2%) | 14.434 → 14.637 (+1.4%) | 43.906 → 43.914 (+0.0%) | 1330.852 → 1331.828 (+0.1%) |
| 41–50 | 11.611 → 11.463 (-1.3%) | 14.637 → 14.777 (+1.0%) | 44.008 → 43.984 (-0.1%) | 1331.055 → 1332.039 (+0.1%) |

## Measurement 2
Mini popup with confirmation.

candidate `c74c77011845` then twin `c74c77011845`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

215.765 seconds of warm input per version. Shared idle 600.049 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.750 / 1.146 / 21.542 µs over 16 samples. Median at 10 µs requested work 10.688 µs. Process clock 100.007 ms vs task counter 100.009 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 10.699 → 13.685 (+27.9%) | 0.65854 → 0.18012 (-72.6%) | 11.358 → 13.865 (+22.1%) |
| 600 s after visible delivery · Interrupt wakes | 6.000 → 9.000 (+50.0%) | 1.000 → 1.000 (+0.0%) | 7.000 → 10.000 (+42.9%) |
| 600 s after visible delivery · Package wakes | 6.000 → 5.000 (-16.7%) | 1.00000 → 0.00000 (-100.0%) | 7.000 → 5.000 (-28.6%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 11.549 → 11.533 (-0.1%) | 16.644 → 14.848 (-10.8%) | 28.193 → 26.381 (-6.4%) |
| 600 s after visible delivery · RSS MiB | 43.891 → 44.031 (+0.3%) | 1334.031 → 1333.172 (-0.1%) | 1377.922 → 1377.203 (-0.1%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s after visible delivery · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · CPU ms | 0.68600 → 5.89825 (+759.8%) | 0.00000 → 0.18012 (—) | 0.68600 → 6.07837 (+786.1%) |
| 600 s shared idle · Interrupt wakes | 1.000 → 5.000 (+400.0%) | 0.00000 → 1.00000 (—) | 1.000 → 6.000 (+500.0%) |
| 600 s shared idle · Package wakes | 1.000 → 2.000 (+100.0%) | 0.000 → 0.000 (—) | 1.000 → 2.000 (+100.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 11.549 → 11.533 (-0.1%) | 16.644 → 14.848 (-10.8%) | 28.193 → 26.381 (-6.4%) |
| 600 s shared idle · RSS MiB | 43.891 → 44.031 (+0.3%) | 1334.031 → 1333.172 (-0.1%) | 1377.922 → 1377.203 (-0.1%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.02734 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02734 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.39946 → 0.58108 (+45.5%) | Exited | 0.39946 → 0.58108 (+45.5%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 1.000 (-66.7%) | Exited | 3.000 → 1.000 (-66.7%) |
| 60 s unloaded · Package wakes | 2.00000 → 0.00000 (-100.0%) | Exited | 2.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 11.564 → 11.580 (+0.1%) | Exited | 11.564 → 11.580 (+0.1%) |
| 60 s unloaded · RSS MiB | 43.922 → 44.078 (+0.4%) | Exited | 43.922 → 44.078 (+0.4%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1081.152 → 1132.212 (+4.7%) | 14213.838 → 13317.918 (-6.3%) | 15294.990 → 14450.130 (-5.5%) |
| Per input minute · Interrupt wakes | 875.117 → 862.047 (-1.5%) | 13.348 → 13.348 (+0.0%) | 888.465 → 875.395 (-1.5%) |
| Per input minute · Package wakes | 402.381 → 411.836 (+2.3%) | 5.284 → 5.284 (+0.0%) | 407.665 → 417.120 (+2.3%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 11.767 → 11.752 (-0.1%) | 16.644 → 14.894 (-10.5%) | 28.412 → 26.646 (-6.2%) |
| Per input minute · RSS MiB | 44.062 → 44.188 (+0.3%) | 1334.031 → 1333.219 (-0.1%) | 1378.094 → 1377.406 (-0.0%) |
| Per input minute · Disk read MiB | 0.27917 → 0.22811 (-18.3%) | 0.00000 → 0.00109 (—) | 0.27917 → 0.22920 (-17.9%) |
| Per input minute · Disk written MiB | 3.966 → 3.966 (+0.0%) | 0.000 → 0.000 (—) | 3.966 → 3.966 (+0.0%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 12.908 → 12.892 (-0.1%) | 123.566 → 123.254 (-0.3%) | 136.443 → 135.537 (-0.7%) |
| RSS | — | — | 1381.281 → 1380.406 (-0.1%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.204 → 2.236 (+1.4%) | 11.141 → 11.172 (+0.3%) |
| Model loaded | 10.986 → 11.033 (+0.4%) | 42.078 → 42.125 (+0.1%) |
| After all inputs | 19.051 → 19.066 (+0.1%) | 1332.281 → 1332.297 (+0.0%) |
| Model load increment | 8.782 → 8.797 (+0.2%) | 30.938 → 30.953 (+0.1%) |
| Model and inference increment | 16.846 → 16.831 (-0.1%) | 1321.141 → 1321.125 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 268.395 → 1295.033 (+382.5%) | 26.149 → 44.659 (+70.8%) | 294.544 → 1339.692 (+354.8%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2185.969 → 2212.524 (+1.2%) | 34342.482 → 30720.444 (-10.5%) | 36528.451 → 32932.968 (-9.8%) | 1007.590 → 974.769 (-3.3%) | 525.128 → 489.026 (-6.9%) |
| short | 1321.734 → 1374.234 (+4.0%) | 16430.717 → 15891.714 (-3.3%) | 17752.450 → 17265.948 (-2.7%) | 897.230 → 900.389 (+0.4%) | 364.105 → 424.921 (+16.7%) |
| medium | 856.912 → 995.786 (+16.2%) | 10574.025 → 10908.319 (+3.2%) | 11430.936 → 11904.105 (+4.1%) | 840.845 → 842.155 (+0.2%) | 365.414 → 386.370 (+5.7%) |
| long | 657.360 → 666.834 (+1.4%) | 9313.967 → 7971.028 (-14.4%) | 9971.328 → 8637.862 (-13.4%) | 786.199 → 794.917 (+1.1%) | 391.515 → 392.307 (+0.2%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 11.439 → 11.400 (-0.3%) | 15.082 → 15.113 (+0.2%) | 43.688 → 43.852 (+0.4%) | 1263.000 → 1263.039 (+0.0%) |
| 11–20 | 11.486 → 11.455 (-0.3%) | 16.410 → 15.535 (-5.3%) | 43.766 → 43.922 (+0.4%) | 1329.922 → 1329.711 (-0.0%) |
| 21–30 | 11.470 → 11.470 (+0.0%) | 13.855 → 13.926 (+0.5%) | 43.789 → 43.953 (+0.4%) | 1330.125 → 1331.984 (+0.1%) |
| 31–40 | 11.650 → 11.595 (-0.5%) | 15.363 → 14.441 (-6.0%) | 43.945 → 44.055 (+0.2%) | 1331.805 → 1332.695 (+0.1%) |
| 41–50 | 11.720 → 11.697 (-0.2%) | 15.551 → 14.652 (-5.8%) | 44.039 → 44.172 (+0.3%) | 1332.008 → 1332.898 (+0.1%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 335.859 → 344.446 (+2.6%) | 997.919 → 923.275 (-7.5%) | 1372.676 → 1300.180 (-5.3%) |
| CPU ms | p95 | 448.414 → 462.612 (+3.2%) | 1575.106 → 1433.685 (-9.0%) | 2023.519 → 1899.425 (-6.1%) |
| Interrupt wakes | p50 | 481.500 → 476.500 (-1.0%) | 2.000 → 2.000 (+0.0%) | 483.000 → 478.500 (-0.9%) |
| Interrupt wakes | p95 | 538.000 → 534.000 (-0.7%) | 3.000 → 2.000 (-33.3%) | 540.000 → 536.000 (-0.7%) |
| Package wakes | p50 | 237.500 → 247.000 (+4.0%) | 2.000 → 1.000 (-50.0%) | 239.500 → 248.500 (+3.8%) |
| Package wakes | p95 | 317.000 → 314.000 (-0.9%) | 2.000 → 2.000 (+0.0%) | 319.000 → 315.000 (-1.3%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 11.408 → 11.400 (-0.1%) | 13.801 → 13.816 (+0.1%) | 25.208 → 25.209 (+0.0%) |
| Physical footprint MiB | p95 | 11.471 → 11.470 (-0.0%) | 13.848 → 13.847 (-0.0%) | 25.271 → 25.302 (+0.1%) |
| Lifetime peak MiB | p50 | 11.580 → 11.603 (+0.2%) | 67.144 → 67.144 (+0.0%) | 78.709 → 78.771 (+0.1%) |
| Lifetime peak MiB | p95 | 11.627 → 11.705 (+0.7%) | 67.176 → 67.191 (+0.0%) | 78.771 → 78.849 (+0.1%) |
| RSS MiB | p50 | 43.625 → 43.781 (+0.4%) | 1260.266 → 1260.297 (+0.0%) | 1303.883 → 1304.070 (+0.0%) |
| RSS MiB | p95 | 43.672 → 43.844 (+0.4%) | 1260.281 → 1260.312 (+0.0%) | 1303.938 → 1304.109 (+0.0%) |
| Disk read MiB | p50 | 0.00800 → 0.00800 (+0.0%) | 0.000 → 0.000 (—) | 0.00800 → 0.01000 (+25.0%) |
| Disk read MiB | p95 | 0.70300 → 0.82400 (+17.2%) | 0.53500 → 0.71900 (+34.4%) | 1.250 → 1.543 (+23.4%) |
| Disk written MiB | p50 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |
| Disk written MiB | p95 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 1.17383 → 0.17583 (-85.0%) | 0.55200 → 0.00000 (-100.0%) | 1.72583 → 0.17583 (-89.8%) |
| 30 s | 14.728 → 12.231 (-17.0%) | 0.55200 → 0.00000 (-100.0%) | 15.280 → 12.231 (-20.0%) |
| 60 s | 14.728 → 12.231 (-17.0%) | 0.55200 → 0.00000 (-100.0%) | 15.280 → 12.231 (-20.0%) |
| 120 s | 14.728 → 12.231 (-17.0%) | 0.55200 → 0.00000 (-100.0%) | 15.280 → 12.231 (-20.0%) |
| 300 s | 14.728 → 15.484 (+5.1%) | 0.55200 → 0.00000 (-100.0%) | 15.280 → 15.484 (+1.3%) |
| 600 s | 14.728 → 15.593 (+5.9%) | 0.55200 → 0.00000 (-100.0%) | 15.280 → 15.593 (+2.1%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5253.45912 | 4214 | 2419 | 20.34589 | 22.25214 | 87.42188 |

The individual post-delivery windows were 600.008 s and 600.017 s. Unloaded time was 60.041 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 347.233 → 378.012 (+8.9%) | 1041.879 → 1216.510 (+16.8%) | 1369.092 → 1619.403 (+18.3%) |
| CPU ms | p95 | 474.979 → 557.548 (+17.4%) | 1509.081 → 1579.186 (+4.6%) | 2041.014 → 2109.953 (+3.4%) |
| Interrupt wakes | p50 | 489.500 → 503.500 (+2.9%) | 2.000 → 2.000 (+0.0%) | 491.500 → 505.500 (+2.8%) |
| Interrupt wakes | p95 | 536.000 → 534.000 (-0.4%) | 2.000 → 3.000 (+50.0%) | 538.000 → 536.000 (-0.4%) |
| Package wakes | p50 | 241.500 → 258.000 (+6.8%) | 2.000 → 1.000 (-50.0%) | 242.000 → 259.000 (+7.0%) |
| Package wakes | p95 | 310.000 → 315.000 (+1.6%) | 2.000 → 2.000 (+0.0%) | 311.000 → 316.000 (+1.6%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 11.416 → 11.408 (-0.1%) | 13.801 → 13.816 (+0.1%) | 25.232 → 25.224 (-0.0%) |
| Physical footprint MiB | p95 | 11.470 → 11.486 (+0.1%) | 13.832 → 13.847 (+0.1%) | 25.271 → 25.318 (+0.2%) |
| Lifetime peak MiB | p50 | 11.580 → 11.619 (+0.3%) | 67.137 → 67.144 (+0.0%) | 78.740 → 78.755 (+0.0%) |
| Lifetime peak MiB | p95 | 11.642 → 11.689 (+0.4%) | 67.160 → 67.176 (+0.0%) | 78.771 → 78.834 (+0.1%) |
| RSS MiB | p50 | 43.625 → 43.773 (+0.3%) | 1260.266 → 1260.297 (+0.0%) | 1303.891 → 1304.062 (+0.0%) |
| RSS MiB | p95 | 43.688 → 43.859 (+0.4%) | 1260.281 → 1260.328 (+0.0%) | 1303.938 → 1304.156 (+0.0%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.19900 → 0.33200 (+66.8%) | 0.50000 → 0.53900 (+7.8%) | 0.69500 → 0.87100 (+25.3%) |
| Disk written MiB | p50 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |
| Disk written MiB | p95 | 0.18800 → 0.18800 (+0.0%) | 0.000 → 0.000 (—) | 0.18800 → 0.18800 (+0.0%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.68600 → 0.77283 (+12.7%) | 0.00000 → 0.18012 (—) | 0.68600 → 0.95295 (+38.9%) |
| 30 s | 0.68600 → 0.77283 (+12.7%) | 0.00000 → 0.18012 (—) | 0.68600 → 0.95295 (+38.9%) |
| 60 s | 0.68600 → 0.77283 (+12.7%) | 0.00000 → 0.18012 (—) | 0.68600 → 0.95295 (+38.9%) |
| 120 s | 0.68600 → 0.77283 (+12.7%) | 0.00000 → 0.18012 (—) | 0.68600 → 0.95295 (+38.9%) |
| 300 s | 0.68600 → 5.78804 (+743.7%) | 0.00000 → 0.18012 (—) | 0.68600 → 5.96816 (+770.0%) |
| 600 s | 0.68600 → 5.89825 (+759.8%) | 0.00000 → 0.18012 (—) | 0.68600 → 6.07837 (+786.1%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 6026.15554 | 4408 | 2463 | 20.36139 | 22.31451 | 91.03125 |

The individual post-delivery windows were 600.152 s and 600.147 s. Unloaded time was 60.018 s. The unloaded sleeping process used 0.00000 ms CPU.
