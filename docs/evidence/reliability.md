# What the randomized checks establish

[Handoff](../../VERIFICATION.md) · [Full job audit](checks.md) · [Checks by user flow](../../CHECKS.md) · [Mac results and remaining blockers](findings.md)

**No unexplained failure was observed in these simulated campaigns** on the [exact release source](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5). The [Ubuntu job](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049466) exercised the production recording and runtime policies with synthetic inputs. It failed on any unexpected effect, wrong owner, disagreement with the oracle or timeout. It included intentional faults. The three suites have different workloads and can exercise overlapping transitions. Do not add the counts to claim a larger number of independent field trials. The native long runs have separate outcomes.

| Reproducible campaign | Coverage | Observations |
|---|---|---|
| [Independent oracle](../../Tests/Portable/InteractionOracle.swift) | 100,000 unique sequences, 5,300,000 events | 805,514 starts, 284,036 stops, 113,491 faults and 179,699 writes. The observer must agree on effects and state. |
| [Multiple takes per sequence](../../Tests/Journeys/Run.swift) | 100,000 unique plans, 399,966 takes | 711,535 input attempts, 241,156 drains, 1,164,585 clock changes, 482,746 simulated helper lifetimes, 205,903 inference requests. |
| [Two players](../../scripts/players/Overlaps.swift) | 100,000 five-take sequences, two independently controlled players | 338,771 observed pauses, 31,432 observed resumes and 218,751 expected pause failures. Multiple pauses can occur per take. Ownership can transfer or lapse before a final stop. |

A plan uses the actual capture, processing, deadline, cancellation, ownership and history decision logic with controlled devices, playback, focus, helpers, writes and time. It checks individual outcomes, stale and repeated drains, owner release, legal expiry and shutdown. Each plan ends with one successful copy, then advances the clock and verifies no residual deadlines or leaked service owner. One copy is the planned success count. Duplicate and post-cancellation effects would fail the count. A broken helper can still require a durable recovery entry. A later user copy must be preserved.

## Distribution of the compound plans

The ordering follows [the scenario enum](../../Tests/Journeys/Plan.swift). The totals reconcile to 135,248 delivery outcomes, 170,605 history entries, 17,623 interrupted takes requiring separate recovery and 100,000 successful copies. The totals are different by design. No missing sample or cancelled operation was recoded as a successful delivery.

| Scenario | Takes | Scenario | Takes |
|---|---:|---|---:|
| Permission denied | 17,606 | Cancel during drain | 17,639 |
| Cancel during opening | 17,708 | Cancel during load | 17,585 |
| Permission timeout | 17,650 | Broken helper | 17,695 |
| Wrong route | 17,595 | Late helper | 17,662 |
| Cancel while recording | 17,669 | Cancel during inference | 17,624 |
| Disconnect | 17,623 | Cancel during focus | 17,674 |
| No input progress | 17,676 | User replaced clipboard | 17,569 |
| Digital silence | 17,668 | Clipboard write failure | 17,679 |
| Drain timeout | 17,644 | Successful recovery take | 100,000 |

## Do the checks catch broken code?

The test-only [mutation program](../../scripts/mutations.py) builds a temporary source tree with one deliberate defect per binary. A compile error, a successful run or an unexpected crash message fails the control. All 37 defects were rejected at their intended invariant. The separate [compound mutations](../../scripts/journey-mutations.py) caught all eight changes below. Seed zero identifies the deterministic handoff cases that run before randomized plans.

| Component | First failing seed | Take | Detected invariant |
|---|---:|---:|---|
| LiveCapture.swift | 0 | 0 | event for a replaced recording |
| RecordingLifecycle.swift | 0 | 0 | late authorization |
| StoppedTake.swift | 1 | 4 | lost or duplicate history |
| TakeProcessor.swift | 4 | 1 | unexpected processing failure |
| CaptureService.swift | 1 | 2 | second or late drain |
| TranscriptionService.swift | 2 | 3 | deferred model was lost |
| CaptureContracts.swift | 1 | 4 | lost capture timing evidence |
| MediaPauseSession.swift | 3 | 4 | resume unobserved |

<details>
<summary>All 37 intentional policy faults detected by the portable test</summary>

1. overrode manual transport before Pause
2. unowned Play after premature notification
3. oracle lifecycle
4. retired opening timer fired
5. unbounded insertion
6. wall clock changed take
7. lost held shortcut progress
8. unbounded queued meter
9. previous meter reached a new observer
10. failed capture path repeated
11. late playback trace lost operation identity
12. signal storm evicted recent history
13. false paste confirmation
14. accepted a partially writable device
15. claimed mute on a new channel
16. overwrote user volume
17. overrode a player change during lookup
18. another player took the remote pause
19. played from a stale snapshot
20. repeated a remote Play after a lost reply
21. remote item replacement ignored
22. resume reported without readback
23. headset profile rejected too early
24. wrong microphone accepted
25. duplicate publication
26. overwrote newer clipboard
27. duplicate claim
28. release stopped another take
29. changed item while awaiting paused reply
30. unintended or missing resume
31. claimed a manual pause
32. played after a manual change
33. unobserved pause
34. reused a superseded pause after rapid restart
35. played after restart during player discovery
36. paused after cancellation during player discovery
37. issued a second Play after a lost reply

