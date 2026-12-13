# main Standard → candidate Diagnostics

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) · **success** · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Measurement validation passed. The control workflow graded measurement validity only. I reapplied the final numerical budget to these observations offline. The numerical gate rejected 22 of 24 checks. Use `--rows 150907699861` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../control-checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 395.776 → 381.778 (-3.5%) | 1095.413 → 1202.748 (+9.8%) | -18.9% to +47.2% |
| Other transcription service | 3.897 → 1.206 (-69.0%) | 7.040 → 3.346 (-52.5%) | — |
| Remaining app and observer | 27.155 → 20.128 (-25.9%) | 80.462 → 53.741 (-33.2%) | — |
| Outside inference | 30.764 → 21.253 (-30.9%) | 87.502 → 56.195 (-35.8%) | -80.3% to +0.3% |
| Stop to visible text | 424.903 → 405.698 (-4.5%) | 1167.656 → 1258.610 (+7.8%) | -18.6% to +30.4% |
| External stop request to receipt | 425.753 → 406.386 (-4.5%) | 1170.543 → 1260.210 (+7.7%) | -18.7% to +30.5% |
| Start to initial panel visibility check | 3.811 → 5.725 (+50.2%) | 7.294 → 12.567 (+72.3%) | — |
| Reply to key post | 9.283 → 6.906 (-25.6%) | 25.896 → 19.855 (-23.3%) | — |
| Key post to display | 6.616 → 7.383 (+11.6%) | 18.091 → 23.313 (+28.9%) | — |
| Launch to ready | 214.460 → 188.280 (-12.2%) | 492.689 → 354.897 (-28.0%) | -43.5% to -5.9% |
| Launch through first delivery | 3850.428 → 3785.562 (-1.7%) | 4768.359 → 4887.385 (+2.5%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 481.496 → 539.086 (+12.0%) | 1428.668 → 1329.267 (-7.0%) | -27.5% to +6.1% |
| Other transcription service | 8.184 → 3.922 (-52.1%) | 17.942 → 9.472 (-47.2%) | — |
| Remaining app and observer | 27.372 → 21.105 (-22.9%) | 68.176 → 57.126 (-16.2%) | — |
| Outside inference | 35.564 → 26.113 (-26.6%) | 89.543 → 67.365 (-24.8%) | -51.8% to -4.2% |
| Stop to visible text | 506.933 → 565.592 (+11.6%) | 1511.955 → 1385.231 (-8.4%) | -27.9% to +6.0% |
| External stop request to receipt | 508.801 → 566.737 (+11.4%) | 1514.487 → 1386.993 (-8.4%) | -28.2% to +6.0% |
| Start to initial panel visibility check | 4.442 → 1.838 (-58.6%) | 7.784 → 4.654 (-40.2%) | — |
| Reply to key post | 6.923 → 6.555 (-5.3%) | 23.596 → 13.752 (-41.7%) | — |
| Key post to display | 7.798 → 8.035 (+3.0%) | 28.368 → 29.151 (+2.8%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 337.857 → 281.918 (-16.6%) | 1212.502 → 691.991 (-42.9%) | 28.465 → 17.761 (-37.6%) | 57.454 → 39.515 (-31.2%) | 366.321 → 298.624 (-18.5%) | 1269.956 → 722.485 (-43.1%) |
| 2.922 | 52 | 481.496 → 536.005 (+11.3%) | 1351.843 → 1352.345 (+0.0%) | 34.571 → 27.829 (-19.5%) | 82.638 → 70.267 (-15.0%) | 506.933 → 565.592 (+11.6%) | 1417.503 → 1419.709 (+0.2%) |
| 6.544 | 14 | 677.643 → 913.410 (+34.8%) | 1751.533 → 1329.267 (-24.1%) | 43.710 → 36.709 (-16.0%) | 103.519 → 67.337 (-35.0%) | 720.413 → 948.306 (+31.6%) | 1852.849 → 1385.231 (-25.2%) |
| 18.927 | 8 | 1343.090 → 1156.301 (-13.9%) | 1922.845 → 2578.229 (+34.1%) | 46.247 → 39.623 (-14.3%) | 120.152 → 91.400 (-23.9%) | 1380.281 → 1195.923 (-13.4%) | 2006.823 → 2669.629 (+33.0%) |

## Measurement 1
Mini popup with confirmation.

main `6090f82c45e5` then candidate `c74c77011845`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 43.637 → 28.875 (-33.8%) | 4.36365 | 0.13596 | Missed |
| Active CPU ms/min | 9249.282 → 9315.487 (+0.7%) | 3083.09390 | 8431.40760 | Missed |
| Resident MiB | 1388.484 → 1374.969 (-1.0%) | 154.27604 | 1331.04688 | Missed |
| Physical footprint MiB | 42.834 → 26.568 (-38.0%) | 21.41702 | 15.09760 | Missed |
| Application footprint MiB | 13.471 → 11.470 (-14.8%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.471 → 11.517 (-14.5%) | 19.07349 | — | Met |
| Application RSS MiB | 53.344 → 43.922 (-17.7%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.312 → 43.969 (-17.5%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 509.072 → 453.960 (-10.8%) | 254.53600 | 432.44700 | Missed |
| Cold visible p95 ms | 1472.989 → 1462.410 (-0.7%) | 736.49450 | 1383.56900 | Missed |
| Warm visible p50 ms | 352.382 → 341.895 (-3.0%) | 176.19100 | 324.63200 | Missed |
| Warm visible p95 ms | 1312.399 → 1180.572 (-10.0%) | 656.19950 | 1134.23500 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.138 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.708 / 8.208 µs over 16 samples. Median at 10 µs requested work 10.292 µs. Process clock 100.000 ms vs task counter 100.001 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 43.328 → 28.739 (-33.7%) | 0.30846 → 0.13596 (-55.9%) | 43.637 → 28.875 (-33.8%) |
| 600 s after visible delivery · Interrupt wakes | 30.000 → 13.000 (-56.7%) | 1.000 → 1.000 (+0.0%) | 31.000 → 14.000 (-54.8%) |
| 600 s after visible delivery · Package wakes | 17.000 → 5.000 (-70.6%) | 0.00000 → 1.00000 (—) | 17.000 → 6.000 (-64.7%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.471 → 11.470 (-14.8%) | 29.363 → 15.098 (-48.6%) | 42.834 → 26.568 (-38.0%) |
| 600 s after visible delivery · RSS MiB | 53.344 → 43.922 (-17.7%) | 1335.141 → 1331.047 (-0.3%) | 1388.484 → 1374.969 (-1.0%) |
| 600 s after visible delivery · Disk read MiB | 0.00781 → 0.01953 (+150.1%) | 0.000 → 0.000 (—) | 0.00781 → 0.01953 (+150.1%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 26.871 → 17.340 (-35.5%) | 0.30846 → 0.00000 (-100.0%) | 27.179 → 17.340 (-36.2%) |
| 600 s shared idle · Interrupt wakes | 25.000 → 8.000 (-68.0%) | 1.00000 → 0.00000 (-100.0%) | 26.000 → 8.000 (-69.2%) |
| 600 s shared idle · Package wakes | 14.000 → 2.000 (-85.7%) | 0.000 → 0.000 (—) | 14.000 → 2.000 (-85.7%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.471 → 11.470 (-14.8%) | 29.363 → 15.098 (-48.6%) | 42.834 → 26.568 (-38.0%) |
| 600 s shared idle · RSS MiB | 53.344 → 43.922 (-17.7%) | 1335.141 → 1331.047 (-0.3%) | 1388.484 → 1374.969 (-1.0%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.01953 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.01953 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 0.72138 → 0.32012 (-55.6%) | Exited | 0.72138 → 0.32012 (-55.6%) |
| 60 s unloaded · Interrupt wakes | 4.000 → 3.000 (-25.0%) | Exited | 4.000 → 3.000 (-25.0%) |
| 60 s unloaded · Package wakes | 4.000 → 2.000 (-50.0%) | Exited | 4.000 → 2.000 (-50.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.471 → 11.517 (-14.5%) | Exited | 13.471 → 11.517 (-14.5%) |
| 60 s unloaded · RSS MiB | 53.312 → 43.969 (-17.5%) | Exited | 53.312 → 43.969 (-17.5%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1184.661 → 884.080 (-25.4%) | 8064.621 → 8431.408 (+4.5%) | 9249.282 → 9315.487 (+0.7%) |
| Per input minute · Interrupt wakes | 876.229 → 893.748 (+2.0%) | 15.294 → 15.016 (-1.8%) | 891.524 → 908.765 (+1.9%) |
| Per input minute · Package wakes | 431.024 → 472.457 (+9.6%) | 6.674 → 8.342 (+25.0%) | 437.698 → 480.800 (+9.8%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.533 → 11.705 (-13.5%) | 29.410 → 15.098 (-48.7%) | 42.943 → 26.802 (-37.6%) |
| Per input minute · RSS MiB | 53.453 → 44.109 (-17.5%) | 1335.188 → 1331.047 (-0.3%) | 1388.641 → 1375.156 (-1.0%) |
| Per input minute · Disk read MiB | 0.67565 → 0.96024 (+42.1%) | 1.250 → 1.179 (-5.7%) | 1.926 → 2.139 (+11.1%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.486 → 12.814 (-17.3%) | 152.285 → 123.457 (-18.9%) | 165.928 → 135.255 (-18.5%) |
| RSS | — | — | 1390.719 → 1378.047 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.111 → 2.173 (+3.0%) | 10.891 → 11.109 (+2.0%) |
| Model loaded | 32.127 → 11.345 (-64.7%) | 68.453 → 41.969 (-38.7%) |
| After all inputs | 49.379 → 18.363 (-62.8%) | 1358.031 → 1331.984 (-1.9%) |
| Model load increment | 30.016 → 9.172 (-69.4%) | 57.562 → 30.859 (-46.4%) |
| Model and inference increment | 47.269 → 16.190 (-65.7%) | 1347.141 → 1320.875 (-1.9%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 825.757 → 227.951 (-72.4%) | 39.453 → 19.574 (-50.4%) | 865.210 → 247.524 (-71.4%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2214.929 → 1601.299 (-27.7%) | 12089.553 → 13945.094 (+15.3%) | 14304.481 → 15546.394 (+8.7%) | 974.769 → 1014.154 (+4.0%) | 577.641 → 505.436 (-12.5%) |
| short | 1572.638 → 1087.546 (-30.8%) | 10425.229 → 10258.794 (-1.6%) | 11997.867 → 11346.340 (-5.4%) | 908.288 → 901.179 (-0.8%) | 503.112 → 455.723 (-9.4%) |
| medium | 974.349 → 748.842 (-23.1%) | 5986.145 → 5855.680 (-2.2%) | 6960.493 → 6604.522 (-5.1%) | 843.464 → 843.464 (+0.0%) | 368.033 → 455.785 (+23.8%) |
| long | 655.569 → 559.025 (-14.7%) | 5974.197 → 6815.129 (+14.1%) | 6629.767 → 7374.155 (+11.2%) | 813.146 → 796.502 (-2.0%) | 341.585 → 411.328 (+20.4%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.283 → 11.400 (-20.2%) | 34.965 → 15.308 (-56.2%) | 50.531 → 43.805 (-13.3%) | 1263.328 → 1262.852 (-0.0%) |
| 11–20 | 13.947 → 11.455 (-17.9%) | 43.895 → 16.707 (-61.9%) | 53.000 → 43.891 (-17.2%) | 1329.930 → 1329.578 (-0.0%) |
| 21–30 | 13.611 → 11.502 (-15.5%) | 45.020 → 14.926 (-66.8%) | 53.156 → 43.930 (-17.4%) | 1331.055 → 1330.688 (-0.0%) |
| 31–40 | 13.346 → 11.580 (-13.2%) | 45.020 → 14.746 (-67.2%) | 53.258 → 44.016 (-17.4%) | 1331.062 → 1330.680 (-0.0%) |
| 41–50 | 13.494 → 11.658 (-13.6%) | 45.035 → 14.926 (-66.9%) | 53.406 → 44.070 (-17.5%) | 1331.258 → 1330.867 (-0.0%) |

## Measurement 2
Mini popup with confirmation.

candidate `c74c77011845` then main `6090f82c45e5`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 31.648 → 21.187 (-33.1%) | 3.16483 | 0.18196 | Missed |
| Active CPU ms/min | 16505.314 → 15282.645 (-7.4%) | 5501.77141 | 14104.98668 | Missed |
| Resident MiB | 1388.703 → 1375.062 (-1.0%) | 154.30035 | 1331.07812 | Missed |
| Physical footprint MiB | 38.600 → 26.552 (-31.2%) | 19.29980 | 14.97260 | Missed |
| Application footprint MiB | 13.346 → 11.580 (-13.2%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.361 → 11.627 (-13.0%) | 19.07349 | — | Met |
| Application RSS MiB | 53.203 → 43.984 (-17.3%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.188 → 44.031 (-17.2%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 385.611 → 337.759 (-12.4%) | 192.80550 | 315.88700 | Missed |
| Cold visible p95 ms | 1056.504 → 1251.821 (+18.5%) | 528.25200 | 1179.39500 | Missed |
| Warm visible p50 ms | 1036.713 → 942.875 (-9.1%) | 518.35650 | 912.56700 | Missed |
| Warm visible p95 ms | 1929.225 → 1620.881 (-16.0%) | 964.61250 | 1550.61500 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.151 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.708 / 0.917 / 10.708 µs over 16 samples. Median at 10 µs requested work 10.583 µs. Process clock 100.019 ms vs task counter 100.027 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 30.520 → 21.005 (-31.2%) | 1.12883 → 0.18196 (-83.9%) | 31.648 → 21.187 (-33.1%) |
| 600 s after visible delivery · Interrupt wakes | 29.000 → 11.000 (-62.1%) | 1.000 → 1.000 (+0.0%) | 30.000 → 12.000 (-60.0%) |
| 600 s after visible delivery · Package wakes | 16.000 → 7.000 (-56.2%) | 1.00000 → 0.00000 (-100.0%) | 17.000 → 7.000 (-58.8%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.346 → 11.580 (-13.2%) | 25.254 → 14.973 (-40.7%) | 38.600 → 26.552 (-31.2%) |
| 600 s after visible delivery · RSS MiB | 53.203 → 43.984 (-17.3%) | 1335.500 → 1331.078 (-0.3%) | 1388.703 → 1375.062 (-1.0%) |
| 600 s after visible delivery · Disk read MiB | 0.01172 → 0.04688 (+300.0%) | 0.000 → 0.000 (—) | 0.01172 → 0.04688 (+300.0%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 14.824 → 7.321 (-50.6%) | 0.00000 → 0.18196 (—) | 14.824 → 7.503 (-49.4%) |
| 600 s shared idle · Interrupt wakes | 24.000 → 7.000 (-70.8%) | 0.00000 → 1.00000 (—) | 24.000 → 8.000 (-66.7%) |
| 600 s shared idle · Package wakes | 12.000 → 4.000 (-66.7%) | 0.000 → 0.000 (—) | 12.000 → 4.000 (-66.7%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.346 → 11.580 (-13.2%) | 25.254 → 14.973 (-40.7%) | 38.600 → 26.552 (-31.2%) |
| 600 s shared idle · RSS MiB | 53.203 → 43.984 (-17.3%) | 1335.500 → 1331.078 (-0.3%) | 1388.703 → 1375.062 (-1.0%) |
| 600 s shared idle · Disk read MiB | 0.00000 → 0.04688 (—) | 0.000 → 0.000 (—) | 0.00000 → 0.04688 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 3.26858 → 0.71883 (-78.0%) | Exited | 3.26858 → 0.71883 (-78.0%) |
| 60 s unloaded · Interrupt wakes | 5.000 → 2.000 (-60.0%) | Exited | 5.000 → 2.000 (-60.0%) |
| 60 s unloaded · Package wakes | 1.00000 → 0.00000 (-100.0%) | Exited | 1.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.361 → 11.627 (-13.0%) | Exited | 13.361 → 11.627 (-13.0%) |
| 60 s unloaded · RSS MiB | 53.188 → 44.031 (-17.2%) | Exited | 53.188 → 44.031 (-17.2%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1513.507 → 1177.658 (-22.2%) | 14991.807 → 14104.987 (-5.9%) | 16505.314 → 15282.645 (-7.4%) |
| Per input minute · Interrupt wakes | 873.727 → 866.775 (-0.8%) | 15.851 → 15.572 (-1.8%) | 889.577 → 882.347 (-0.8%) |
| Per input minute · Package wakes | 427.965 → 421.013 (-1.6%) | 5.840 → 4.171 (-28.6%) | 433.804 → 425.184 (-2.0%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.533 → 11.767 (-13.0%) | 38.910 → 15.019 (-61.4%) | 52.443 → 26.787 (-48.9%) |
| Per input minute · RSS MiB | 53.297 → 44.141 (-17.2%) | 1335.500 → 1331.125 (-0.3%) | 1388.797 → 1375.266 (-1.0%) |
| Per input minute · Disk read MiB | 0.82555 → 0.75168 (-8.9%) | 1.452 → 1.385 (-4.6%) | 2.278 → 2.137 (-6.2%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.689 → 12.955 (-17.4%) | 145.832 → 122.582 (-15.9%) | 159.271 → 135.224 (-15.1%) |
| RSS | — | — | 1391.047 → 1378.484 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.095 → 2.157 (+3.0%) | 10.875 → 11.094 (+2.0%) |
| Model loaded | 28.439 → 11.330 (-60.2%) | 42.156 → 41.969 (-0.4%) |
| After all inputs | 48.113 → 19.301 (-59.9%) | 1334.172 → 1332.094 (-0.2%) |
| Model load increment | 26.344 → 9.172 (-65.2%) | 31.281 → 30.875 (-1.3%) |
| Model and inference increment | 46.018 → 17.143 (-62.7%) | 1323.297 → 1321.000 (-0.2%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 512.469 → 1459.862 (+184.9%) | 35.886 → 70.419 (+96.2%) | 548.355 → 1530.281 (+179.1%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 3126.374 → 2165.454 (-30.7%) | 32067.277 → 23291.129 (-27.4%) | 35193.651 → 25456.583 (-27.7%) | 1024.000 → 1004.308 (-1.9%) | 515.282 → 548.103 (+6.4%) |
| short | 1985.662 → 1524.898 (-23.2%) | 19388.087 → 18364.709 (-5.3%) | 21373.749 → 19889.607 (-6.9%) | 901.969 → 901.179 (-0.1%) | 439.927 → 435.188 (-1.1%) |
| medium | 1288.527 → 1037.207 (-19.5%) | 9718.151 → 11460.492 (+17.9%) | 11006.678 → 12497.699 (+13.5%) | 821.199 → 843.464 (+2.7%) | 404.706 → 326.122 (-19.4%) |
| long | 730.427 → 634.146 (-13.2%) | 9623.924 → 9195.981 (-4.4%) | 10354.350 → 9830.128 (-5.1%) | 801.258 → 799.672 (-0.2%) | 391.515 → 422.424 (+7.9%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.400 → 11.486 (-20.2%) | 34.996 → 15.183 (-56.6%) | 50.586 → 43.852 (-13.3%) | 1263.375 → 1262.883 (-0.0%) |
| 11–20 | 13.713 → 11.541 (-15.8%) | 35.332 → 16.582 (-53.1%) | 52.922 → 43.898 (-17.1%) | 1331.891 → 1329.625 (-0.2%) |
| 21–30 | 13.268 → 11.549 (-13.0%) | 37.816 → 14.082 (-62.8%) | 53.062 → 43.938 (-17.2%) | 1334.383 → 1330.023 (-0.3%) |
| 31–40 | 13.346 → 11.689 (-12.4%) | 38.535 → 14.621 (-62.1%) | 53.133 → 44.070 (-17.1%) | 1335.109 → 1330.734 (-0.3%) |
| 41–50 | 13.439 → 11.767 (-12.4%) | 38.762 → 14.824 (-61.8%) | 53.234 → 44.141 (-17.1%) | 1335.320 → 1330.945 (-0.3%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 330.180 → 293.764 (-11.0%) | 695.711 → 701.124 (+0.8%) | 1015.927 → 994.330 (-2.1%) |
| CPU ms | p95 | 540.516 → 419.362 (-22.4%) | 1649.370 → 1742.471 (+5.6%) | 2189.887 → 2265.318 (+3.4%) |
| Interrupt wakes | p50 | 455.000 → 454.500 (-0.1%) | 2.000 → 2.000 (+0.0%) | 457.000 → 456.500 (-0.1%) |
| Interrupt wakes | p95 | 534.000 → 534.000 (+0.0%) | 2.000 → 3.000 (+50.0%) | 536.000 → 536.000 (+0.0%) |
| Package wakes | p50 | 249.000 → 228.500 (-8.2%) | 2.000 → 2.000 (+0.0%) | 250.000 → 230.500 (-7.8%) |
| Package wakes | p95 | 311.000 → 302.000 (-2.9%) | 2.000 → 2.000 (+0.0%) | 313.000 → 304.000 (-2.9%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.416 → 11.509 (-14.2%) | 32.691 → 14.035 (-57.1%) | 46.115 → 25.521 (-44.7%) |
| Physical footprint MiB | p95 | 13.533 → 11.627 (-14.1%) | 32.738 → 14.097 (-56.9%) | 46.224 → 25.662 (-44.5%) |
| Lifetime peak MiB | p50 | 13.502 → 11.689 (-13.4%) | 85.746 → 67.347 (-21.5%) | 99.240 → 79.029 (-20.4%) |
| Lifetime peak MiB | p95 | 13.611 → 11.814 (-13.2%) | 85.785 → 67.394 (-21.4%) | 99.334 → 79.162 (-20.3%) |
| RSS MiB | p50 | 49.500 → 43.836 (-11.4%) | 1260.547 → 1260.125 (-0.0%) | 1310.039 → 1303.969 (-0.5%) |
| RSS MiB | p95 | 49.562 → 43.922 (-11.4%) | 1260.578 → 1260.156 (-0.0%) | 1310.109 → 1304.062 (-0.5%) |
| Disk read MiB | p50 | 0.00600 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00800 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.25000 → 0.32800 (+31.2%) | 0.53100 → 0.50400 (-5.1%) | 0.76600 → 0.83200 (+8.6%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.53350 → 0.11775 (-77.9%) | 0.30846 → 0.00000 (-100.0%) | 0.84196 → 0.11775 (-86.0%) |
| 30 s | 1.73350 → 0.11775 (-93.2%) | 0.30846 → 0.00000 (-100.0%) | 2.04196 → 0.11775 (-94.2%) |
| 60 s | 1.91804 → 0.11775 (-93.9%) | 0.30846 → 0.00000 (-100.0%) | 2.22650 → 0.11775 (-94.7%) |
| 120 s | 3.27038 → 0.11775 (-96.4%) | 0.30846 → 0.00000 (-100.0%) | 3.57884 → 0.11775 (-96.7%) |
| 300 s | 26.408 → 15.440 (-41.5%) | 0.30846 → 0.00000 (-100.0%) | 26.717 → 15.440 (-42.2%) |
| 600 s | 26.871 → 17.340 (-35.5%) | 0.30846 → 0.00000 (-100.0%) | 27.179 → 17.340 (-36.2%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4541.98254 | 4226 | 2646 | 20.29895 | 21.67395 | 91.32812 |

The individual post-delivery windows were 600.060 s and 600.057 s. Unloaded time was 60.026 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 270.241 → 229.775 (-15.0%) | 571.404 → 546.485 (-4.4%) | 842.568 → 782.559 (-7.1%) |
| CPU ms | p95 | 484.091 → 454.404 (-6.1%) | 1377.129 → 1550.761 (+12.6%) | 1859.294 → 2005.165 (+7.8%) |
| Interrupt wakes | p50 | 429.000 → 434.500 (+1.3%) | 2.000 → 2.000 (+0.0%) | 431.000 → 436.500 (+1.3%) |
| Interrupt wakes | p95 | 533.000 → 520.000 (-2.4%) | 2.000 → 3.000 (+50.0%) | 535.000 → 522.000 (-2.4%) |
| Package wakes | p50 | 273.000 → 255.000 (-6.6%) | 2.000 → 2.000 (+0.0%) | 274.000 → 255.000 (-6.9%) |
| Package wakes | p95 | 308.000 → 310.000 (+0.6%) | 2.000 → 2.000 (+0.0%) | 309.000 → 312.000 (+1.0%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.408 → 11.533 (-14.0%) | 32.691 → 13.980 (-57.2%) | 46.115 → 25.513 (-44.7%) |
| Physical footprint MiB | p95 | 13.486 → 11.642 (-13.7%) | 32.723 → 14.082 (-57.0%) | 46.193 → 25.740 (-44.3%) |
| Lifetime peak MiB | p50 | 13.486 → 11.720 (-13.1%) | 85.754 → 67.301 (-21.5%) | 99.240 → 79.029 (-20.4%) |
| Lifetime peak MiB | p95 | 13.564 → 11.830 (-12.8%) | 85.785 → 67.410 (-21.4%) | 99.318 → 79.240 (-20.2%) |
| RSS MiB | p50 | 49.500 → 43.844 (-11.4%) | 1260.547 → 1260.125 (-0.0%) | 1310.047 → 1303.969 (-0.5%) |
| RSS MiB | p95 | 49.609 → 43.906 (-11.5%) | 1260.578 → 1260.156 (-0.0%) | 1310.156 → 1304.047 (-0.5%) |
| Disk read MiB | p50 | 0.00200 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00200 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.06200 → 0.18800 (+203.2%) | 0.01600 → 0.00000 (-100.0%) | 0.06200 → 0.37900 (+511.3%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.44108 → 0.56696 (+28.5%) | 0.00000 → 0.18196 (—) | 0.44108 → 0.74892 (+69.8%) |
| 30 s | 3.13096 → 0.56696 (-81.9%) | 0.00000 → 0.18196 (—) | 3.13096 → 0.74892 (-76.1%) |
| 60 s | 5.26504 → 0.56696 (-89.2%) | 0.00000 → 0.18196 (—) | 5.26504 → 0.74892 (-85.8%) |
| 120 s | 6.46629 → 0.56696 (-91.2%) | 0.00000 → 0.18196 (—) | 6.46629 → 0.74892 (-88.4%) |
| 300 s | 13.507 → 4.338 (-67.9%) | 0.00000 → 0.18196 (—) | 13.507 → 4.520 (-66.5%) |
| 600 s | 14.824 → 7.321 (-50.6%) | 0.00000 → 0.18196 (—) | 14.824 → 7.503 (-49.4%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5651.64817 | 4417 | 2530 | 20.2052 | 21.5802 | 90.65625 |

The individual post-delivery windows were 600.109 s and 600.094 s. Unloaded time was 60.011 s. The unloaded sleeping process used 0.00000 ms CPU.
