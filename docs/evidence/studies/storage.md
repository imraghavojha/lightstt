# History and persistence

[Study guide](../README.md) · [Source, job and measurement formats](../archive/README.md) · [Final verification](../../../VERIFICATION.md)

Read the decision first. Each expandable record links the exact revision to its workflow and individual jobs. Numbers in parentheses after results count retained measurement rows, including partial results. A successful negative control may demonstrate a defect. A failure in a reference, fixture or adverse control still appears as a failure.

## storage

`cloud/lightstt-storage-dec12` · last hosted branch tip [4b58aaa1](https://github.com/imraghavojha/lightstt/commit/4b58aaa1cc8e2a50aa7979c3bb25347d5f45c328)

**Give a recording one immutable backing store.** Reserve anonymous pages for up to 4,096 seconds initially, grow if needed and fall back to an array on mapping failure. Keep bytes alive through helper transfer and WAV output. Tests varied arbitrary Float bit patterns over 2,400 cases, including 1,350 forced mapping failures and 5,720 reallocations. [150634414835](https://github.com/imraghavojha/lightstt/actions/runs/48975031694/job/150634414835) lowered hour-long peak from 605.65 to 221.27 MiB then released to 1.41. [150635850827](https://github.com/imraghavojha/lightstt/actions/runs/48975484979/job/150635850827) measured the longer path with matching capture, transfer and archive lengths. Peak fell from 613.95 to 229.67 MiB, retained footprint after 1.5 s from 613.95 to 9.81 and RSS from 643.26 to 39.48. CPU fell 1,559 to 1,412 ms.

[150640797728](https://github.com/imraghavojha/lightstt/actions/runs/48977035352/job/150640797728) followed up on short-take overhead. Across six matched pairs per duration, 1–17 s input median CPU fell 3.963 to 3.650 ms. One second rose 0.510 to 0.523 ms, three seconds 1.12 to 1.41 and 60 seconds 21.4 to 23.1. Keep the bounded physical storage and prompt release. A large virtual address reservation is different from resident memory.

<details>
<summary>4 revision(s) · 7 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [130c2c30](https://github.com/imraghavojha/lightstt/commit/130c2c304795a239f1b9f5da67f56e6049f3597a) Trial anonymous recording pages with immutable access, immediate release and allocation fault injection `storage` | **[lab 48975031694 · success](https://github.com/imraghavojha/lightstt/actions/runs/48975031694)**<br>[storage · success](https://github.com/imraghavojha/lightstt/actions/runs/48975031694/job/150634414835) (38) |
| [aabb0d3f](https://github.com/imraghavojha/lightstt/commit/aabb0d3f15454035067932df3b84b8a4abd8323b) Share immutable pages with the helper and WAV writer and compare against growing arrays `interactions` `live-cost` `hal` `compare-blocks` | **[lab 48975389439 · success](https://github.com/imraghavojha/lightstt/actions/runs/48975389439)**<br>[live-cost · success](https://github.com/imraghavojha/lightstt/actions/runs/48975389439/job/150635548392) (17)<br>[block-equivalence · success](https://github.com/imraghavojha/lightstt/actions/runs/48975389439/job/150635548549) (63)<br>[interactions · success](https://github.com/imraghavojha/lightstt/actions/runs/48975389439/job/150635548568) (40)<br>[live-audio · success](https://github.com/imraghavojha/lightstt/actions/runs/48975389439/job/150635548795) (166) |
| [73b2deef](https://github.com/imraghavojha/lightstt/commit/73b2deef44ac5e71d309e7247c8d1b4943934d2f) Compare stopped take and cleanup costs after verifying all capture, transfer and archive lengths `storage-release` | **[lab 48975484979 · success](https://github.com/imraghavojha/lightstt/actions/runs/48975484979)**<br>[storage-release · success](https://github.com/imraghavojha/lightstt/actions/runs/48975484979/job/150635850827) (25) |
| [4b58aaa1](https://github.com/imraghavojha/lightstt/commit/4b58aaa1cc8e2a50aa7979c3bb25347d5f45c328) Measure small repeated recordings across six matched pairs per duration `storage-release` | **[lab 48977035352 · success](https://github.com/imraghavojha/lightstt/actions/runs/48977035352)**<br>[storage-release · success](https://github.com/imraghavojha/lightstt/actions/runs/48977035352/job/150640797728) (69) |

</details>

## history

`cloud/lightstt-history-dec12` · last hosted branch tip [ac066056](https://github.com/imraghavojha/lightstt/commit/ac066056201c92aef6d6ea3bca6946c740c1c559)

**Write the same Library more cheaply.** [150605424895](https://github.com/imraghavojha/lightstt/actions/runs/48965874310/job/150605424895) saw about 14.5 ms CPU and 5.58 MiB additional peak to encode 500 ordinary entries. A larger history's cache added 44.6 MiB. LZ4 reached 77.5 MiB in [150607163899](https://github.com/imraghavojha/lightstt/actions/runs/48966436766/job/150607163899). Reject unbounded retention. Authenticate reusable rows against the existing file using SHA-256, compare original spelling exactly, stage atomically and fall back to full encoding on invalidation. [150611136938](https://github.com/imraghavojha/lightstt/actions/runs/48967694099/job/150611136938) reduced ordinary CPU from 20.53 to 3.68 ms and added peak from 5.56 to 1.83 MiB.

**Do not optimize around another platform's numbers.** On macOS [150844655909](https://github.com/imraghavojha/lightstt/actions/runs/49040241771/job/150844655909) contiguous UTF-8 went from 1.81 to 2.01 ms for a typical 500 rows and 7.55 to 9.21 for unique long rows, despite a large Linux gain. [150873735766](https://github.com/imraghavojha/lightstt/actions/runs/49049147064/job/150873735766) found direct byte borrows slower in two of three 500-entry workloads. Authenticating 64 KiB pages in [150879112074](https://github.com/imraghavojha/lightstt/actions/runs/49050786969/job/150879112074) changed CPU from 2.13 to 2.21, 8.42 to 10.09 and 8.95 to 11.91 ms. Reject these changes. Keep damage and replacement checks.

**Recover without deleting someone else's files.** Interleave migration with late writes and cancellation. Stage privately, publish exclusively, preserve unseen files and keep related saves on one volume across reconnection. Three hosted builds failed on the Darwin Progress initializer before [150811821676](https://github.com/imraghavojha/lightstt/actions/runs/49030105861/job/150811821676) passed the 16 move and cancellation schedules including nested paths and collisions, plus saves during volume reappearance. These simulate failure schedules without physically unplugging storage.

<details>
<summary>11 revision(s) · 3 failure, 6 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [571acadd](https://github.com/imraghavojha/lightstt/commit/571acaddcf58e1a43454fdc856d69bba58f7d6cf) Profile serializing 10 to 500 full Library entries, exact cache invalidation and peak footprint `index` | **[lab 48965874310 · success](https://github.com/imraghavojha/lightstt/actions/runs/48965874310)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/48965874310/job/150605424895) (33) |
| [ed7cea50](https://github.com/imraghavojha/lightstt/commit/ed7cea5089f72990941e4ff7e28f0d861e9b1ca4) Stream atomic index writes and bound reuse on both compressible and unique histories `index` | **[lab 48966436766 · success](https://github.com/imraghavojha/lightstt/actions/runs/48966436766)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/48966436766/job/150607163899) (51) |
| [9ec47203](https://github.com/imraghavojha/lightstt/commit/9ec47203f378b6e2b656de04030b7bfdb4d15fc8) Interleave late writes and cancellation with Library migration, preserving each independent file `migration` | **[lab 49028732400 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49028732400)**<br>[migration · failure · compiler FolderCopy.swift:52](https://github.com/imraghavojha/lightstt/actions/runs/49028732400/job/150807390487) |
| [a9345bd0](https://github.com/imraghavojha/lightstt/commit/a9345bd0043974c04edad5244b3f5bedf59d1fa6) Stage Library moves privately, publish exclusively and keep cancellation away from user-created paths `migration` | **[lab 49028915135 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49028915135)**<br>[migration · failure · compiler FolderCopy.swift:52](https://github.com/imraghavojha/lightstt/actions/runs/49028915135/job/150807958420) |
| [b3bb881f](https://github.com/imraghavojha/lightstt/commit/b3bb881ffb9b72531eec9911f393954e9f807727) Preserve unseen Library files and keep related saves together across drive recovery `migration` | **[lab 49029347247 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49029347247)**<br>[migration · failure · compiler FolderCopy.swift:52](https://github.com/imraghavojha/lightstt/actions/runs/49029347247/job/150809355439) |
| [02c76913](https://github.com/imraghavojha/lightstt/commit/02c769132d03656bfd7eb8b27661c08ca1922eac) Initialize scripted Progress through the Darwin designated initializer `migration` | **[lab 49030105861 · success](https://github.com/imraghavojha/lightstt/actions/runs/49030105861)**<br>[migration · success](https://github.com/imraghavojha/lightstt/actions/runs/49030105861/job/150811821676) (19) |
| [ea6409e5](https://github.com/imraghavojha/lightstt/commit/ea6409e52d60415f5db298f23aad831f4d009e48) Align Library trials to calibrated measurements and volume ownership checks | No separate hosted run |
| [b04daee5](https://github.com/imraghavojha/lightstt/commit/b04daee5c5685ab6dcbc113134942cb7faa97f50) Use contiguous UTF-8 for exact history spelling, with independent damaged index and replacement checks `library-index` | **[lab 49040241771 · success](https://github.com/imraghavojha/lightstt/actions/runs/49040241771)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/49040241771/job/150844655909) (99) |
| [ab46eca9](https://github.com/imraghavojha/lightstt/commit/ab46eca9167533231596be6da902804a1d3f869f) Align verified index trials with 994d1a7 | No separate hosted run |
| [ea674440](https://github.com/imraghavojha/lightstt/commit/ea674440965c970fdf4679aa27919f4e92e3d130) Measure direct verified byte borrows across 60 independent fixed-size Library saves `index-pair` | **[lab 49049147064 · success](https://github.com/imraghavojha/lightstt/actions/runs/49049147064)**<br>[index-pair · success](https://github.com/imraghavojha/lightstt/actions/runs/49049147064/job/150873735766) (99) |
| [ac066056](https://github.com/imraghavojha/lightstt/commit/ac066056201c92aef6d6ea3bca6946c740c1c559) Compare bounded 64 KiB page authentication with per-record digests on repeated Library commits `index-pair` | **[lab 49050786969 · success](https://github.com/imraghavojha/lightstt/actions/runs/49050786969)**<br>[index-pair · success](https://github.com/imraghavojha/lightstt/actions/runs/49050786969/job/150879112074) (99) |

</details>

## rollover

`cloud/lightstt-rollover-dec12` · last hosted branch tip [40dbd21b](https://github.com/imraghavojha/lightstt/commit/40dbd21b8423ba428f956f983c2e4f01a0a0bd16)

**Delete only after a matching durable save.** The tests in [c3c96f4a](https://github.com/imraghavojha/lightstt/commit/c3c96f4affc8b13690a123a392cf25354dc686db) exposed orphaned startup recordings and early cleanup when index replacement failed. Defer removal until the saved snapshot and final startup set agree, reject unsafe paths and cover failed writes.

**Bound the cost of proving reuse.** [150781339695](https://github.com/imraghavojha/lightstt/actions/runs/49020688812/job/150781339695) measured 8.99 to 11.42 ms per save for whole-block hashing at 500 large entries. Reject. Include front insertion and the next copy-on-write edit in the comparison. [150787044910](https://github.com/imraghavojha/lightstt/actions/runs/49022440192/job/150787044910) measured ordinary 500-entry CPU of 18.85 ms for full encoding, 2.75 for row reuse and 2.40 with inline fixed-size digests and a shared snapshot. Added peaks were 5.70, 1.87 and 1.53 MiB. At ten records the last change cost 0.283 to 0.286 ms. Retain the latter design and a full-encode fallback.

<details>
<summary>6 revision(s) · 4 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [c3c96f4a](https://github.com/imraghavojha/lightstt/commit/c3c96f4affc8b13690a123a392cf25354dc686db) Reproduce orphaned startup recordings and early deletion on failed Library saves | No separate hosted run |
| [8db7fb75](https://github.com/imraghavojha/lightstt/commit/8db7fb75065032203960af1f083ef74ca637a954) Hold recording removals until a durable matching index and the final startup set, reject unsafe paths | No separate hosted run |
| [16f12e01](https://github.com/imraghavojha/lightstt/commit/16f12e010c047b0c6d8d0842d23dad57780ee717) Measure authenticating bounded blocks once instead of hashing every unchanged history row `library-index` | **[lab 49020688812 · success](https://github.com/imraghavojha/lightstt/actions/runs/49020688812)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/49020688812/job/150781339695) (51) |
| [481d6551](https://github.com/imraghavojha/lightstt/commit/481d65517d5e3793b2fe858c559a9215341e0318) Measure value digests and sharing the last immutable history snapshot instead of copying every full entry `library-index` | **[lab 49021896921 · success](https://github.com/imraghavojha/lightstt/actions/runs/49021896921)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/49021896921/job/150785256306) (51) |
| [71869d86](https://github.com/imraghavojha/lightstt/commit/71869d86b8f0e0d265e5eee158612c1e5393f547) Count front insertion and copy-on-write through small, full and overlarge rows `library-index` | **[lab 49022138222 · success](https://github.com/imraghavojha/lightstt/actions/runs/49022138222)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/49022138222/job/150786051976) (81) |
| [40dbd21b](https://github.com/imraghavojha/lightstt/commit/40dbd21b8423ba428f956f983c2e4f01a0a0bd16) Test fixed-size SHA-256 storage without per-record Swift objects or the CryptoKit runtime `library-index` | **[lab 49022440192 · success](https://github.com/imraghavojha/lightstt/actions/runs/49022440192)**<br>[library-index · success](https://github.com/imraghavojha/lightstt/actions/runs/49022440192/job/150787044910) (81) |

</details>
