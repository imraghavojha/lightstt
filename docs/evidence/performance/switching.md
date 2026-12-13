# Model handoff and delayed delivery

[Handoff](../../../VERIFICATION.md) · [Earlier helper trials](../studies/models.md) · [Release comparisons](README.md)

These optimized [app exercises](../../../Tests/Hosted/InteractionExercise.swift) use AppKit menus, real child processes with installed Parakeet V3 and Tiny EN, one generated file input and a hosted clipboard. Each rotation checks the selected model, complete text against standalone inference, one write, a unique entry and exact saved PCM. Selecting another model after Stop must leave the submitted take on the frozen model. The test waits for the selected next model. A second set of actions reprocesses one item in place. The [external observer](../../../scripts/hosted/rotations.py) independently reads the files, process tree and accumulated [child counters](../../../scripts/lab/children.c).

Times end when the fixture checked the clipboard and Library or the selected model was ready. This includes polling and file verification. These observations **do not measure visible insertion**. A long wait for a new model is a real cost and a passing state check does not make that switch instantaneous. New and repeat observations come from different requests. Process scans and peaks are lower bounds. These jobs ran on different VMs, so use the [same-machine alternation experiment](../studies/models.md#burst) for the decision to coalesce speculative loads.

The [focus stall](../../../Tests/Hosted/DeliveryStall.swift) holds an explicitly controlled reply. This tests cancellation and fallback in the app when an editor is unresponsive. The initial exercise separately terminates a real helper and recovers the failed take. The virtual routes in this exercise test selection policy. For independently observed samples see the [capture results](input.md).

## [150907699826](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699826) · success · [c74c77011845](https://github.com/imraghavojha/lightstt/commit/c74c770118457fd51225afc4f6dda7eb6573a828)

The job first exercises model changes, cancel, child failure and retry. Then it uses a fresh session for each of rotation, reprocessing and stalled focus.

1,000 cancellation cycles, 1 injected engine exit, 1 successful recovery, 4 exact saved entries, 2 rewrites and 0 leftover children.

40 model handoffs verified. The sampler observed 54 worker PIDs in 4,885 scans, up to 1 at once. There were 0 exits between enumeration and sampling, and 0 surviving observed children at quit. A very short worker can evade enumeration. Child accounting includes reaped workers.

| When selection changed | Takes | Stop to checked result p50 / p95 ms | Stop to next ready p50 / p95 ms | Largest sampled total footprint MiB | Largest sampled total RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before Start | 8 | 1324.09 / 1543.52 | 1324.12 / 1543.53 | 171.57 | 1314.55 |
| Recording | 8 | 2079.97 / 6713.09 | 2079.99 / 6713.11 | 172.07 | 1314.67 |
| After Stop | 8 | 1287.64 / 2499.38 | 2056.67 / 2811.70 | 171.93 | 1314.77 |
| During write | 8 | 1096.00 / 1870.25 | 2121.08 / 2667.88 | 171.60 | 1314.52 |
| Rapid replacement | 8 | 1107.47 / 1411.92 | 1107.51 / 1411.94 | 171.71 | 1314.62 |
| All | 40 | 1268.30 / 3326.50 | 1512.39 / 3326.57 | 172.07 | 1314.77 |

Costs are cumulative through the final settled checkpoint. File setup, model preparation and other work in this session count. Values exclude process termination after this checkpoint.

| Account | CPU ms | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: |
| App | 5,486.906 | 6013 | 3329 |
| Current helper | 947.302 | 2 | 2 |
| Retired helpers | 74,567.336 | 162 | 87 |
| Combined | 81,001.544 | 6177 | 3418 |

Reprocessing checked 20 replacements of one saved item. The fixture observed 11 workers across 614 scans with 0 sampling races and 0 surviving children. Each request retains identity and the original audio and leaves the clipboard unchanged. New selection and repeat alternate. Each subgroup has 10 observations.

| Reprocess | Completion p50 / p95 ms | Ready p50 / p95 ms | CPU ms over ten operations | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| New selection | 1543.07 / 5055.33 | 1543.23 / 5057.11 | 16199.40 | 366.00 | 131.00 |
| Repeat | 619.95 / 1016.89 | 620.08 / 1017.01 | 7317.79 | 139.00 | 59.00 |

The delayed focus check cancelled three takes with no writes to the clipboard or history, saved one timed-out take to the Library, then copied the fifth. Both retained recordings matched the fixture. One helper remained available through the attempts and none survived quit. The fixture verified PCM release at each of its four lease checkpoints. It does not paste into an external editor.

## [150916309082](https://github.com/imraghavojha/lightstt/actions/runs/49062232072/job/150916309082) · success · [8db658c08d1c](https://github.com/imraghavojha/lightstt/commit/8db658c08d1ca6c9cc110bed28a5b049f0277012)

The job first exercises model changes, cancel, child failure and retry. Then it uses a fresh session for each of rotation, reprocessing and stalled focus.

1,000 cancellation cycles, 1 injected engine exit, 1 successful recovery, 4 exact saved entries, 2 rewrites and 0 leftover children.

40 model handoffs verified. The sampler observed 53 worker PIDs in 4,771 scans, up to 1 at once. There were 0 exits between enumeration and sampling, and 0 surviving observed children at quit. A very short worker can evade enumeration. Child accounting includes reaped workers.

| When selection changed | Takes | Stop to checked result p50 / p95 ms | Stop to next ready p50 / p95 ms | Largest sampled total footprint MiB | Largest sampled total RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before Start | 8 | 1199.49 / 4262.23 | 1199.50 / 4262.24 | 171.66 | 1314.64 |
| Recording | 8 | 2055.21 / 3639.59 | 2055.23 / 3639.60 | 172.08 | 1314.88 |
| After Stop | 8 | 1180.06 / 4630.16 | 2119.00 / 5014.32 | 171.74 | 1314.88 |
| During write | 8 | 969.62 / 1123.70 | 1768.75 / 2411.96 | 171.68 | 1250.12 |
| Rapid replacement | 8 | 931.49 / 1181.51 | 931.51 / 1181.52 | 171.75 | 1314.77 |
| All | 40 | 1112.62 / 3639.59 | 1418.41 / 3639.60 | 172.08 | 1314.88 |

Costs are cumulative through the final settled checkpoint. File setup, model preparation and other work in this session count. Values exclude process termination after this checkpoint.

| Account | CPU ms | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: |
| App | 4,645.489 | 5938 | 3151 |
| Current helper | 970.160 | 2 | 1 |
| Retired helpers | 69,558.298 | 151 | 94 |
| Combined | 75,173.947 | 6091 | 3246 |

Reprocessing checked 20 replacements of one saved item. The fixture observed 11 workers across 508 scans with 0 sampling races and 0 surviving children. Each request retains identity and the original audio and leaves the clipboard unchanged. New selection and repeat alternate. Each subgroup has 10 observations.

| Reprocess | Completion p50 / p95 ms | Ready p50 / p95 ms | CPU ms over ten operations | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| New selection | 1223.87 / 2169.71 | 1223.97 / 2169.78 | 9198.38 | 292.00 | 156.00 |
| Repeat | 600.58 / 914.94 | 600.81 / 915.15 | 6589.35 | 147.00 | 62.00 |

The delayed focus check cancelled three takes with no writes to the clipboard or history, saved one timed-out take to the Library, then copied the fifth. Both retained recordings matched the fixture. One helper remained available through the attempts and none survived quit. The fixture verified PCM release at each of its four lease checkpoints. It does not paste into an external editor.

## [150934651870](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651870) · success · [a867d0340da7](https://github.com/imraghavojha/lightstt/commit/a867d0340da7007383f6df402082e951fba3e55b)

The job first exercises model changes, cancel, child failure and retry. Then it uses a fresh session for each of rotation, reprocessing and stalled focus.

1,000 cancellation cycles, 1 injected engine exit, 1 successful recovery, 4 exact saved entries, 2 rewrites and 0 leftover children.

40 model handoffs verified. The sampler observed 59 worker PIDs in 4,499 scans, up to 1 at once. There were 0 exits between enumeration and sampling, and 0 surviving observed children at quit. A very short worker can evade enumeration. Child accounting includes reaped workers.

| When selection changed | Takes | Stop to checked result p50 / p95 ms | Stop to next ready p50 / p95 ms | Largest sampled total footprint MiB | Largest sampled total RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before Start | 8 | 897.38 / 1811.90 | 897.39 / 1811.93 | 171.72 | 1314.50 |
| Recording | 8 | 1450.97 / 2536.49 | 1450.97 / 2536.50 | 172.13 | 1314.64 |
| After Stop | 8 | 833.63 / 1193.05 | 1445.69 / 1884.23 | 171.71 | 1314.72 |
| During write | 8 | 852.71 / 3873.14 | 1710.88 / 4175.93 | 171.72 | 1314.47 |
| Rapid replacement | 8 | 851.57 / 1316.01 | 851.58 / 1316.02 | 171.75 | 1314.66 |
| All | 40 | 880.75 / 2116.20 | 1208.14 / 2261.86 | 172.13 | 1314.72 |

Costs are cumulative through the final settled checkpoint. File setup, model preparation and other work in this session count. Values exclude process termination after this checkpoint.

| Account | CPU ms | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: |
| App | 4,724.923 | 5811 | 3349 |
| Current helper | 830.239 | 1 | 1 |
| Retired helpers | 47,611.662 | 136 | 87 |
| Combined | 53,166.825 | 5948 | 3437 |

Reprocessing checked 20 replacements of one saved item. The fixture observed 11 workers across 540 scans with 0 sampling races and 0 surviving children. Each request retains identity and the original audio and leaves the clipboard unchanged. New selection and repeat alternate. Each subgroup has 10 observations.

| Reprocess | Completion p50 / p95 ms | Ready p50 / p95 ms | CPU ms over ten operations | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| New selection | 1107.95 / 1864.67 | 1108.06 / 1864.88 | 8347.87 | 284.00 | 140.00 |
| Repeat | 548.99 / 852.45 | 549.11 / 852.57 | 6491.41 | 139.00 | 59.00 |

The delayed focus check cancelled three takes with no writes to the clipboard or history, saved one timed-out take to the Library, then copied the fifth. Both retained recordings matched the fixture. One helper remained available through the attempts and none survived quit. The fixture verified PCM release at each of its four lease checkpoints. It does not paste into an external editor.

## [150986049956](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049956) · success · [db44d0ec6a4c](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5)

The job first exercises model changes, cancel, child failure and retry. Then it uses a fresh session for each of rotation, reprocessing and stalled focus.

1,000 cancellation cycles, 1 injected engine exit, 1 successful recovery, 4 exact saved entries, 2 rewrites and 0 leftover children.

40 model handoffs verified. The sampler observed 59 worker PIDs in 4,474 scans, up to 1 at once. There were 0 exits between enumeration and sampling, and 0 surviving observed children at quit. A very short worker can evade enumeration. Child accounting includes reaped workers.

| When selection changed | Takes | Stop to checked result p50 / p95 ms | Stop to next ready p50 / p95 ms | Largest sampled total footprint MiB | Largest sampled total RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before Start | 8 | 855.56 / 3316.25 | 855.57 / 3316.26 | 172.41 | 1311.92 |
| Recording | 8 | 1465.65 / 4701.85 | 1465.65 / 4701.86 | 172.35 | 1314.42 |
| After Stop | 8 | 821.52 / 1805.38 | 1680.37 / 2030.07 | 172.25 | 1314.58 |
| During write | 8 | 763.35 / 1321.47 | 1529.44 / 2083.54 | 172.36 | 1311.62 |
| Rapid replacement | 8 | 854.71 / 1391.41 | 854.72 / 1391.42 | 172.44 | 1312.08 |
| All | 40 | 867.08 / 2214.73 | 1163.22 / 2214.74 | 172.44 | 1314.58 |

Costs are cumulative through the final settled checkpoint. File setup, model preparation and other work in this session count. Values exclude process termination after this checkpoint.

| Account | CPU ms | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: |
| App | 3,855.829 | 5846 | 3326 |
| Current helper | 551.993 | 1 | 1 |
| Retired helpers | 45,542.149 | 147 | 87 |
| Combined | 49,949.971 | 5994 | 3414 |

Reprocessing checked 20 replacements of one saved item. The fixture observed 11 workers across 499 scans with 0 sampling races and 0 surviving children. Each request retains identity and the original audio and leaves the clipboard unchanged. New selection and repeat alternate. Each subgroup has 10 observations.

| Reprocess | Completion p50 / p95 ms | Ready p50 / p95 ms | CPU ms over ten operations | Interrupt wakes | Package wakes |
| --- | ---: | ---: | ---: | ---: | ---: |
| New selection | 1219.96 / 2393.57 | 1220.06 / 2393.71 | 9481.68 | 258.00 | 133.00 |
| Repeat | 541.75 / 886.20 | 542.02 / 886.31 | 6330.38 | 156.00 | 45.00 |

The delayed focus check cancelled three takes with no writes to the clipboard or history, saved one timed-out take to the Library, then copied the fifth. Both retained recordings matched the fixture. One helper remained available through the attempts and none survived quit. The fixture verified PCM release at each of its four lease checkpoints. It does not paste into an external editor.

## Installation and asset checks

The [CLI repair fixture](../../../scripts/hosted/install.py) in [150986049934](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049934) · success started with an incomplete model directory in a fresh VM. Both Parakeet 110M and V3 rejected inference. The CLI downloaded a replacement and left no staging or backup directory. Repeating installation preserved the directory inode. A second inference produced identical nonempty output. This covers installation, repair and reuse for generated file audio. It does not measure pronunciation quality, microphone pickup or an upgrade over a personal model store.

The separate [asset check](../../../scripts/lab/AssetCost.swift) uses one-byte placeholder files and an earlier [frozen implementation](../../../Tests/Controls/LocalModelAssets.original.txt). It tests early rejection of malformed layouts and the cost of checking the expected files, without load or inference. The middle variant keeps URL construction for each file. All three must agree on the expected result before timing. Cells show median thread CPU microseconds per probe across six permutations of 500 calls each. These small costs are **part of** normal operations. Do not add them to the paired CPU totals.

| Job | Layout | Frozen µs | URL variant µs | Current µs | Frozen to current |
| --- | ---: | ---: | ---: | ---: | ---: |
| [150907699960](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699960) · success | Absent | 5.670 | 5.676 | 4.090 | -27.9% |
| [150907699960](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699960) · success | Empty | 5.628 | 5.645 | 11.348 | +101.6% |
| [150907699960](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699960) · success | Parakeet V3 | 87.123 | 79.621 | 24.586 | -71.8% |
| [150907699960](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699960) · success | Imported | 44.232 | 37.598 | 16.998 | -61.6% |
| [150907699960](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699960) · success | Canary | 114.405 | 109.840 | 25.915 | -77.3% |
| [150907699960](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699960) · success | Missing last weight | 123.146 | 121.903 | 27.456 | -77.7% |
| [150934651871](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651871) · success | Absent | 6.681 | 6.851 | 4.836 | -27.6% |
| [150934651871](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651871) · success | Empty | 6.644 | 6.649 | 13.044 | +96.3% |
| [150934651871](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651871) · success | Parakeet V3 | 113.145 | 92.635 | 26.674 | -76.4% |
| [150934651871](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651871) · success | Imported | 49.189 | 35.937 | 17.200 | -65.0% |
| [150934651871](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651871) · success | Canary | 137.936 | 111.863 | 43.912 | -68.2% |
| [150934651871](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651871) · success | Missing last weight | 149.411 | 106.475 | 37.685 | -74.8% |
| [150986049975](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049975) · success | Absent | 6.035 | 6.159 | 4.737 | -21.5% |
| [150986049975](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049975) · success | Empty | 7.519 | 7.498 | 19.732 | +162.4% |
| [150986049975](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049975) · success | Parakeet V3 | 138.240 | 121.628 | 35.950 | -74.0% |
| [150986049975](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049975) · success | Imported | 76.308 | 59.274 | 29.860 | -60.9% |
| [150986049975](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049975) · success | Canary | 165.027 | 131.595 | 47.474 | -71.2% |
| [150986049975](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049975) · success | Missing last weight | 154.722 | 135.162 | 31.275 | -79.8% |

One case consistently became more expensive. An existing **empty** directory took 7.519 → 19.732 µs per check on the release guest. The frozen code can fail the first full-path vocabulary check. The [current implementation](../../../Sources/LightTTSCore/LocalModelAssets.swift) opens the directory, probes the missing name relative to it and closes the descriptor. This explains why the extra setup can be unfavorable when there is only one lookup. A missing directory returned sooner on all three hosts. A complete V3 layout took 138.240 → 35.950 µs on the final guest. Keeping one directory open lets the app check several files against a consistent directory across path replacement. That property and the common installed case justify accepting the 12 µs empty-directory penalty. This is my judgment. The timings cannot establish the effect on a whole model switch.
