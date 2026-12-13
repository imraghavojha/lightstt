# Release measurement index

[Experiments](../README.md) · [Job archive](../archive/README.md) · [Release handoff](../../../VERIFICATION.md)

Each group comes from one runner with shared input, one cold set, one warm set and one additional request after idle per arm. Use comparisons within a group. A later row can have a different observer, popup setting, OS, order, warm-up, residency policy for the helper allocator, or model-cache state. Do not calculate percentage improvements across groups. A complete set of observations can be part of a failed job. Each heading preserves the job outcome.

**Cost** includes the app and helper. Active CPU is seconds per minute of warm input. Post is the first 600 seconds following the arm’s final visible receipt. Idle uses a common settled 600 seconds. Both report milliseconds of CPU. Physical footprint and RSS in MiB are from the end of the shared interval. No entry treats an unavailable energy counter as zero. **Latency** shows p50 / p95 in milliseconds. Helper measures inference. Outside includes service, app and observation. Their percentiles do not add. See the raw records for each ordered take where available, component counters and peak sampling.

**V3 controls** use main `6090f82c`, verification `886c66ec` and previous `b2012aa8`. For older jobs the heading gives the experiment checkout. Once introduced, each manifest supplies the exact staged source IDs and variants. Twin denotes a same-source control. Job 150646411026 compares like builds, 150822337353 and 150874533822 vary parent allocation, and the final tracing comparisons vary only diagnostic policy.

The early clipboard receiver displays observed clipboard text and cannot establish a paste into the selected application. Later visible runs require a separate AppKit receiver after Command-V. Both inject fixed PCM for repeatability. See [virtual input](routes.md) for independent end-to-end capture evidence.

## [150570005295](https://github.com/imraghavojha/lightstt/actions/runs/48954749982/job/150570005295) · failure · [5b01cbad](https://github.com/imraghavojha/lightstt/commit/5b01cbad01e5b7a78ae7d7e86fffcde6041e0e4c)

The subsequent original-pacing watchdog control failed. Only the preceding three-arm set completed.

Clipboard, 6 cold and 38 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 10.695 | — | 46.728 | 46.615 | 1388.609 | 13.221 | 53.531 |
| previous | 11.172 | — | 50.264 | 41.115 | 1384.172 | 12.767 | 52.984 |
| verification | 11.152 | — | 41.148 | 45.662 | 1388.406 | 13.033 | 53.328 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 699.113 / 982.766 | 669.777 / 771.191 | 34.964 / 256.061 | 501.007 / 1347.489 | 443.452 / 1263.306 | 32.979 / 84.183 |
| previous | 610.787 / 969.775 | 592.045 / 941.548 | 18.742 / 28.227 | 527.988 / 1228.276 | 498.460 / 1176.002 | 23.919 / 52.275 |
| verification | 610.067 / 863.369 | 575.583 / 832.841 | 33.106 / 40.813 | 565.331 / 1303.290 | 534.354 / 1259.152 | 31.269 / 51.273 |

Additional incomplete measurements remain in the archive.

## [150576420821](https://github.com/imraghavojha/lightstt/actions/runs/48956748753/job/150576420821) · success · [946618c1](https://github.com/imraghavojha/lightstt/commit/946618c1a161e140bc7cb71b8cccbf56150d4570)

Clipboard, 12 cold and 38 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 9.403 | — | 38.133 | 38.147 | 1387.953 | 13.471 | 53.219 |
| candidate | 8.920 | — | 37.096 | 44.881 | 1385.656 | 12.768 | 52.578 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 769.984 / 1481.468 | 729.436 / 1411.839 | 40.548 / 494.006 | 423.347 / 1025.343 | 398.774 / 981.351 | 28.745 / 43.991 |
| candidate | 693.105 / 1719.682 | 669.835 / 1664.656 | 22.077 / 55.026 | 387.658 / 1029.864 | 369.045 / 1000.222 | 19.443 / 41.664 |

## [150583619792](https://github.com/imraghavojha/lightstt/actions/runs/48959015026/job/150583619792) · success · [0289900d](https://github.com/imraghavojha/lightstt/commit/0289900d9fab16de721bd924f201c53f1ba3c094)

Clipboard, 6 cold and 38 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| before | 13.387 | — | 38.106 | 36.193 | 1385.156 | 12.861 | 51.984 |
| file | 13.747 | — | 34.873 | 47.131 | 1382.781 | 12.658 | 51.844 |
| pipe | 12.383 | — | 45.015 | 47.350 | 1382.891 | 12.799 | 51.969 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| before | 1164.300 / 1369.105 | 1043.307 / 1278.249 | 35.647 / 300.479 | 641.572 / 1395.297 | 588.722 / 1357.568 | 25.290 / 56.188 |
| file | 1244.901 / 1597.381 | 1211.182 / 1565.531 | 31.976 / 47.663 | 798.094 / 1332.012 | 776.354 / 1283.711 | 24.469 / 48.300 |
| pipe | 1295.771 / 1571.021 | 1244.606 / 1523.759 | 47.713 / 70.223 | 534.981 / 1519.378 | 515.703 / 1461.795 | 20.684 / 61.472 |

