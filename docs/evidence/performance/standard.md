# main Standard → candidate Standard

[Handoff](../../../VERIFICATION.md) · [Offline replay](../archive/README.md) · [Hosted job 150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) · **failure** · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Measurement validation passed. The numerical gate rejected 22 of 24 checks. Use `--rows 150986049955` to extract the input for `scripts/lab/report.py`. The supplementary tables use the same validated `cold_app`, `cold_helper`, `cold_total`, `quiescent` and measurement-control rows. Check the job link and [full audit](../checks.md) for any failure outside measurement validation.

2 paired runs with 24 cold, 50 warm and one post-idle delivery per version. Each delivery passed byte, text, archive, clipboard and helper lifetime checks. A dash means that a ratio or counter is unavailable.

## Cold process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 444.986 → 416.462 (-6.4%) | 994.445 → 883.196 (-11.2%) | -22.0% to +72.5% |
| Other transcription service | 4.277 → 1.309 (-69.4%) | 10.041 → 3.001 (-70.1%) | — |
| Remaining app and observer | 30.005 → 22.807 (-24.0%) | 67.068 → 63.988 (-4.6%) | — |
| Outside inference | 34.978 → 24.675 (-29.5%) | 73.043 → 65.561 (-10.2%) | -84.2% to +148.2% |
| Stop to visible text | 486.399 → 440.868 (-9.4%) | 1036.947 → 913.512 (-11.9%) | -35.4% to +71.0% |
| External stop request to receipt | 487.554 → 441.783 (-9.4%) | 1038.402 → 914.517 (-11.9%) | -35.4% to +70.9% |
| Start to initial panel visibility check | 4.037 → 5.423 (+34.3%) | 6.885 → 13.548 (+96.8%) | — |
| Reply to key post | 10.925 → 9.057 (-17.1%) | 19.082 → 18.733 (-1.8%) | — |
| Key post to display | 7.015 → 7.642 (+8.9%) | 15.069 → 17.745 (+17.8%) | — |
| Launch to ready | 240.019 → 187.196 (-22.0%) | 346.512 → 311.788 (-10.0%) | -35.3% to +14.9% |
| Launch through first delivery | 3916.468 → 3830.278 (-2.2%) | 4522.180 → 4604.655 (+1.8%) | — |

## Warm process timings in milliseconds

| Stage | p50 | p95 | p95 paired resampling range |
| --- | ---: | ---: | ---: |
| Helper inference | 382.627 → 371.810 (-2.8%) | 1094.641 → 1196.403 (+9.3%) | -4.5% to +19.0% |
| Other transcription service | 7.631 → 2.567 (-66.4%) | 15.055 → 7.483 (-50.3%) | — |
| Remaining app and observer | 24.394 → 16.950 (-30.5%) | 42.369 → 43.292 (+2.2%) | — |
| Outside inference | 32.466 → 19.873 (-38.8%) | 59.291 → 51.085 (-13.8%) | -35.9% to +2.3% |
| Stop to visible text | 413.202 → 391.726 (-5.2%) | 1153.932 → 1254.828 (+8.7%) | -4.5% to +18.4% |
| External stop request to receipt | 415.294 → 392.642 (-5.5%) | 1156.182 → 1257.029 (+8.7%) | -4.6% to +18.4% |
| Start to initial panel visibility check | 3.992 → 1.696 (-57.5%) | 6.364 → 3.988 (-37.3%) | — |
| Reply to key post | 6.262 → 5.360 (-14.4%) | 13.274 → 10.385 (-21.8%) | — |
| Key post to display | 5.954 → 6.105 (+2.5%) | 17.079 → 22.519 (+31.9%) | — |

