# main Standard → candidate Diagnostics

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) · **failure** · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Measurement validation passed. The numerical gate rejected 22 of 24 checks. Use `--rows 150986049943` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 443.083 → 437.092 (-1.4%) | 1071.703 → 1038.899 (-3.1%) | -23.3% to +48.4% |
| Other transcription service | 3.683 → 1.310 (-64.4%) | 8.644 → 3.689 (-57.3%) | — |
| Remaining app and observer | 27.210 → 23.572 (-13.4%) | 63.168 → 58.152 (-7.9%) | — |
| Outside inference | 30.848 → 24.754 (-19.8%) | 71.051 → 63.223 (-11.0%) | -89.1% to +46.1% |
| Stop to visible text | 472.434 → 459.656 (-2.7%) | 1394.332 → 1114.442 (-20.1%) | -29.2% to +46.2% |
| External stop request to receipt | 473.333 → 460.279 (-2.8%) | 1396.523 → 1116.782 (-20.0%) | -29.2% to +46.3% |
| Start to initial panel visibility check | 4.342 → 5.849 (+34.7%) | 8.338 → 14.356 (+72.2%) | — |
| Reply to key post | 9.760 → 8.654 (-11.3%) | 21.726 → 17.909 (-17.6%) | — |
| Key post to display | 7.155 → 8.469 (+18.4%) | 17.940 → 18.228 (+1.6%) | — |
| Launch to ready | 229.868 → 192.331 (-16.3%) | 429.859 → 407.207 (-5.3%) | -32.4% to +84.2% |
| Launch through first delivery | 3884.910 → 3853.919 (-0.8%) | 4926.860 → 4820.969 (-2.1%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 339.857 → 318.001 (-6.4%) | 1053.374 → 936.682 (-11.1%) | -33.8% to +1.0% |
| Other transcription service | 6.918 → 2.753 (-60.2%) | 15.535 → 6.906 (-55.5%) | — |
| Remaining app and observer | 21.400 → 15.863 (-25.9%) | 45.828 → 33.010 (-28.0%) | — |
| Outside inference | 28.386 → 18.862 (-33.6%) | 61.966 → 39.499 (-36.3%) | -51.9% to -22.9% |
| Stop to visible text | 367.065 → 338.634 (-7.7%) | 1115.340 → 975.521 (-12.5%) | -34.0% to +1.4% |
| External stop request to receipt | 368.867 → 340.137 (-7.8%) | 1117.321 → 976.734 (-12.6%) | -34.0% to +1.3% |
| Start to initial panel visibility check | 4.046 → 1.734 (-57.1%) | 7.986 → 4.388 (-45.1%) | — |
| Reply to key post | 5.071 → 4.437 (-12.5%) | 11.412 → 9.218 (-19.2%) | — |
| Key post to display | 4.894 → 5.262 (+7.5%) | 15.407 → 14.685 (-4.7%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 294.016 → 262.840 (-10.6%) | 723.624 → 535.901 (-25.9%) | 27.818 → 17.096 (-38.5%) | 58.134 → 22.032 (-62.1%) | 321.834 → 279.610 (-13.1%) | 771.407 → 557.172 (-27.8%) |
| 2.922 | 52 | 325.597 → 305.913 (-6.0%) | 957.431 → 668.660 (-30.2%) | 27.687 → 19.028 (-31.3%) | 61.966 → 31.699 (-48.8%) | 350.796 → 325.324 (-7.3%) | 1028.869 → 698.822 (-32.1%) |
| 6.544 | 14 | 410.422 → 546.355 (+33.1%) | 1184.322 → 1074.325 (-9.3%) | 29.753 → 20.432 (-31.3%) | 65.962 → 52.337 (-20.7%) | 439.134 → 567.882 (+29.3%) | 1250.284 → 1115.707 (-10.8%) |
| 18.927 | 8 | 958.665 → 832.054 (-13.2%) | 1173.796 → 1413.395 (+20.4%) | 48.989 → 34.393 (-29.8%) | 77.820 → 44.338 (-43.0%) | 994.060 → 866.667 (-12.8%) | 1251.616 → 1457.733 (+16.5%) |

## Measurement 1
Mini popup with confirmation.

main `6090f82c45e5` then candidate `db44d0ec6a4c`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 35.803 → 13.294 (-62.9%) | 3.58030 | 0.00000 | Missed |
| Active CPU ms/min | 8847.379 → 8254.782 (-6.7%) | 2949.12649 | 7279.91132 | Missed |
| Resident MiB | 1388.828 → 1376.141 (-0.9%) | 154.31424 | 1332.18750 | Missed |
| Physical footprint MiB | 38.912 → 27.209 (-30.1%) | 19.45603 | 15.73822 | Missed |
| Application footprint MiB | 13.330 → 11.470 (-14.0%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.283 → 11.486 (-13.5%) | 19.07349 | — | Met |
| Application RSS MiB | 53.281 → 43.953 (-17.5%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.234 → 43.969 (-17.4%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 360.992 → 388.083 (+7.5%) | 180.49600 | 364.19200 | Missed |
| Cold visible p95 ms | 892.963 → 569.149 (-36.3%) | 446.48150 | 545.29200 | Missed |
| Warm visible p50 ms | 345.463 → 326.667 (-5.4%) | 172.73150 | 311.61400 | Missed |
| Warm visible p95 ms | 1051.876 → 1054.938 (+0.3%) | 525.93800 | 1002.60200 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.132 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.917 / 7.667 µs over 16 samples. Median at 10 µs requested work 10.458 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 34.760 → 13.294 (-61.8%) | 1.04342 → 0.00000 (-100.0%) | 35.803 → 13.294 (-62.9%) |
| 600 s after visible delivery · Interrupt wakes | 26.000 → 10.000 (-61.5%) | 1.00000 → 0.00000 (-100.0%) | 27.000 → 10.000 (-63.0%) |
| 600 s after visible delivery · Package wakes | 13.000 → 5.000 (-61.5%) | 0.000 → 0.000 (—) | 13.000 → 5.000 (-61.5%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.330 → 11.470 (-14.0%) | 25.582 → 15.738 (-38.5%) | 38.912 → 27.209 (-30.1%) |
| 600 s after visible delivery · RSS MiB | 53.281 → 43.953 (-17.5%) | 1335.547 → 1332.188 (-0.3%) | 1388.828 → 1376.141 (-0.9%) |
| 600 s after visible delivery · Disk read MiB | 0.00781 → 0.02344 (+200.1%) | 0.000 → 0.000 (—) | 0.00781 → 0.02344 (+200.1%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 12.917 → 5.057 (-60.8%) | 1.04342 → 0.00000 (-100.0%) | 13.960 → 5.057 (-63.8%) |
| 600 s shared idle · Interrupt wakes | 22.000 → 5.000 (-77.3%) | 1.00000 → 0.00000 (-100.0%) | 23.000 → 5.000 (-78.3%) |
| 600 s shared idle · Package wakes | 12.000 → 2.000 (-83.3%) | 0.000 → 0.000 (—) | 12.000 → 2.000 (-83.3%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.330 → 11.470 (-14.0%) | 25.582 → 15.738 (-38.5%) | 38.912 → 27.209 (-30.1%) |
| 600 s shared idle · RSS MiB | 53.281 → 43.953 (-17.5%) | 1335.547 → 1332.188 (-0.3%) | 1388.828 → 1376.141 (-0.9%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.02344 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.02344 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 1.10446 → 0.50925 (-53.9%) | Exited | 1.10446 → 0.50925 (-53.9%) |
| 60 s unloaded · Interrupt wakes | 3.000 → 4.000 (+33.3%) | Exited | 3.000 → 4.000 (+33.3%) |
| 60 s unloaded · Package wakes | 1.000 → 1.000 (+0.0%) | Exited | 1.000 → 1.000 (+0.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.283 → 11.486 (-13.5%) | Exited | 13.283 → 11.486 (-13.5%) |
| 60 s unloaded · RSS MiB | 53.234 → 43.969 (-17.4%) | Exited | 53.234 → 43.969 (-17.4%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1268.689 → 974.871 (-23.2%) | 7578.691 → 7279.911 (-3.9%) | 8847.379 → 8254.782 (-6.7%) |
| Per input minute · Interrupt wakes | 876.785 → 861.491 (-1.7%) | 13.626 → 14.182 (+4.1%) | 890.411 → 875.673 (-1.7%) |
| Per input minute · Package wakes | 405.162 → 411.280 (+1.5%) | 4.449 → 6.952 (+56.2%) | 409.611 → 418.232 (+2.1%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.471 → 11.673 (-13.3%) | 25.645 → 15.738 (-38.6%) | 39.115 → 27.412 (-29.9%) |
| Per input minute · RSS MiB | 53.406 → 44.078 (-17.5%) | 1335.625 → 1332.188 (-0.3%) | 1389.031 → 1376.266 (-0.9%) |
| Per input minute · Disk read MiB | 0.44210 → 0.84945 (+92.1%) | 1.273 → 1.746 (+37.1%) | 1.715 → 2.595 (+51.3%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.502 → 12.814 (-17.3%) | 145.363 → 123.973 (-14.7%) | 158.771 → 135.662 (-14.6%) |
| RSS | — | — | 1391.156 → 1379.516 (-0.8%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.204 → 2.173 (-1.4%) | 11.000 → 11.047 (+0.4%) |
| Model loaded | 33.720 → 11.845 (-64.9%) | 70.094 → 41.922 (-40.2%) |
| After all inputs | 50.988 → 18.691 (-63.3%) | 1359.656 → 1332.812 (-2.0%) |
| Model load increment | 31.516 → 9.672 (-69.3%) | 59.094 → 30.875 (-47.8%) |
| Model and inference increment | 48.784 → 16.518 (-66.1%) | 1348.656 → 1321.766 (-2.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 1353.389 → 247.675 (-81.7%) | 63.364 → 22.480 (-64.5%) | 1416.752 → 270.155 (-80.9%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2521.393 → 1928.790 (-23.5%) | 15066.380 → 12828.358 (-14.9%) | 17587.772 → 14757.149 (-16.1%) | 1020.718 → 1037.128 (+1.6%) | 485.744 → 557.949 (+14.9%) |
| short | 1630.568 → 1202.853 (-26.2%) | 8716.184 → 8359.886 (-4.1%) | 10346.752 → 9562.738 (-7.6%) | 905.128 → 900.389 (-0.5%) | 445.456 → 452.564 (+1.6%) |
| medium | 1009.623 → 775.294 (-23.2%) | 6197.411 → 6477.873 (+4.5%) | 7207.033 → 7253.167 (+0.6%) | 851.323 → 805.482 (-5.4%) | 353.626 → 347.078 (-1.9%) |
| long | 737.600 → 617.735 (-16.3%) | 5457.669 → 5332.883 (-2.3%) | 6195.269 → 5950.617 (-3.9%) | 797.295 → 798.880 (+0.2%) | 359.020 → 365.361 (+1.8%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.971 → 11.306 (-19.1%) | 33.473 → 15.746 (-53.0%) | 50.688 → 43.750 (-13.7%) | 1263.359 → 1262.742 (-0.0%) |
| 11–20 | 13.189 → 11.338 (-14.0%) | 33.301 → 17.262 (-48.2%) | 53.039 → 43.797 (-17.4%) | 1329.938 → 1329.617 (-0.0%) |
| 21–30 | 13.236 → 11.431 (-13.6%) | 37.121 → 14.769 (-60.2%) | 53.109 → 43.883 (-17.4%) | 1333.766 → 1331.008 (-0.2%) |
| 31–40 | 13.361 → 11.564 (-13.5%) | 38.145 → 15.301 (-59.9%) | 53.266 → 44.000 (-17.4%) | 1334.789 → 1331.727 (-0.2%) |
| 41–50 | 13.400 → 11.611 (-13.4%) | 25.027 → 15.527 (-38.0%) | 53.359 → 44.078 (-17.4%) | 1334.992 → 1331.945 (-0.2%) |

## Measurement 2
Mini popup with confirmation.

candidate `db44d0ec6a4c` then main `6090f82c45e5`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 29.769 → 16.193 (-45.6%) | 2.97691 | 0.51500 | Missed |
| Active CPU ms/min | 9883.793 → 8819.320 (-10.8%) | 3294.59753 | 7845.57841 | Missed |
| Resident MiB | 1386.734 → 1376.766 (-0.7%) | 154.08160 | 1332.96875 | Missed |
| Physical footprint MiB | 36.271 → 27.802 (-23.3%) | 18.13575 | 16.50385 | Missed |
| Application footprint MiB | 13.393 → 11.298 (-15.6%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.377 → 11.330 (-15.3%) | 19.07349 | — | Met |
| Application RSS MiB | 53.328 → 43.797 (-17.9%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.312 → 43.828 (-17.8%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 575.082 → 779.496 (+35.5%) | 287.54100 | 746.59400 | Missed |
| Cold visible p95 ms | 1394.332 → 1141.641 (-18.1%) | 697.16600 | 1068.75400 | Missed |
| Warm visible p50 ms | 422.067 → 359.901 (-14.7%) | 211.03350 | 331.21300 | Missed |
| Warm visible p95 ms | 1147.505 → 932.772 (-18.7%) | 573.75250 | 889.99600 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.100 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.708 / 2.188 / 11.625 µs over 16 samples. Median at 10 µs requested work 11.229 µs. Process clock 100.000 ms vs task counter 100.002 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 29.221 → 15.678 (-46.3%) | 0.54779 → 0.51500 (-6.0%) | 29.769 → 16.193 (-45.6%) |
| 600 s after visible delivery · Interrupt wakes | 31.000 → 10.000 (-67.7%) | 1.000 → 1.000 (+0.0%) | 32.000 → 11.000 (-65.6%) |
| 600 s after visible delivery · Package wakes | 22.000 → 7.000 (-68.2%) | 1.00000 → 0.00000 (-100.0%) | 23.000 → 7.000 (-69.6%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.393 → 11.298 (-15.6%) | 22.879 → 16.504 (-27.9%) | 36.271 → 27.802 (-23.3%) |
| 600 s after visible delivery · RSS MiB | 53.328 → 43.797 (-17.9%) | 1333.406 → 1332.969 (-0.0%) | 1386.734 → 1376.766 (-0.7%) |
| 600 s after visible delivery · Disk read MiB | 0.00000 → 0.03125 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.03125 (—) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 14.749 → 7.492 (-49.2%) | 0.00000 → 0.51500 (—) | 14.749 → 8.007 (-45.7%) |
| 600 s shared idle · Interrupt wakes | 25.000 → 6.000 (-76.0%) | 0.00000 → 1.00000 (—) | 25.000 → 7.000 (-72.0%) |
| 600 s shared idle · Package wakes | 17.000 → 4.000 (-76.5%) | 0.000 → 0.000 (—) | 17.000 → 4.000 (-76.5%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.393 → 11.298 (-15.6%) | 22.879 → 16.504 (-27.9%) | 36.271 → 27.802 (-23.3%) |
| 600 s shared idle · RSS MiB | 53.328 → 43.797 (-17.9%) | 1333.406 → 1332.969 (-0.0%) | 1386.734 → 1376.766 (-0.7%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.03125 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.03125 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 5.64775 → 0.76133 (-86.5%) | Exited | 5.64775 → 0.76133 (-86.5%) |
| 60 s unloaded · Interrupt wakes | 6.000 → 2.000 (-66.7%) | Exited | 6.000 → 2.000 (-66.7%) |
| 60 s unloaded · Package wakes | 3.00000 → 0.00000 (-100.0%) | Exited | 3.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.377 → 11.330 (-15.3%) | Exited | 13.377 → 11.330 (-15.3%) |
| 60 s unloaded · RSS MiB | 53.312 → 43.828 (-17.8%) | Exited | 53.312 → 43.828 (-17.8%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1272.181 → 973.742 (-23.5%) | 8611.612 → 7845.578 (-8.9%) | 9883.793 → 8819.320 (-10.8%) |
| Per input minute · Interrupt wakes | 882.347 → 865.384 (-1.9%) | 14.738 → 12.792 (-13.2%) | 897.085 → 878.176 (-2.1%) |
| Per input minute · Package wakes | 397.654 → 424.628 (+6.8%) | 7.230 → 5.562 (-23.1%) | 404.884 → 430.189 (+6.3%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.486 → 11.517 (-14.6%) | 39.363 → 16.535 (-58.0%) | 52.850 → 28.052 (-46.9%) |
| Per input minute · RSS MiB | 53.469 → 43.969 (-17.8%) | 1333.406 → 1333.000 (-0.0%) | 1386.875 → 1376.969 (-0.7%) |
| Per input minute · Disk read MiB | 0.34543 → 0.23789 (-31.1%) | 0.00000 → 0.00109 (—) | 0.34543 → 0.23898 (-30.8%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.924 → 12.658 (-20.5%) | 146.223 → 124.332 (-15.0%) | 159.662 → 136.990 (-14.2%) |
| RSS | — | — | 1389.047 → 1380.219 (-0.6%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.157 → 2.204 (+2.2%) | 10.938 → 11.078 (+1.3%) |
| Model loaded | 28.470 → 11.845 (-58.4%) | 42.188 → 41.906 (-0.7%) |
| After all inputs | 46.285 → 19.769 (-57.3%) | 1332.328 → 1332.188 (-0.0%) |
| Model load increment | 26.313 → 9.641 (-63.4%) | 31.250 → 30.828 (-1.3%) |
| Model and inference increment | 44.128 → 17.565 (-60.2%) | 1321.391 → 1321.109 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 250.715 → 886.236 (+253.5%) | 33.831 → 34.419 (+1.7%) | 284.546 → 920.655 (+223.6%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2559.833 → 1866.079 (-27.1%) | 16407.284 → 16207.816 (-1.2%) | 18967.117 → 18073.895 (-4.7%) | 1056.821 → 1004.308 (-5.0%) | 433.231 → 557.949 (+28.8%) |
| short | 1628.044 → 1283.743 (-21.1%) | 10581.508 → 8908.061 (-15.8%) | 12209.552 → 10191.804 (-16.5%) | 903.549 → 904.339 (+0.1%) | 396.487 → 539.444 (+36.1%) |
| medium | 1024.405 → 725.701 (-29.2%) | 5015.673 → 5458.372 (+8.8%) | 6040.077 → 6184.073 (+2.4%) | 821.199 → 834.296 (+1.6%) | 398.157 → 357.556 (-10.2%) |
| long | 730.312 → 577.090 (-21.0%) | 6917.956 → 6195.393 (-10.4%) | 7648.268 → 6772.484 (-11.5%) | 798.880 → 795.710 (-0.4%) | 374.079 → 309.090 (-17.4%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 13.893 → 11.252 (-19.0%) | 34.957 → 15.730 (-55.0%) | 50.750 → 43.703 (-13.9%) | 1263.352 → 1262.734 (-0.0%) |
| 11–20 | 13.174 → 11.291 (-14.3%) | 35.863 → 17.129 (-52.2%) | 53.148 → 43.766 (-17.7%) | 1329.891 → 1329.547 (-0.0%) |
| 21–30 | 13.252 → 11.306 (-14.7%) | 36.332 → 14.691 (-59.6%) | 53.234 → 43.781 (-17.8%) | 1330.336 → 1329.992 (-0.0%) |
| 31–40 | 13.361 → 11.392 (-14.7%) | 38.949 → 15.160 (-61.1%) | 53.336 → 43.867 (-17.8%) | 1332.969 → 1330.711 (-0.2%) |
| 41–50 | 13.432 → 11.470 (-14.6%) | 39.137 → 15.379 (-60.7%) | 53.398 → 43.953 (-17.7%) | 1333.156 → 1330.922 (-0.2%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 313.416 → 248.527 (-20.7%) | 575.477 → 615.125 (+6.9%) | 887.866 → 846.960 (-4.6%) |
| CPU ms | p95 | 365.937 → 330.790 (-9.6%) | 1093.295 → 748.036 (-31.6%) | 1459.232 → 1027.534 (-29.6%) |
| Interrupt wakes | p50 | 410.000 → 414.500 (+1.1%) | 2.000 → 2.000 (+0.0%) | 412.000 → 416.500 (+1.1%) |
| Interrupt wakes | p95 | 498.000 → 539.000 (+8.2%) | 3.000 → 2.000 (-33.3%) | 500.000 → 541.000 (+8.2%) |
| Package wakes | p50 | 251.500 → 245.000 (-2.6%) | 2.000 → 2.000 (+0.0%) | 252.500 → 247.000 (-2.2%) |
| Package wakes | p95 | 305.000 → 298.000 (-2.3%) | 2.000 → 2.000 (+0.0%) | 307.000 → 300.000 (-2.3%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.541 → 11.345 (-16.2%) | 32.738 → 14.566 (-55.5%) | 46.271 → 25.912 (-44.0%) |
| Physical footprint MiB | p95 | 13.596 → 11.408 (-16.1%) | 32.769 → 14.613 (-55.4%) | 46.318 → 25.990 (-43.9%) |
| Lifetime peak MiB | p50 | 13.611 → 11.548 (-15.2%) | 85.769 → 67.910 (-20.8%) | 99.365 → 79.451 (-20.0%) |
| Lifetime peak MiB | p95 | 13.674 → 11.627 (-15.0%) | 85.801 → 67.941 (-20.8%) | 99.428 → 79.537 (-20.0%) |
| RSS MiB | p50 | 49.711 → 43.688 (-12.1%) | 1260.594 → 1260.062 (-0.0%) | 1310.297 → 1303.758 (-0.5%) |
| RSS MiB | p95 | 49.766 → 43.750 (-12.1%) | 1260.609 → 1260.094 (-0.0%) | 1310.344 → 1303.812 (-0.5%) |
| Disk read MiB | p50 | 0.00000 → 0.00200 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.00200 (—) |
| Disk read MiB | p95 | 0.33200 → 0.38300 (+15.4%) | 0.53500 → 0.50800 (-5.0%) | 0.86700 → 0.89100 (+2.8%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 2.542 → 1.343 (-47.2%) | 1.04342 → 0.00000 (-100.0%) | 3.585 → 1.343 (-62.5%) |
| 30 s | 3.809 → 1.343 (-64.7%) | 1.04342 → 0.00000 (-100.0%) | 4.853 → 1.343 (-72.3%) |
| 60 s | 3.809 → 1.343 (-64.7%) | 1.04342 → 0.00000 (-100.0%) | 4.853 → 1.343 (-72.3%) |
| 120 s | 5.599 → 1.343 (-76.0%) | 1.04342 → 0.00000 (-100.0%) | 6.642 → 1.343 (-79.8%) |
| 300 s | 10.708 → 2.003 (-81.3%) | 1.04342 → 0.00000 (-100.0%) | 11.751 → 2.003 (-83.0%) |
| 600 s | 12.917 → 5.057 (-60.8%) | 1.04342 → 0.00000 (-100.0%) | 13.960 → 5.057 (-63.8%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4399.8955 | 4205 | 2605 | 20.25208 | 22.06458 | 92.3125 |

The individual post-delivery windows were 600.045 s and 600.117 s. Unloaded time was 60.048 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 394.283 → 344.260 (-12.7%) | 770.438 → 1070.782 (+39.0%) | 1163.838 → 1447.928 (+24.4%) |
| CPU ms | p95 | 525.969 → 490.785 (-6.7%) | 1584.134 → 1438.644 (-9.2%) | 2110.103 → 1929.429 (-8.6%) |
| Interrupt wakes | p50 | 441.500 → 462.500 (+4.8%) | 2.000 → 2.000 (+0.0%) | 443.500 → 464.500 (+4.7%) |
| Interrupt wakes | p95 | 534.000 → 538.000 (+0.7%) | 2.000 → 2.000 (+0.0%) | 536.000 → 540.000 (+0.7%) |
| Package wakes | p50 | 275.500 → 241.000 (-12.5%) | 2.000 → 2.000 (+0.0%) | 277.000 → 242.000 (-12.6%) |
| Package wakes | p95 | 307.000 → 302.000 (-1.6%) | 2.000 → 2.000 (+0.0%) | 309.000 → 304.000 (-1.6%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.564 → 11.322 (-16.5%) | 32.723 → 14.566 (-55.5%) | 46.295 → 25.896 (-44.1%) |
| Physical footprint MiB | p95 | 13.596 → 11.377 (-16.3%) | 32.754 → 14.613 (-55.4%) | 46.349 → 25.958 (-44.0%) |
| Lifetime peak MiB | p50 | 13.643 → 11.517 (-15.6%) | 85.769 → 67.926 (-20.8%) | 99.389 → 79.443 (-20.1%) |
| Lifetime peak MiB | p95 | 13.674 → 11.611 (-15.1%) | 85.785 → 67.941 (-20.8%) | 99.490 → 79.521 (-20.1%) |
| RSS MiB | p50 | 49.734 → 43.672 (-12.2%) | 1260.594 → 1260.070 (-0.0%) | 1310.328 → 1303.742 (-0.5%) |
| RSS MiB | p95 | 49.797 → 43.719 (-12.2%) | 1260.609 → 1260.094 (-0.0%) | 1310.406 → 1303.797 (-0.5%) |
| Disk read MiB | p50 | 0.00400 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00400 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.11300 → 0.18800 (+66.4%) | 0.53900 → 0.00000 (-100.0%) | 0.63700 → 0.44500 (-30.1%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.43612 → 0.30225 (-30.7%) | 0.00000 → 0.51500 (—) | 0.43612 → 0.81725 (+87.4%) |
| 30 s | 1.24425 → 0.30225 (-75.7%) | 0.00000 → 0.51500 (—) | 1.24425 → 0.81725 (-34.3%) |
| 60 s | 1.82858 → 0.30225 (-83.5%) | 0.00000 → 0.51500 (—) | 1.82858 → 0.81725 (-55.3%) |
| 120 s | 4.57367 → 0.30225 (-93.4%) | 0.00000 → 0.51500 (—) | 4.57367 → 0.81725 (-82.1%) |
| 300 s | 9.467 → 1.366 (-85.6%) | 0.00000 → 0.51500 (—) | 9.467 → 1.881 (-80.1%) |
| 600 s | 14.749 → 7.492 (-49.2%) | 0.00000 → 0.51500 (—) | 14.749 → 8.007 (-45.7%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4763.86679 | 4454 | 2707 | 20.23639 | 21.58014 | 91.875 |

The individual post-delivery windows were 600.053 s and 600.088 s. Unloaded time was 60.004 s. The unloaded sleeping process used 0.00000 ms CPU.