## [150603695677](https://github.com/imraghavojha/lightstt/actions/runs/48965331870/job/150603695677) · success · [18a3b232](https://github.com/imraghavojha/lightstt/commit/18a3b23242e4b084630e1206becc0adc1605efbf)

Clipboard, 12 cold and 38 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 7.797 | — | 50.242 | 42.428 | 1382.453 | 13.174 | 51.703 |
| candidate | 7.354 | — | 34.655 | 40.146 | 1376.359 | 11.674 | 45.312 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 623.226 / 1233.429 | 597.290 / 1187.315 | 28.861 / 46.115 | 307.098 / 1124.883 | 280.941 / 1082.356 | 27.508 / 43.380 |
| candidate | 679.970 / 1240.657 | 663.027 / 1219.122 | 22.254 / 281.042 | 301.369 / 1065.544 | 286.962 / 1025.806 | 16.500 / 43.344 |

## [150622746905](https://github.com/imraghavojha/lightstt/actions/runs/48971370904/job/150622746905) · success · [c62115c2](https://github.com/imraghavojha/lightstt/commit/c62115c205ef1e78ea4ecb4be18e60be9c5dbab0)

Clipboard, 12 cold and 38 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 9.539 | — | 41.902 | 35.006 | 1386.453 | 13.221 | 52.344 |
| candidate | 9.829 | — | 42.851 | 31.974 | 1376.891 | 11.564 | 45.875 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 702.584 / 1410.215 | 527.293 / 1344.241 | 32.786 / 329.142 | 385.575 / 1459.816 | 355.737 / 1391.871 | 29.168 / 80.397 |
| candidate | 558.357 / 1372.794 | 543.221 / 1316.996 | 17.625 / 55.798 | 356.769 / 1566.599 | 340.008 / 1511.366 | 16.608 / 44.668 |

## [150628318338](https://github.com/imraghavojha/lightstt/actions/runs/48973132642/job/150628318338) · success · [13451f16](https://github.com/imraghavojha/lightstt/commit/13451f16f490b415f5e286e09840d0131efd6535)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 10.306 | — | 11.031 | 46.115 | 1388.078 | 13.346 | 52.641 |
| candidate | 8.713 | — | 0.067 | 40.943 | 1377.109 | 11.595 | 45.672 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 527.816 / 1138.855 | 485.479 / 1012.608 | 35.474 / 80.821 | 440.166 / 1104.641 | 405.919 / 1035.638 | 32.718 / 48.816 |
| candidate | 494.626 / 1575.236 | 470.168 / 1468.998 | 28.789 / 106.238 | 364.921 / 955.345 | 343.685 / 916.325 | 18.485 / 36.596 |

## [150640911296](https://github.com/imraghavojha/lightstt/actions/runs/48977069065/job/150640911296) · success · [42a534c9](https://github.com/imraghavojha/lightstt/commit/42a534c9da620ffcab0a78930c4cde7c8fbbc9ed)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 9.017 | — | 16.518 | 45.334 | 1386.359 | 13.236 | 52.984 |
| candidate | 8.518 | — | 1.020 | 40.381 | 1377.484 | 11.549 | 46.078 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 523.364 / 1104.181 | 485.811 / 1025.767 | 33.492 / 65.281 | 352.026 / 1086.273 | 325.240 / 1046.525 | 27.580 / 49.033 |
| candidate | 577.083 / 1280.527 | 548.922 / 1220.732 | 24.966 / 63.662 | 343.135 / 910.871 | 329.030 / 876.443 | 18.668 / 34.428 |

## [150646411026](https://github.com/imraghavojha/lightstt/actions/runs/48978799536/job/150646411026) · success · [2d01c36a](https://github.com/imraghavojha/lightstt/commit/2d01c36ae4a822833c9199db1af89b72bbeafa6f)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin | 9.027 | 7.930 | 1.237 | 36.287 | 1381.766 | 11.674 | 46.188 |
| candidate | 10.195 | 7.237 | 0.324 | 40.365 | 1377.531 | 11.517 | 46.078 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin | 795.370 / 1504.869 | 764.363 / 1437.676 | 35.330 / 84.592 | 394.622 / 1090.259 | 379.973 / 1049.795 | 17.616 / 38.588 |
| candidate | 777.694 / 1374.292 | 742.134 / 1268.632 | 34.024 / 80.487 | 403.803 / 1251.863 | 388.398 / 1203.894 | 19.069 / 48.664 |