| Clip seconds | Count | Inference p50 | Inference p95 | Outside p50 | Outside p95 | Visible p50 | Visible p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.406 | 26 | 335.221 → 293.436 (-12.5%) | 1049.872 → 825.864 (-21.3%) | 30.211 → 18.015 (-40.4%) | 63.103 → 37.195 (-41.1%) | 358.028 → 310.883 (-13.2%) | 1115.179 → 863.060 (-22.6%) |
| 2.922 | 52 | 374.086 → 347.495 (-7.1%) | 1005.406 → 956.813 (-4.8%) | 32.282 → 19.068 (-40.9%) | 52.900 → 42.624 (-19.4%) | 406.216 → 364.130 (-10.4%) | 1053.444 → 999.437 (-5.1%) |
| 6.544 | 14 | 463.056 → 538.287 (+16.2%) | 1014.321 → 1206.694 (+19.0%) | 35.056 → 25.652 (-26.8%) | 57.424 → 51.085 (-11.0%) | 497.814 → 568.021 (+14.1%) | 1060.610 → 1257.779 (+18.6%) |
| 18.927 | 8 | 1156.189 → 1173.730 (+1.5%) | 1332.098 → 1709.322 (+28.3%) | 53.958 → 41.823 (-22.5%) | 62.349 → 79.486 (+27.5%) | 1204.021 → 1219.620 (+1.3%) | 1393.245 → 1758.631 (+26.2%) |

## Measurement 1
Mini popup with confirmation.