</details>

The same job rejected 17 architecture violations, work inserted in the audio callback, additional diagnostic fields, four package changes, eight invalid CPU controls and 50 bad delivery markers. It passed 1,037 audio segmentation, normalization and WAV cases, 407 asset checks and the empty-file mutation. It checked 100,000 protocol fragment patterns and 102 framing faults with recovery, plus 79 real downloader exit cases with cancellation and reaping. The [memory job](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049343) first required its leak detector to catch an intentional reference cycle. It also ran 100,000 capture lifetimes and all 115 runtime tests under Thread Sanitizer in 9.95 seconds of test time for the latter. The ordinary Linux suite exercised those 115 tests in 8.78 seconds. Both reported zero failures. These checks exercise Swift, C and test subprocesses on Linux. They cannot discover AppKit retention or physical HAL timing faults by themselves.

### A separate mutation control can fail on timing

The release [hosted Linux run](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049466) passed the unmodified full script. The blocked-permission mutation reached its 300 ms timeout in both player cases (300,103 and 300,096 µs), and the normal adapter returned in 31 and 77 µs. **One local invocation failed** the mutation test because the consumer could cancel before it began waiting. The real adapter passed both local orders. See the [schedule, independent reproduction and unchanged retry](archive/permission-order.md). A local shell exit counts even though this happened before the large randomized campaigns. Neither randomized coverage nor the green hosted check removes this source of nondeterminism.

## The ordinary Mac job

The [arm64 macOS 26 job](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049347) on Xcode 26.6 and Apple Swift 6.3.3 completed **195 XCTest cases with zero failures or skips**. The individual successful records contained 195 distinct case names, matching the suite summary. The [earlier run](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651382) had the same result. The subsequent runner banner for zero Swift Testing cases is a separate framework. The full workflow also built the app, passed formatting and ran the helper on a Daniel voice file. The [stricter default voice comparison](findings.md) is a separate check.

Outside XCTest the Mac job repeated the portable campaigns, including the exact 399,966-take distribution above. It also passed the 500-entry Library, atomic save failure, startup race, file cleanup and reconnected volume cases. Its 79 download exit paths included cancellation and process reaping, with a reported maximum of 1,059 ms. It caught the empty asset mutant and 40 signal controls for signature, swap, dropout and length faults. The [journal](tracing.md) checks exercised rotation, interrupted writes, storage errors, file-link rejection, exact drops, stop and erase. These checks share the same job and count once in the job audit.

## Reproduce on Linux

On the [first full run after simplification](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934651376) I repeated the entire `scripts/verify-linux.sh` sequence in a detached local checkout of `a867d0340da7`. It completed successfully. The 52 selected output lines matched hosted Ubuntu in both directions. The set comprised all 45 rejected policy and compound mutations, all `PASS` records containing `100000`, the input attempt counters and the final Linux status. The [local summary](archive/local-runs.jsonl) calls this run `clean-final`. Timings and compiler warnings are outside that comparison.

On the **release checkout** of `db44d0ec6a4c`, Swift 6.1.2 on x86-64 Linux, I recorded the [first failed attempt](archive/permission-order.md) and reran the identical full script in a second fresh checkout. This invocation passed, including 115 tests with zero failures, all 45 policy and compound mutations, the preflight controls, recovery and trace privacy tests. [Local results](archive/local-runs.jsonl) retain both `release-clean` and `release-clean-2`. For the latter, I compared the same records as in the first post-cleanup validation plus the line of request, delivery, archive and interrupted-take totals. All **53 of 53** matched the release Ubuntu job. The following comparison uses the local suite log and the plain job log, with GitHub timestamp prefixes removed.

```sh
pattern='^(Rejected mutation|PASS .*100000|Verified [0-9]+ input attempts|PASS all Linux checks|Checked [0-9]+ requests)'
grep -E "$pattern" local.log | LC_ALL=C sort > local-counts
grep -E "$pattern" hosted.log | LC_ALL=C sort > hosted-counts
test "$(wc -l <local-counts)" -eq 53 && cmp local-counts hosted-counts
```

Use the [prerequisites](../../CHECKS.md) and a complete checkout. The short seed commands narrow a failure. The full command includes the mutation campaigns. The memory and race checks are the separate hosted sanitizer job.

```sh
scripts/portable.sh --seed 1
scripts/players/overlaps.sh 1
scripts/journeys.sh --seed 4
scripts/verify-linux.sh
scripts/verify-memory.sh
scripts/runtime-tests.sh --sanitize thread
```

For a field failure, open the export in the [offline viewer](../DIAGNOSTICS.md). Locate the first unexpected stage and its preceding state. Recreate **that event order** in a deterministic fixture using anonymous synthetic data. The recent-events ring also has a [policy replay path](../../CHECKS.md). A replay cannot restore missing device timing, a desktop or a real media player's internal state. Keep the exported file out of the repository and off public runners.