## [150665515868](https://github.com/imraghavojha/lightstt/actions/runs/48984742493/job/150665515868) · success · [46b71014](https://github.com/imraghavojha/lightstt/commit/46b71014383577dfaa7ec1ead58bf698c8617ad5)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| verification | 10.790 | 27.291 | 19.578 | 34.959 | 1388.250 | 13.268 | 53.062 |
| candidate | 10.859 | 16.296 | 10.851 | 40.084 | 1375.109 | 11.486 | 43.594 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| verification | 582.132 / 1216.738 | 547.893 / 1127.450 | 35.927 / 87.540 | 441.440 / 1156.414 | 410.833 / 1112.697 | 31.485 / 64.706 |
| candidate | 523.029 / 1107.431 | 493.585 / 1051.212 | 28.120 / 47.852 | 407.434 / 1407.798 | 390.766 / 1335.883 | 19.382 / 54.149 |

## [150682978921](https://github.com/imraghavojha/lightstt/actions/runs/48990278445/job/150682978921) · success · [98edc1b7](https://github.com/imraghavojha/lightstt/commit/98edc1b73d348d87b726a910f1a6180ef8445c7b)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 9.986 | 26.536 | 16.982 | 40.412 | 1384.562 | 13.158 | 52.891 |
| candidate | 9.492 | 16.639 | 9.437 | 46.740 | 1375.016 | 11.642 | 43.750 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 590.426 / 1455.073 | 549.195 / 1140.312 | 36.691 / 114.268 | 418.707 / 1253.037 | 386.116 / 1217.203 | 29.197 / 62.414 |
| candidate | 584.322 / 1160.949 | 550.606 / 1096.109 | 32.198 / 64.841 | 388.898 / 1141.270 | 368.138 / 1095.855 | 20.960 / 54.801 |

## [150695379859](https://github.com/imraghavojha/lightstt/actions/runs/48994183141/job/150695379859) · success · [83daa80e](https://github.com/imraghavojha/lightstt/commit/83daa80ea1b7e4e4f2c2eb3d83301ca82b259b99)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main | 8.627 | 27.980 | 17.183 | 51.006 | 1384.656 | 13.236 | 52.969 |
| candidate | 9.203 | 5.157 | 2.130 | 46.396 | 1375.188 | 11.517 | 43.562 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main | 563.012 / 1157.024 | 528.121 / 1105.714 | 33.884 / 53.712 | 371.348 / 1041.281 | 344.151 / 1005.201 | 28.241 / 43.549 |
| candidate | 429.774 / 1167.187 | 406.503 / 1102.800 | 24.509 / 64.386 | 367.162 / 1256.057 | 350.766 / 1190.995 | 18.254 / 64.476 |

## [150698910515](https://github.com/imraghavojha/lightstt/actions/runs/48995287004/job/150698910515) · success · [45175084](https://github.com/imraghavojha/lightstt/commit/45175084ca438dcd3f192f0645adb1c1e5b0f0a7)

Command-V, 24 cold and 50 warm. Predates source manifests.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| previous | 16.268 | 28.342 | 20.731 | 45.006 | 1387.328 | 13.002 | 52.328 |
| candidate | 16.151 | 4.381 | 0.919 | 40.193 | 1376.188 | 11.611 | 43.781 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| previous | 1159.473 / 1965.994 | 1086.401 / 1749.046 | 62.723 / 113.920 | 1022.550 / 1716.189 | 988.733 / 1576.880 | 36.101 / 125.149 |
| candidate | 1208.531 / 1916.911 | 1144.005 / 1816.895 | 60.318 / 100.016 | 983.171 / 1674.974 | 938.267 / 1598.132 | 43.390 / 88.394 |

## [150737054597](https://github.com/imraghavojha/lightstt/actions/runs/49007061444/job/150737054597) · success · [305623bc](https://github.com/imraghavojha/lightstt/commit/305623bccaa8ab10033e6f6aeff77bd5939c05d0)

Command-V, 24 cold and 50 warm. Manifest 3, immediate close. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 9.747 | 24.667 | 14.950 | 39.865 | 1388.281 | 13.283 | 53.047 |
| candidate `305623bc` | 8.578 | 3.942 | 0.783 | 26.615 | 1374.672 | 11.502 | 43.672 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 626.103 / 1356.033 | 581.366 / 1216.110 | 39.012 / 128.600 | 392.327 / 1168.546 | 360.180 / 1115.149 | 29.187 / 53.397 |
| candidate `305623bc` | 575.882 / 1919.178 | 545.383 / 1757.710 | 30.476 / 120.367 | 330.703 / 1065.845 | 309.218 / 1005.286 | 18.205 / 50.089 |

Command-V, 24 cold and 50 warm. Manifest 3, immediate close. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 8.284 | 17.784 | 6.399 | 37.490 | 1388.219 | 13.330 | 53.078 |
| candidate `305623bc` | 7.788 | 4.671 | 0.725 | 27.334 | 1376.484 | 11.470 | 43.641 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 519.122 / 1201.825 | 484.468 / 1141.184 | 36.280 / 61.576 | 334.284 / 902.228 | 302.327 / 867.580 | 28.914 / 44.707 |
| candidate `305623bc` | 464.298 / 995.558 | 445.037 / 942.117 | 26.260 / 62.113 | 308.624 / 1070.443 | 292.300 / 1049.468 | 17.113 / 34.793 |