main `6090f82c45e5` then candidate `db44d0ec6a4c`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 30.505 → 10.683 (-65.0%) | 3.05048 | 0.73888 | Missed |
| Active CPU ms/min | 9334.079 → 9757.602 (+4.5%) | 3111.35968 | 8870.32001 | Missed |
| Resident MiB | 1388.359 → 1378.250 (-0.7%) | 154.26215 | 1335.07812 | Missed |
| Physical footprint MiB | 46.412 → 26.506 (-42.9%) | 23.20612 | 14.95697 | Missed |
| Application footprint MiB | 13.393 → 11.549 (-13.8%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.424 → 11.517 (-14.2%) | 19.07349 | — | Met |
| Application RSS MiB | 53.297 → 43.172 (-19.0%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 53.297 → 43.172 (-19.0%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 427.606 → 393.505 (-8.0%) | 213.80300 | 373.64700 | Missed |
| Cold visible p95 ms | 1111.785 → 1459.591 (+31.3%) | 555.89250 | 1383.39400 | Missed |
| Warm visible p50 ms | 345.544 → 363.553 (+5.2%) | 172.77200 | 346.65500 | Missed |
| Warm visible p95 ms | 1153.932 → 1238.232 (+7.3%) | 576.96600 | 1183.29300 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.038 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 0.667 / 0.917 / 5.458 µs over 16 samples. Median at 10 µs requested work 10.729 µs. Process clock 100.000 ms vs task counter 100.003 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 30.168 → 9.944 (-67.0%) | 0.33667 → 0.73888 (+119.5%) | 30.505 → 10.683 (-65.0%) |
| 600 s after visible delivery · Interrupt wakes | 26.000 → 7.000 (-73.1%) | 1.000 → 2.000 (+100.0%) | 27.000 → 9.000 (-66.7%) |
| 600 s after visible delivery · Package wakes | 15.000 → 4.000 (-73.3%) | 0.00000 → 1.00000 (—) | 15.000 → 5.000 (-66.7%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.393 → 11.549 (-13.8%) | 33.020 → 14.957 (-54.7%) | 46.412 → 26.506 (-42.9%) |
| 600 s after visible delivery · RSS MiB | 53.297 → 43.172 (-19.0%) | 1335.062 → 1335.078 (+0.0%) | 1388.359 → 1378.250 (-0.7%) |
| 600 s after visible delivery · Disk read MiB | 0.01953 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.01953 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 10.76796 → 0.54442 (-94.9%) | 0.33667 → 0.00000 (-100.0%) | 11.10463 → 0.54442 (-95.1%) |
| 600 s shared idle · Interrupt wakes | 22.000 → 2.000 (-90.9%) | 1.00000 → 0.00000 (-100.0%) | 23.000 → 2.000 (-91.3%) |
| 600 s shared idle · Package wakes | 12.00000 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 12.00000 → 0.00000 (-100.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.393 → 11.549 (-13.8%) | 33.020 → 14.957 (-54.7%) | 46.412 → 26.506 (-42.9%) |
| 600 s shared idle · RSS MiB | 53.297 → 43.172 (-19.0%) | 1335.062 → 1335.078 (+0.0%) | 1388.359 → 1378.250 (-0.7%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 2.26163 → 0.58483 (-74.1%) | Exited | 2.26163 → 0.58483 (-74.1%) |
| 60 s unloaded · Interrupt wakes | 4.000 → 4.000 (+0.0%) | Exited | 4.000 → 4.000 (+0.0%) |
| 60 s unloaded · Package wakes | 1.000 → 3.000 (+200.0%) | Exited | 1.000 → 3.000 (+200.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.424 → 11.517 (-14.2%) | Exited | 13.424 → 11.517 (-14.2%) |
| 60 s unloaded · RSS MiB | 53.297 → 43.172 (-19.0%) | Exited | 53.297 → 43.172 (-19.0%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1234.636 → 887.282 (-28.1%) | 8099.443 → 8870.320 (+9.5%) | 9334.079 → 9757.602 (+4.5%) |
| Per input minute · Interrupt wakes | 876.229 → 864.272 (-1.4%) | 13.348 → 13.348 (+0.0%) | 889.577 → 877.620 (-1.3%) |
| Per input minute · Package wakes | 397.098 → 410.724 (+3.4%) | 4.727 → 5.005 (+5.9%) | 401.825 → 415.729 (+3.5%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.596 → 11.720 (-13.8%) | 33.066 → 14.957 (-54.8%) | 46.662 → 26.677 (-42.8%) |
| Per input minute · RSS MiB | 53.438 → 43.312 (-18.9%) | 1335.125 → 1335.078 (-0.0%) | 1388.562 → 1378.391 (-0.7%) |
| Per input minute · Disk read MiB | 0.61156 → 0.77775 (+27.2%) | 0.74082 → 1.62937 (+119.9%) | 1.352 → 2.407 (+78.0%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 15.502 → 12.877 (-16.9%) | 149.957 → 124.660 (-16.9%) | 164.600 → 137.287 (-16.6%) |
| RSS | — | — | 1390.641 → 1381.562 (-0.7%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.142 → 2.189 (+2.2%) | 10.953 → 10.984 (+0.3%) |
| Model loaded | 32.439 → 11.205 (-65.5%) | 68.859 → 41.984 (-39.0%) |
| After all inputs | 49.551 → 19.113 (-61.4%) | 1358.266 → 1332.125 (-1.9%) |
| Model load increment | 30.297 → 9.016 (-70.2%) | 57.906 → 31.000 (-46.5%) |
| Model and inference increment | 47.409 → 16.925 (-64.3%) | 1347.312 → 1321.141 (-1.9%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 973.976 → 357.735 (-63.3%) | 52.063 → 21.066 (-59.5%) | 1026.039 → 378.801 (-63.1%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2364.151 → 1710.378 (-27.7%) | 16404.580 → 17654.136 (+7.6%) | 18768.731 → 19364.513 (+3.2%) | 1004.308 → 1043.692 (+3.9%) | 436.513 → 541.538 (+24.1%) |
| short | 1530.073 → 1059.219 (-30.8%) | 8367.008 → 10231.753 (+22.3%) | 9897.081 → 11290.972 (+14.1%) | 901.179 → 891.702 (-1.1%) | 403.596 → 415.443 (+2.9%) |
| medium | 1081.391 → 770.402 (-28.8%) | 5614.617 → 5646.866 (+0.6%) | 6696.009 → 6417.268 (-4.2%) | 856.562 → 830.367 (-3.1%) | 425.661 → 436.139 (+2.5%) |
| long | 735.973 → 560.450 (-23.8%) | 7318.333 → 7324.635 (+0.1%) | 8054.306 → 7885.085 (-2.1%) | 801.258 → 797.295 (-0.5%) | 355.058 → 354.265 (-0.2%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.369 → 11.463 (-20.2%) | 34.949 → 15.097 (-56.8%) | 50.680 → 43.023 (-15.1%) | 1263.406 → 1262.781 (-0.0%) |
| 11–20 | 13.861 → 11.470 (-17.2%) | 43.691 → 16.559 (-62.1%) | 53.047 → 43.078 (-18.8%) | 1329.812 → 1330.672 (+0.1%) |
| 21–30 | 13.338 → 11.541 (-13.5%) | 28.191 → 15.691 (-44.3%) | 53.133 → 43.117 (-18.9%) | 1330.242 → 1334.547 (+0.3%) |
| 31–40 | 13.471 → 11.642 (-13.6%) | 28.941 → 15.223 (-47.4%) | 53.281 → 43.242 (-18.8%) | 1330.984 → 1334.672 (+0.3%) |
| 41–50 | 13.502 → 11.705 (-13.3%) | 29.145 → 14.777 (-49.3%) | 53.359 → 43.289 (-18.9%) | 1331.188 → 1334.867 (+0.3%) |

## Measurement 2
Mini popup with confirmation.

candidate `db44d0ec6a4c` then main `6090f82c45e5`. Synthetic PCM digest `7072708dd2ea6af2488d5837890765311266486ffdf0525710ce4d869b8119c5`.

| Resource and latency goals | Baseline → candidate | Target | Candidate helper alone | Outcome |
| --- | ---: | ---: | ---: | ---: |
| Post-delivery CPU ms | 34.026 → 7.596 (-77.7%) | 3.40257 | 0.39946 | Missed |
| Active CPU ms/min | 10862.719 → 10486.169 (-3.5%) | 3620.90642 | 9546.71807 | Missed |
| Resident MiB | 1388.125 → 1375.125 (-0.9%) | 154.23611 | 1332.04688 | Missed |
| Physical footprint MiB | 37.115 → 26.224 (-29.3%) | 18.55768 | 14.80072 | Missed |
| Application footprint MiB | 13.455 → 11.424 (-15.1%) | 9.53674 | — | Missed |
| Unloaded footprint MiB | 13.455 → 11.455 (-14.9%) | 19.07349 | — | Met |
| Application RSS MiB | 52.703 → 43.078 (-18.3%) | 9.53674 | — | Missed |
| Unloaded RSS MiB | 52.672 → 43.109 (-18.2%) | 19.07349 | — | Missed |
| Cold visible p50 ms | 495.829 → 473.735 (-4.5%) | 247.91450 | 448.16300 | Missed |
| Cold visible p95 ms | 722.445 → 913.249 (+26.4%) | 361.22250 | 847.95100 | Missed |
| Warm visible p50 ms | 485.042 → 429.411 (-11.5%) | 242.52100 | 407.16500 | Missed |
| Warm visible p95 ms | 1175.147 → 1256.214 (+6.9%) | 587.57350 | 1198.77300 | Missed |

MB thresholds use decimal bytes. Helper timing here is inference alone. Each percentile is taken on its own distribution. The helper column shows costs observed on these runners. These numerical tests do not certify hardware behavior or long-term memory stability.

215.765 seconds of warm input per version. Shared idle 600.149 s. Sleeping control CPU 0.00000 ms. CPU counter unit 41.667 ns.

Observer self-read bracket min / median / max 1.000 / 4.729 / 26.792 µs over 16 samples. Median at 10 µs requested work 11.000 µs. Process clock 100.000 ms vs task counter 100.017 ms. During that control the OS returned 0 nJ, 0 billed units, 0 instructions and 0 cycles. A zero energy counter under load gives no evidence of energy savings.

| Window and metric | App | Helper | Total |
| --- | ---: | ---: | ---: |
| 600 s after visible delivery · CPU ms | 33.656 → 7.197 (-78.6%) | 0.37008 → 0.39946 (+7.9%) | 34.026 → 7.596 (-77.7%) |
| 600 s after visible delivery · Interrupt wakes | 27.000 → 7.000 (-74.1%) | 1.000 → 1.000 (+0.0%) | 28.000 → 8.000 (-71.4%) |
| 600 s after visible delivery · Package wakes | 15.000 → 3.000 (-80.0%) | 1.000 → 1.000 (+0.0%) | 16.000 → 4.000 (-75.0%) |
| 600 s after visible delivery · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s after visible delivery · Physical footprint MiB | 13.455 → 11.424 (-15.1%) | 23.660 → 14.801 (-37.4%) | 37.115 → 26.224 (-29.3%) |
| 600 s after visible delivery · RSS MiB | 52.703 → 43.078 (-18.3%) | 1335.422 → 1332.047 (-0.3%) | 1388.125 → 1375.125 (-0.9%) |
| 600 s after visible delivery · Disk read MiB | 0.00391 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00391 → 0.00000 (-100.0%) |
| 600 s after visible delivery · Disk written MiB | 0.21875 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.21875 → 0.00000 (-100.0%) |
| 600 s shared idle · CPU ms | 22.77421 → 0.92896 (-95.9%) | 0.00000 → 0.39946 (—) | 22.774 → 1.328 (-94.2%) |
| 600 s shared idle · Interrupt wakes | 22.000 → 3.000 (-86.4%) | 0.00000 → 1.00000 (—) | 22.000 → 4.000 (-81.8%) |
| 600 s shared idle · Package wakes | 10.000 → 1.000 (-90.0%) | 0.00000 → 1.00000 (—) | 10.000 → 2.000 (-80.0%) |
| 600 s shared idle · Energy mJ | Unavailable | Unavailable | Unavailable |
| 600 s shared idle · Physical footprint MiB | 13.455 → 11.424 (-15.1%) | 23.660 → 14.801 (-37.4%) | 37.115 → 26.224 (-29.3%) |
| 600 s shared idle · RSS MiB | 52.703 → 43.078 (-18.3%) | 1335.422 → 1332.047 (-0.3%) | 1388.125 → 1375.125 (-0.9%) |
| 600 s shared idle · Disk read MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 600 s shared idle · Disk written MiB | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 60 s unloaded · CPU ms | 3.84750 → 0.50183 (-87.0%) | Exited | 3.84750 → 0.50183 (-87.0%) |
| 60 s unloaded · Interrupt wakes | 6.000 → 1.000 (-83.3%) | Exited | 6.000 → 1.000 (-83.3%) |
| 60 s unloaded · Package wakes | 4.00000 → 0.00000 (-100.0%) | Exited | 4.00000 → 0.00000 (-100.0%) |
| 60 s unloaded · Energy mJ | Unavailable | Exited | Unavailable |
| 60 s unloaded · Physical footprint MiB | 13.455 → 11.455 (-14.9%) | Exited | 13.455 → 11.455 (-14.9%) |
| 60 s unloaded · RSS MiB | 52.672 → 43.109 (-18.2%) | Exited | 52.672 → 43.109 (-18.2%) |
| 60 s unloaded · Disk read MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| 60 s unloaded · Disk written MiB | 0.000 → 0.000 (—) | Exited | 0.000 → 0.000 (—) |
| Per input minute · CPU ms | 1347.431 → 939.451 (-30.3%) | 9515.288 → 9546.718 (+0.3%) | 10862.719 → 10486.169 (-3.5%) |
| Per input minute · Interrupt wakes | 907.096 → 878.454 (-3.2%) | 12.514 → 22.803 (+82.2%) | 919.610 → 901.256 (-2.0%) |
| Per input minute · Package wakes | 434.082 → 380.135 (-12.4%) | 3.337 → 6.396 (+91.7%) | 437.419 → 386.531 (-11.6%) |
| Per input minute · Energy mJ | Unavailable | Unavailable | Unavailable |
| Per input minute · Physical footprint MiB | 13.533 → 11.658 (-13.9%) | 23.660 → 14.848 (-37.2%) | 37.193 → 26.506 (-28.7%) |
| Per input minute · RSS MiB | 52.828 → 43.266 (-18.1%) | 1335.422 → 1332.094 (-0.2%) | 1388.250 → 1375.359 (-0.9%) |
| Per input minute · Disk read MiB | 0.30089 → 0.21073 (-30.0%) | 0.00000 → 0.29220 (—) | 0.30089 → 0.50293 (+67.1%) |
| Per input minute · Disk written MiB | 7.645 → 3.966 (-48.1%) | 0.000 → 0.000 (—) | 7.645 → 3.966 (-48.1%) |

| Warm peaks in MiB | App high water | Helper high water | Sampled simultaneous total |
| --- | ---: | ---: | ---: |
| Physical footprint | 16.174 → 12.767 (-21.1%) | 145.754 → 123.316 (-15.4%) | 159.100 → 135.412 (-14.9%) |
| RSS | — | — | 1390.297 → 1377.938 (-0.9%) |

| Isolated helper in MiB | Physical footprint | RSS |
| --- | ---: | ---: |
| Empty | 2.189 → 2.157 (-1.4%) | 10.984 → 10.969 (-0.1%) |
| Model loaded | 28.439 → 11.142 (-60.8%) | 42.188 → 41.938 (-0.6%) |
| After all inputs | 45.973 → 18.113 (-60.6%) | 1332.094 → 1331.953 (-0.0%) |
| Model load increment | 26.250 → 8.985 (-65.8%) | 31.203 → 30.969 (-0.8%) |
| Model and inference increment | 43.784 → 15.956 (-63.6%) | 1321.109 → 1320.984 (-0.0%) |

| After idle, one trial | Helper ms | Outside ms | Visible ms |
| --- | ---: | ---: | ---: |
| Short clip | 468.880 → 1120.039 (+138.9%) | 28.539 → 32.284 (+13.1%) | 497.418 → 1152.323 (+131.7%) |

| Per minute of each input | App CPU ms | Helper CPU ms | Total CPU ms | Total interrupt wakes | Total package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| brief | 2864.426 → 1662.001 (-42.0%) | 21391.791 → 19482.563 (-8.9%) | 24256.217 → 21144.564 (-12.8%) | 1020.718 → 1010.872 (-1.0%) | 466.051 → 512.000 (+9.9%) |
| short | 1673.120 → 1138.616 (-31.9%) | 11403.867 → 10696.610 (-6.2%) | 13076.987 → 11835.226 (-9.5%) | 891.702 → 925.664 (+3.8%) | 433.609 → 319.875 (-26.2%) |
| medium | 1105.478 → 829.794 (-24.9%) | 6470.295 → 7653.866 (+18.3%) | 7575.773 → 8483.660 (+12.0%) | 851.323 → 848.703 (-0.3%) | 411.254 → 383.750 (-6.7%) |
| long | 762.078 → 615.635 (-19.2%) | 6584.772 → 7131.008 (+8.3%) | 7346.850 → 7746.643 (+5.4%) | 796.502 → 830.581 (+4.3%) | 339.999 → 397.855 (+17.0%) |

| Matched warm take medians in MiB | App physical | Helper physical | App RSS | Helper RSS |
| --- | ---: | ---: | ---: | ---: |
| 1–10 | 14.541 → 11.416 (-21.5%) | 34.590 → 15.137 (-56.2%) | 50.070 → 42.984 (-14.2%) | 1263.375 → 1262.805 (-0.0%) |
| 11–20 | 13.197 → 11.408 (-13.6%) | 34.606 → 16.379 (-52.7%) | 52.430 → 43.023 (-17.9%) | 1329.820 → 1329.586 (-0.0%) |
| 21–30 | 13.283 → 11.439 (-13.9%) | 35.731 → 14.676 (-58.9%) | 52.516 → 43.078 (-18.0%) | 1330.938 → 1330.766 (-0.0%) |
| 31–40 | 13.385 → 11.541 (-13.8%) | 39.441 → 14.441 (-63.4%) | 52.594 → 43.164 (-17.9%) | 1334.633 → 1330.742 (-0.3%) |
| 41–50 | 13.463 → 11.603 (-13.8%) | 23.324 → 14.629 (-37.3%) | 52.711 → 43.242 (-18.0%) | 1334.836 → 1330.922 (-0.3%) |

Active CPU includes time while the paired app runs. The per-clip rows use only the individual take windows. The 95% ranges describe sensitivity to resampling matched trials on these hosts. Process high water marks may occur at different times. Simultaneous peaks are sampled every 25 ms. The helper increment includes runtime allocations and caches. RSS may double-count shared mappings. The app and helper totals exclude the test receiver, which stands in for the destination application.

## Cold resource detail for order 1

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 304.644 → 267.158 (-12.3%) | 614.009 → 597.759 (-2.6%) | 934.572 → 857.066 (-8.3%) |
| CPU ms | p95 | 454.388 → 399.194 (-12.1%) | 1328.433 → 1631.624 (+22.8%) | 1736.118 → 1974.808 (+13.7%) |
| Interrupt wakes | p50 | 424.500 → 442.500 (+4.2%) | 2.000 → 2.000 (+0.0%) | 426.500 → 444.500 (+4.2%) |
| Interrupt wakes | p95 | 525.000 → 540.000 (+2.9%) | 2.000 → 2.000 (+0.0%) | 527.000 → 542.000 (+2.8%) |
| Package wakes | p50 | 267.000 → 250.000 (-6.4%) | 2.000 → 2.000 (+0.0%) | 269.000 → 251.000 (-6.7%) |
| Package wakes | p95 | 296.000 → 301.000 (+1.7%) | 2.000 → 2.000 (+0.0%) | 298.000 → 303.000 (+1.7%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.471 → 11.494 (-14.7%) | 32.637 → 13.887 (-57.5%) | 46.092 → 25.365 (-45.0%) |
| Physical footprint MiB | p95 | 13.549 → 11.580 (-14.5%) | 32.676 → 13.957 (-57.3%) | 46.209 → 25.506 (-44.8%) |
| Lifetime peak MiB | p50 | 13.549 → 11.674 (-13.8%) | 85.660 → 67.215 (-21.5%) | 99.201 → 78.865 (-20.5%) |
| Lifetime peak MiB | p95 | 13.643 → 11.752 (-13.9%) | 85.691 → 67.269 (-21.5%) | 99.303 → 78.974 (-20.5%) |
| RSS MiB | p50 | 48.914 → 43.023 (-12.0%) | 1260.555 → 1260.109 (-0.0%) | 1309.469 → 1303.133 (-0.5%) |
| RSS MiB | p95 | 49.594 → 43.078 (-13.1%) | 1260.578 → 1260.141 (-0.0%) | 1310.156 → 1303.203 (-0.5%) |
| Disk read MiB | p50 | 0.00600 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.00600 → 0.00000 (-100.0%) |
| Disk read MiB | p95 | 0.25400 → 0.33200 (+30.7%) | 0.53100 → 0.50400 (-5.1%) | 0.66400 → 0.83600 (+25.9%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.41338 → 0.00000 (-100.0%) | 0.000 → 0.000 (—) | 0.41338 → 0.00000 (-100.0%) |
| 10 s | 1.27617 → 0.41104 (-67.8%) | 0.33667 → 0.00000 (-100.0%) | 1.61284 → 0.41104 (-74.5%) |
| 30 s | 1.70171 → 0.54442 (-68.0%) | 0.33667 → 0.00000 (-100.0%) | 2.03838 → 0.54442 (-73.3%) |
| 60 s | 2.88512 → 0.54442 (-81.1%) | 0.33667 → 0.00000 (-100.0%) | 3.22179 → 0.54442 (-83.1%) |
| 120 s | 5.97404 → 0.54442 (-90.9%) | 0.33667 → 0.00000 (-100.0%) | 6.31071 → 0.54442 (-91.4%) |
| 300 s | 10.20487 → 0.54442 (-94.7%) | 0.33667 → 0.00000 (-100.0%) | 10.54154 → 0.54442 (-94.8%) |
| 600 s | 10.76796 → 0.54442 (-94.9%) | 0.33667 → 0.00000 (-100.0%) | 11.10463 → 0.54442 (-95.1%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4546.24783 | 4241 | 2424 | 20.12708 | 21.5177 | 91.73438 |

The individual post-delivery windows were 600.031 s and 600.006 s. Unloaded time was 60.032 s. The unloaded sleeping process used 0.00000 ms CPU.

## Cold resource detail for order 2

Sampled after the initial request in each of 24 new processes. CPU and wakes start at process creation. Each high water total sums two separate maxima, an upper bound. The warm simultaneous estimates above instead sample both processes at the same instant.

| Resource | Percentile | App | Helper | Total |
| --- | ---: | ---: | ---: | ---: |
| CPU ms | p50 | 335.584 → 288.040 (-14.2%) | 728.736 → 738.757 (+1.4%) | 1070.551 → 1026.979 (-4.1%) |
| CPU ms | p95 | 391.580 → 355.956 (-9.1%) | 936.962 → 1135.818 (+21.2%) | 1322.419 → 1509.540 (+14.1%) |
| Interrupt wakes | p50 | 431.500 → 443.000 (+2.7%) | 2.000 → 2.000 (+0.0%) | 433.500 → 445.000 (+2.7%) |
| Interrupt wakes | p95 | 507.000 → 537.000 (+5.9%) | 2.000 → 2.000 (+0.0%) | 509.000 → 539.000 (+5.9%) |
| Package wakes | p50 | 255.000 → 234.000 (-8.2%) | 1.000 → 2.000 (+100.0%) | 256.500 → 235.500 (-8.2%) |
| Package wakes | p95 | 294.000 → 303.000 (+3.1%) | 2.000 → 2.000 (+0.0%) | 296.000 → 305.000 (+3.0%) |
| Energy mJ | p50 | Unavailable | Unavailable | Unavailable |
| Energy mJ | p95 | Unavailable | Unavailable | Unavailable |
| Physical footprint MiB | p50 | 13.502 → 11.455 (-15.2%) | 32.645 → 13.879 (-57.5%) | 46.147 → 25.349 (-45.1%) |
| Physical footprint MiB | p95 | 13.580 → 11.595 (-14.6%) | 32.691 → 13.941 (-57.4%) | 46.225 → 25.474 (-44.9%) |
| Lifetime peak MiB | p50 | 13.580 → 11.619 (-14.4%) | 85.660 → 67.207 (-21.5%) | 99.240 → 78.834 (-20.6%) |
| Lifetime peak MiB | p95 | 13.658 → 11.877 (-13.0%) | 85.691 → 67.254 (-21.5%) | 99.334 → 79.005 (-20.5%) |
| RSS MiB | p50 | 48.969 → 42.977 (-12.2%) | 1260.562 → 1260.102 (-0.0%) | 1309.516 → 1303.078 (-0.5%) |
| RSS MiB | p95 | 49.688 → 43.047 (-13.4%) | 1260.594 → 1260.125 (-0.0%) | 1310.250 → 1303.172 (-0.5%) |
| Disk read MiB | p50 | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| Disk read MiB | p95 | 0.01200 → 0.03100 (+158.3%) | 0.000 → 0.000 (—) | 0.01200 → 0.03100 (+158.3%) |
| Disk written MiB | p50 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |
| Disk written MiB | p95 | 0.36700 → 0.18800 (-48.8%) | 0.000 → 0.000 (—) | 0.36700 → 0.18800 (-48.8%) |

### CPU from the beginning of common idle

| Elapsed | App ms | Helper ms | Combined ms |
| --- | ---: | ---: | ---: |
| 1 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 3 s | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) | 0.000 → 0.000 (—) |
| 10 s | 0.13638 → 0.58592 (+329.6%) | 0.00000 → 0.39946 (—) | 0.13638 → 0.98538 (+622.5%) |
| 30 s | 2.13075 → 0.92896 (-56.4%) | 0.00000 → 0.39946 (—) | 2.131 → 1.328 (-37.7%) |
| 60 s | 4.15917 → 0.92896 (-77.7%) | 0.00000 → 0.39946 (—) | 4.159 → 1.328 (-68.1%) |
| 120 s | 5.13396 → 0.92896 (-81.9%) | 0.00000 → 0.39946 (—) | 5.134 → 1.328 (-74.1%) |
| 300 s | 21.54838 → 0.92896 (-95.7%) | 0.00000 → 0.39946 (—) | 21.548 → 1.328 (-93.8%) |
| 600 s | 22.77421 → 0.92896 (-95.9%) | 0.00000 → 0.39946 (—) | 22.774 → 1.328 (-94.2%) |

### Measurement controls

The separate editor process received 150 receipts. The observer and destination are outside the app-plus-helper columns. These figures describe the additional receiving process across both arms.

| CPU ms | IRQ wakes | Package wakes | Footprint MiB | Peak MiB | RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4749.02867 | 4448 | 2523 | 20.11145 | 21.87708 | 91.125 |

The individual post-delivery windows were 600.019 s and 600.132 s. Unloaded time was 60.021 s. The unloaded sleeping process used 0.00000 ms CPU.