## [150769401249](https://github.com/imraghavojha/lightstt/actions/runs/49017007384/job/150769401249) · success · [454e6e76](https://github.com/imraghavojha/lightstt/commit/454e6e766904ebc8134521128c1e2f84c04e2430)

Command-V, 24 cold and 50 warm. Manifest 3, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 10.413 | 28.877 | 15.361 | 37.865 | 1386.219 | 13.346 | 53.281 |
| candidate `454e6e76` | 9.639 | 7.183 | 1.168 | 26.537 | 1375.719 | 11.455 | 43.609 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 397.316 / 1103.668 | 371.454 / 967.360 | 29.303 / 55.207 | 413.979 / 1269.098 | 384.314 / 1233.430 | 31.359 / 59.491 |
| candidate `454e6e76` | 487.431 / 888.466 | 468.564 / 862.296 | 22.324 / 61.937 | 401.919 / 1138.450 | 377.258 / 1104.714 | 21.620 / 48.905 |

## [150787936032](https://github.com/imraghavojha/lightstt/actions/runs/49022725894/job/150787936032) · success · [c2692cf4](https://github.com/imraghavojha/lightstt/commit/c2692cf4a94d62a9496648a55b69d5689d827c93)

Command-V, 24 cold and 50 warm. Manifest 4, immediate close. Order verification → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| verification `886c66ec` | 9.144 | 45.534 | 37.608 | 36.615 | 1389.453 | 13.143 | 52.969 |
| candidate `c2692cf4` | 8.794 | 19.798 | 15.400 | 26.724 | 1378.766 | 11.517 | 43.719 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| verification `886c66ec` | 690.721 / 1164.086 | 651.798 / 1122.535 | 42.356 / 91.053 | 367.484 / 975.514 | 337.244 / 934.641 | 31.164 / 43.993 |
| candidate `c2692cf4` | 737.831 / 1392.430 | 704.712 / 1330.289 | 32.180 / 82.902 | 376.120 / 1237.183 | 356.246 / 1199.529 | 19.931 / 38.325 |

## [150787936349](https://github.com/imraghavojha/lightstt/actions/runs/49022725894/job/150787936349) · success · [c2692cf4](https://github.com/imraghavojha/lightstt/commit/c2692cf4a94d62a9496648a55b69d5689d827c93)

Command-V, 24 cold and 50 warm. Manifest 4, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 6.633 | 17.963 | 7.249 | 45.928 | 1388.094 | 13.440 | 52.828 |
| candidate `c2692cf4` | 6.641 | 7.341 | 0.672 | 27.865 | 1375.234 | 11.533 | 43.141 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 607.770 / 1237.884 | 565.862 / 1133.389 | 41.874 / 68.473 | 281.465 / 690.729 | 259.449 / 662.247 | 24.408 / 32.987 |
| candidate `c2692cf4` | 838.988 / 1428.170 | 802.264 / 1359.871 | 38.790 / 68.300 | 255.274 / 741.526 | 241.432 / 719.966 | 14.895 / 28.778 |

## [150822337353](https://github.com/imraghavojha/lightstt/actions/runs/49033358542/job/150822337353) · success · [246820fc](https://github.com/imraghavojha/lightstt/commit/246820fc1182f53628f464e44cafa85c99eed319)

Startup trust checks ruled out the Launch Services path. The completed pair below used direct launch.

Command-V, 24 cold and 50 warm. Manifest 4, confirmation. Order twin → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin `246820fc` | 7.624 | 17.509 | 10.615 | 26.443 | 1375.656 | 11.455 | 43.562 |
| candidate `246820fc` | 7.768 | 15.264 | 10.202 | 23.396 | 1375.781 | 8.423 | 43.734 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin `246820fc` | 573.241 / 1043.203 | 548.757 / 938.345 | 28.793 / 62.892 | 339.369 / 749.694 | 322.202 / 722.687 | 17.800 / 28.982 |
| candidate `246820fc` | 575.898 / 1010.004 | 547.616 / 975.647 | 26.739 / 51.949 | 330.717 / 756.987 | 311.792 / 728.213 | 17.620 / 35.870 |

## [150846328445](https://github.com/imraghavojha/lightstt/actions/runs/49040756449/job/150846328445) · success · [b8a47c08](https://github.com/imraghavojha/lightstt/commit/b8a47c08984cc21ba742867360ce1a6313cbe83b)

Command-V, 24 cold and 50 warm. Manifest 5, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 11.450 | 32.884 | 18.942 | 36.506 | 1388.531 | 13.361 | 53.172 |
| candidate `b8a47c08` | 10.972 | 15.149 | 9.030 | 26.193 | 1375.594 | 11.439 | 43.578 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 789.745 / 1380.719 | 748.066 / 1329.209 | 47.924 / 91.249 | 452.855 / 1290.690 | 423.028 / 1232.864 | 31.141 / 61.676 |
| candidate `b8a47c08` | 833.416 / 1350.756 | 778.084 / 1268.886 | 40.685 / 81.869 | 434.781 / 1289.995 | 413.538 / 1250.804 | 21.215 / 52.149 |

Command-V, 24 cold and 50 warm. Manifest 5, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 9.983 | 36.132 | 12.308 | 36.725 | 1387.453 | 13.346 | 53.219 |
| candidate `b8a47c08` | 9.060 | 12.550 | 1.460 | 26.318 | 1374.859 | 11.470 | 43.688 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main `6090f82c` | 512.542 / 1017.772 | 478.225 / 962.401 | 34.579 / 63.571 | 436.287 / 1112.754 | 398.096 / 1064.931 | 31.196 / 50.056 |
| candidate `b8a47c08` | 438.668 / 1224.591 | 414.689 / 1159.721 | 24.207 / 60.662 | 388.656 / 1049.183 | 371.652 / 999.515 | 21.647 / 45.606 |

## [150874533822](https://github.com/imraghavojha/lightstt/actions/runs/49049397166/job/150874533822) · success · [546c3cbe](https://github.com/imraghavojha/lightstt/commit/546c3cbe710c18849415617ba57598228b7e6898)

Command-V, 24 cold and 50 warm. Manifest 5, confirmation. Order twin → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin `546c3cbe` | 8.994 | 11.055 | 0.859 | 26.771 | 1374.891 | 11.611 | 43.875 |
| candidate `546c3cbe` | 9.658 | 13.857 | 0.326 | 26.896 | 1376.969 | 11.361 | 43.781 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin `546c3cbe` | 460.579 / 1208.433 | 431.501 / 1092.332 | 24.227 / 62.300 | 329.695 / 1126.430 | 315.781 / 1078.278 | 17.856 / 42.600 |
| candidate `546c3cbe` | 475.945 / 1489.866 | 454.167 / 1426.816 | 23.102 / 63.050 | 386.598 / 1176.386 | 367.392 / 1118.983 | 18.701 / 57.403 |

Command-V, 24 cold and 50 warm. Manifest 5, confirmation. Order candidate → twin.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin `546c3cbe` | 9.812 | 6.988 | 0.756 | 27.677 | 1376.672 | 11.408 | 43.656 |
| candidate `546c3cbe` | 9.482 | 7.998 | 0.626 | 27.083 | 1379.234 | 11.361 | 43.844 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin `546c3cbe` | 408.943 / 1143.759 | 388.835 / 1093.733 | 21.605 / 50.026 | 426.258 / 1187.210 | 404.332 / 1128.268 | 20.632 / 38.113 |
| candidate `546c3cbe` | 367.087 / 1111.662 | 345.124 / 1048.699 | 22.170 / 63.688 | 396.721 / 1174.233 | 369.766 / 1138.450 | 20.027 / 46.463 |

## [150907699719](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699719) · success · [c74c7701](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Command-V, 24 cold and 50 warm. Manifest 6, immediate close. Order candidate → previous.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| previous Standard `b2012aa8` | 9.163 | 14.194 | 7.738 | 46.881 | 1387.188 | 12.830 | 52.156 |
| candidate Standard `c74c7701` | 9.001 | 10.184 | 1.367 | 26.505 | 1376.578 | 11.455 | 43.844 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| previous Standard `b2012aa8` | 461.731 / 1254.481 | 433.954 / 1169.655 | 29.028 / 84.827 | 362.892 / 1196.250 | 340.241 / 1165.753 | 20.340 / 57.896 |
| candidate Standard `c74c7701` | 542.822 / 1130.256 | 506.268 / 1074.069 | 25.741 / 57.633 | 396.350 / 1032.035 | 376.430 / 980.114 | 20.080 / 51.921 |

## [150907699861](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699861) · success · [c74c7701](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 9.249 | 43.637 | 27.179 | 42.834 | 1388.484 | 13.471 | 53.312 |
| candidate Diagnostics `c74c7701` | 9.315 | 28.875 | 17.340 | 26.568 | 1374.969 | 11.517 | 43.969 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 509.072 / 1472.989 | 476.631 / 1403.568 | 41.012 / 122.770 | 352.382 / 1312.399 | 324.318 / 1273.699 | 28.001 / 66.342 |
| candidate Diagnostics `c74c7701` | 453.960 / 1462.410 | 432.447 / 1383.569 | 21.704 / 54.046 | 341.895 / 1180.572 | 324.632 / 1134.235 | 18.998 / 45.906 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 16.505 | 31.648 | 14.824 | 38.600 | 1388.703 | 13.361 | 53.188 |
| candidate Diagnostics `c74c7701` | 15.283 | 21.187 | 7.503 | 26.552 | 1375.062 | 11.627 | 44.031 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 385.611 / 1056.504 | 361.255 / 997.593 | 25.975 / 72.243 | 1036.713 / 1929.225 | 984.138 / 1865.348 | 47.039 / 101.315 |
| candidate Diagnostics `c74c7701` | 337.759 / 1251.821 | 315.887 / 1179.395 | 18.575 / 56.195 | 942.875 / 1620.881 | 912.567 / 1550.615 | 37.466 / 73.656 |

## [150907699904](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699904) · success · [c74c7701](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 9.334 | 26.410 | 14.868 | 48.178 | 1384.594 | 13.393 | 53.234 |
| candidate Standard `c74c7701` | 9.298 | 4.511 | 0.566 | 26.771 | 1375.422 | 11.549 | 43.875 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 399.760 / 550.928 | 370.063 / 518.613 | 30.440 / 41.899 | 356.984 / 1074.773 | 326.652 / 1030.954 | 29.687 / 68.351 |
| candidate Standard `c74c7701` | 414.890 / 583.194 | 389.195 / 562.282 | 23.197 / 33.173 | 368.851 / 1153.024 | 350.837 / 1118.678 | 18.544 / 40.840 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 7.887 | 31.234 | 15.182 | 43.115 | 1384.641 | 13.471 | 53.312 |
| candidate Standard `c74c7701` | 7.510 | 8.295 | 1.624 | 26.787 | 1376.375 | 11.627 | 43.969 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 443.001 / 622.316 | 404.159 / 592.048 | 30.882 / 39.668 | 293.845 / 1111.972 | 263.749 / 1050.915 | 26.621 / 53.883 |
| candidate Standard `c74c7701` | 432.182 / 791.169 | 397.928 / 744.652 | 24.772 / 46.517 | 269.839 / 1034.447 | 254.396 / 994.299 | 17.878 / 38.342 |

## [150907699912](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699912) · success · [c74c7701](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order twin → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `c74c7701` | 12.218 | 26.628 | 15.280 | 26.334 | 1375.109 | 11.595 | 44.000 |
| candidate Diagnostics `c74c7701` | 12.452 | 24.969 | 15.593 | 26.193 | 1376.062 | 11.377 | 43.875 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `c74c7701` | 755.242 / 1371.230 | 708.882 / 1320.503 | 36.129 / 61.217 | 516.711 / 1480.746 | 497.286 / 1443.589 | 22.256 / 53.790 |
| candidate Diagnostics `c74c7701` | 658.040 / 1125.468 | 630.149 / 1075.464 | 28.877 / 51.780 | 561.045 / 1449.250 | 535.597 / 1387.436 | 23.914 / 61.814 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → twin.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `c74c7701` | 15.295 | 11.358 | 0.686 | 28.193 | 1377.922 | 11.564 | 43.922 |
| candidate Diagnostics `c74c7701` | 14.450 | 13.865 | 6.078 | 26.381 | 1377.203 | 11.580 | 44.078 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `c74c7701` | 785.831 / 1341.499 | 750.963 / 1245.744 | 38.397 / 95.755 | 861.470 / 1490.020 | 813.551 / 1434.319 | 32.327 / 84.441 |
| candidate Diagnostics `c74c7701` | 898.677 / 1304.436 | 859.826 / 1224.888 | 41.805 / 78.552 | 821.570 / 1485.718 | 788.598 / 1432.115 | 32.306 / 60.359 |

## [150934651890](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651890) · failure · [a867d034](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 5.762 | 25.090 | 11.366 | 36.006 | 1388.594 | 13.268 | 53.141 |
| candidate Diagnostics `a867d034` | 5.741 | 26.075 | 15.284 | 26.396 | 1374.844 | 11.455 | 43.859 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 300.185 / 349.805 | 272.149 / 320.682 | 26.782 / 31.805 | 232.042 / 516.947 | 206.801 / 479.665 | 25.775 / 32.804 |
| candidate Diagnostics `a867d034` | 298.135 / 458.507 | 281.581 / 442.069 | 16.649 / 22.024 | 226.298 / 546.163 | 210.375 / 530.761 | 14.481 / 20.542 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 9.161 | 23.857 | 9.196 | 45.068 | 1388.828 | 13.393 | 53.219 |
| candidate Diagnostics `a867d034` | 8.214 | 14.142 | 5.072 | 26.552 | 1375.891 | 11.720 | 44.047 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 371.417 / 1243.539 | 344.177 / 1190.066 | 29.654 / 53.473 | 344.129 / 1078.834 | 320.912 / 1034.441 | 27.537 / 49.511 |
| candidate Diagnostics `a867d034` | 342.111 / 784.464 | 325.068 / 745.217 | 16.837 / 44.299 | 332.813 / 831.011 | 318.579 / 809.872 | 17.910 / 31.973 |

## [150934651907](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651907) · success · [a867d034](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Command-V, 24 cold and 50 warm. Manifest 6, immediate close. Order candidate → previous.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| previous Standard `b2012aa8` | 8.914 | 41.662 | 36.050 | 42.647 | 1383.203 | 12.940 | 51.781 |
| candidate Standard `a867d034` | 8.542 | 25.775 | 17.726 | 26.802 | 1378.359 | 11.439 | 43.375 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| previous Standard `b2012aa8` | 524.284 / 1199.954 | 496.738 / 1112.191 | 28.837 / 87.764 | 347.736 / 1154.365 | 327.474 / 1123.891 | 18.308 / 40.339 |
| candidate Standard `a867d034` | 495.151 / 1084.980 | 467.588 / 1010.993 | 28.020 / 73.194 | 360.960 / 1120.733 | 338.157 / 1071.230 | 19.712 / 50.140 |

## [150934651912](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651912) · failure · [a867d034](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 9.617 | 26.424 | 13.109 | 45.662 | 1388.750 | 13.518 | 53.438 |
| candidate Standard `a867d034` | 8.289 | 5.064 | 0.137 | 26.427 | 1375.828 | 11.455 | 43.797 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 410.751 / 1347.543 | 375.992 / 1281.317 | 31.559 / 97.181 | 346.624 / 1153.287 | 322.163 / 1102.807 | 29.063 / 51.350 |
| candidate Standard `a867d034` | 370.818 / 1100.926 | 351.924 / 1020.715 | 21.681 / 61.169 | 335.086 / 948.062 | 315.536 / 920.601 | 17.920 / 34.222 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 11.883 | 28.497 | 13.961 | 44.850 | 1388.297 | 13.330 | 53.250 |
| candidate Standard `a867d034` | 11.745 | 8.649 | 1.553 | 26.709 | 1375.062 | 11.549 | 43.891 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 879.870 / 1211.264 | 839.766 / 1134.294 | 43.136 / 68.923 | 485.141 / 1177.551 | 455.163 / 1128.847 | 32.659 / 64.031 |
| candidate Standard `a867d034` | 602.844 / 796.276 | 562.915 / 758.577 | 31.789 / 47.864 | 582.957 / 1222.898 | 555.912 / 1178.345 | 24.104 / 56.997 |

## [150934651914](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651914) · success · [a867d034](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order twin → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `a867d034` | 12.690 | 26.184 | 15.915 | 27.334 | 1378.828 | 11.564 | 43.922 |
| candidate Diagnostics `a867d034` | 12.428 | 25.732 | 13.158 | 27.365 | 1376.062 | 11.627 | 44.203 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `a867d034` | 390.724 / 710.630 | 373.596 / 663.932 | 19.374 / 52.651 | 593.069 / 1636.962 | 567.535 / 1578.174 | 25.168 / 86.646 |
| candidate Diagnostics `a867d034` | 388.182 / 691.869 | 370.220 / 662.905 | 19.054 / 40.448 | 594.614 / 1514.478 | 572.987 / 1473.751 | 25.275 / 66.324 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → twin.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `a867d034` | 10.657 | 7.591 | 0.752 | 27.318 | 1375.938 | 11.517 | 43.875 |
| candidate Diagnostics `a867d034` | 10.511 | 15.135 | 5.210 | 27.380 | 1376.125 | 11.564 | 44.047 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `a867d034` | 317.134 / 445.330 | 299.917 / 423.769 | 16.784 / 24.452 | 511.522 / 1526.877 | 486.850 / 1458.392 | 21.150 / 64.932 |
| candidate Diagnostics `a867d034` | 304.377 / 524.784 | 288.240 / 508.503 | 15.204 / 20.191 | 423.765 / 1284.508 | 402.841 / 1216.416 | 19.563 / 56.847 |

## [150986049943](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049943) · failure · [db44d0ec](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 8.847 | 35.803 | 13.960 | 38.912 | 1388.828 | 13.283 | 53.234 |
| candidate Diagnostics `db44d0ec` | 8.255 | 13.294 | 5.057 | 27.209 | 1376.141 | 11.486 | 43.969 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 360.992 / 892.963 | 335.742 / 854.459 | 26.163 / 42.130 | 345.463 / 1051.876 | 316.947 / 1013.408 | 28.449 / 55.621 |
| candidate Diagnostics `db44d0ec` | 388.083 / 569.149 | 364.192 / 545.292 | 19.832 / 30.814 | 326.667 / 1054.938 | 311.614 / 1002.602 | 18.652 / 38.839 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 9.884 | 29.769 | 14.749 | 36.271 | 1386.734 | 13.377 | 53.312 |
| candidate Diagnostics `db44d0ec` | 8.819 | 16.193 | 8.007 | 27.802 | 1376.766 | 11.330 | 43.828 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 575.082 / 1394.332 | 528.618 / 1313.977 | 41.645 / 71.051 | 422.067 / 1147.505 | 371.157 / 1089.976 | 28.214 / 71.438 |
| candidate Diagnostics `db44d0ec` | 779.496 / 1141.641 | 746.594 / 1068.754 | 32.873 / 64.741 | 359.901 / 932.772 | 331.213 / 889.996 | 19.136 / 42.776 |

## [150986049955](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049955) · failure · [db44d0ec](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order main → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 9.334 | 30.505 | 11.105 | 46.412 | 1388.359 | 13.424 | 53.297 |
| candidate Standard `db44d0ec` | 9.758 | 10.683 | 0.544 | 26.506 | 1378.250 | 11.517 | 43.172 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 427.606 / 1111.785 | 391.916 / 1017.057 | 30.568 / 94.727 | 345.544 / 1153.932 | 324.938 / 1094.641 | 30.291 / 62.349 |
| candidate Standard `db44d0ec` | 393.505 / 1459.591 | 373.647 / 1383.394 | 21.351 / 76.197 | 363.553 / 1238.232 | 346.655 / 1183.293 | 18.237 / 54.940 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → main.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 10.863 | 34.026 | 22.774 | 37.115 | 1388.125 | 13.455 | 52.672 |
| candidate Standard `db44d0ec` | 10.486 | 7.596 | 1.328 | 26.224 | 1375.125 | 11.455 | 43.109 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| main Standard `6090f82c` | 495.829 / 722.445 | 460.237 / 671.260 | 36.814 / 50.840 | 485.042 / 1175.147 | 454.401 / 1126.012 | 34.426 / 57.424 |
| candidate Standard `db44d0ec` | 473.735 / 913.249 | 448.163 / 847.951 | 28.395 / 50.202 | 429.411 / 1256.214 | 407.165 / 1198.773 | 20.787 / 51.085 |

## [150986049964](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049964) · success · [db44d0ec](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order twin → candidate.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `db44d0ec` | 11.912 | 15.560 | 4.540 | 26.630 | 1376.109 | 11.627 | 43.953 |
| candidate Diagnostics `db44d0ec` | 12.767 | 24.501 | 3.738 | 26.865 | 1377.109 | 11.470 | 43.953 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `db44d0ec` | 960.065 / 1370.949 | 907.210 / 1220.711 | 43.148 / 70.315 | 557.454 / 1284.655 | 536.830 / 1217.876 | 23.891 / 61.086 |
| candidate Diagnostics `db44d0ec` | 1068.474 / 1280.753 | 1031.431 / 1224.682 | 46.241 / 70.512 | 609.815 / 1295.389 | 580.340 / 1235.637 | 26.029 / 59.752 |

Command-V, 24 cold and 50 warm. Manifest 6, confirmation. Order candidate → twin.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `db44d0ec` | 10.777 | 13.371 | 1.692 | 26.756 | 1376.156 | 11.611 | 43.922 |
| candidate Diagnostics `db44d0ec` | 11.267 | 30.067 | 12.386 | 26.771 | 1377.188 | 11.486 | 43.969 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| twin Standard `db44d0ec` | 320.255 / 571.137 | 299.762 / 542.261 | 16.686 / 40.120 | 448.407 / 1228.353 | 429.858 / 1194.203 | 21.296 / 46.016 |
| candidate Diagnostics `db44d0ec` | 327.609 / 466.122 | 310.500 / 421.604 | 15.856 / 44.309 | 438.563 / 1221.371 | 418.191 / 1194.698 | 21.975 / 52.333 |

## [150986049990](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049990) · success · [db44d0ec](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

Command-V, 24 cold and 50 warm. Manifest 6, immediate close. Order candidate → previous.

| Arm | Active s/min | Post ms | Idle ms | Footprint | RSS | Unloaded footprint | Unloaded RSS |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| previous Standard `b2012aa8` | 12.807 | 19.455 | 12.709 | 39.053 | 1387.469 | 12.908 | 52.250 |
| candidate Standard `db44d0ec` | 13.314 | 10.106 | 1.344 | 26.490 | 1375.922 | 11.549 | 43.922 |

| Arm | Cold total | Cold helper | Cold outside | Warm total | Warm helper | Warm outside |
| --- |  ---: | ---: | ---: | ---: | ---: | ---: |
| previous Standard `b2012aa8` | 955.645 / 1331.540 | 899.817 / 1282.889 | 45.192 / 68.177 | 667.392 / 1290.506 | 639.450 / 1215.912 | 31.936 / 68.092 |
| candidate Standard `db44d0ec` | 885.685 / 1191.003 | 853.046 / 1100.391 | 40.324 / 74.160 | 733.907 / 1334.672 | 705.148 / 1256.820 | 30.144 / 79.775 |
