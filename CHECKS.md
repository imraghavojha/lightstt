# Checking LightSTT

Start with a full checkout of this branch. The package, app executable and many preferences still use the name LightTTS. See [design research](docs/RESEARCH.md) and [model checks](docs/MODELS.md).

## Linux

Use Swift 6, Python 3.10 or later, Node 22 or later, Bash, Git, a C compiler and the OpenSSL development headers. Run the same entry point as Ubuntu Actions.

```sh
scripts/verify-linux.sh
```

The suite builds local sources using SwiftPM and swiftc. It needs the pinned main revision in Git for archive parity. It needs no model downloads, developer credentials, network, displays or audio devices. The standalone runtime package excludes the AppKit pasteboard item on Linux. The native job builds and tests the complete package.

* `scripts/portable.sh --mutate` checks transitions and deadlines, then compares 100,000 generated interactions with an independent oracle. Each injected source defect must compile and fail the intended check. A compile error or timeout cannot satisfy it. Replay with `scripts/portable.sh --seed 934` or pass a minimized comma-separated event list to `--trace`.
* `scripts/players/overlaps.sh` exercises 100,000 distinct five-take overlaps using two simulated players with independent commands and state observations. Pass a seed from 1 to 100000 to replay a failure. It also runs inside the portable suite.
* `scripts/journeys.sh --mutate` runs a separate 100,000-sequence campaign through LiveCapture, the runtime services, stopped take and processor with controlled device, player, clock, model and insertion ports. It ends every sequence with a recovery. Replay with `scripts/journeys.sh --seed 934`. A journey contains multiple recordings. Neither count describes physical device testing.
* `scripts/runtime-tests.sh --filter InsertionServiceTests` narrows the runtime tests. The full Linux command also checks architecture violations, real child processes, PCM sharing, storage growth and fallback, model files, the history writer and signal recognition. Negative controls include lost releases, stale completions, unexpected resume, duplicate commit, invalid assets, missing frames and switched tones.

The `[raw-continuity]` job reads 40 virtual signals each through direct input, forced format fallback and forced open failure with fallback. It requires a driver witness before the HAL render callback, raw clock and phase continuity, the original signal checks, an exact comparison with immutable input packets and detection of an intentional bit error. The driver can experience scheduling gaps on the hosted VM. Read `signals.source` for driver counts, `signals.raw` for packet counts and `signals.take` for the signal checks. A single break fails the job.

The macOS clipboard study uses a uniquely named board, a separate seeder and an independent reader. `[board-pool]` compares the release of temporary objects between representations against the prior rollback code. `[board-stages]` adds heap and process counters. `[board-heap]` repeats 12 cycles per layout and allocator setting. `[rollback]` interrupts the write at each ownership boundary. These are separate from tests that paste into actual hosted applications.

## What owns each effect

| Flow | State and observable evidence | Reproduction |
| --- | --- | --- |
| Press, overlap, release, cancel, restart | RecordingTriggerRouter binds release to the matching press. RecordingLifecycle owns one deadline and validates the generation after publishing each phase. LiveCapture seals and drains the matching input, including media ownership. RecordingSession rejects a second delivery claim. | RecordingPublicationTests, seven synchronous restart cases in CaptureHandoff, portable transitions and oracle, journeys, native hotkeys and `[spaces]` |
| Select a microphone | InputCatalogue resolves the same choices for Settings and the menu. An empty ID follows the system. A pin survives absence. Mid-take preferences apply to the next recording. DeviceInput or AUHAL confirms the actual device. | InputDeviceChoicesTests, `[picker]`, `[picker-signals]`, `[hal]`, `[profile]`, `[rate]` |
| Get samples, handle silence, disconnect | InputSession separates permission, route, sample arrival and signal. Gray means waiting, orange means receiving silence and white means signal. The watchdog uses arrival on the converter queue. CapturePackets seals the last slot or reports failure. | CaptureServiceTests, MicrophoneStreamTests, `[stall]`, `[fallback]`, `[raw-continuity]`, `[virtual-speech]` |
| Pause and restore | MediaPauseSession tracks the same player and item. A command alone never confirms a pause. OutputVolumeSession checks each channel and yields to user changes. | AudioProcessingChecks, portable player scenarios, `[player-port]`, `[independent]`, `[levels]` |
| Switch, warm, cancel, unload | ModelLibrary owns installation. ModelSession freezes the selection at Stop. TranscriptionService owns live and history clients. HelperProcess waits for child exit. | TranscriptionServiceTests, HelperFailureChecks, `[model-install]`, `[interactions]`, `[rotations]` |
| Deliver, copy, restore clipboard | InsertionService chooses one outcome. ClipboardSession owns writes and revision checks. FocusTarget guards focus and security. A posted paste is distinct from an observed insertion. Return requires confirmation within its deadline. | InsertionServiceTests, PasteObservationTests, `[focus-changes]`, `[return-trials]`, `[clipboard-race]`, `[clipboard-compatibility]`, `[rollback]`, `[missing-range]`, `[focus-readback]`, `[editor-parity]` |
| Save, delete, reprocess, quit | StoppedTake owns the recording through the single history decision. HistoryLibrary coordinates replay and shutdown. The index must commit before eviction. | Journeys, HelperFailureChecks, `[roundtrip]`, `[library-index]`, `[virtual-soak]` |
| Present and dismiss | PopupPresenter owns the panel and Space notifications. The recording session owns dismissal timing. | RecordingHUDTests, HelperFailureChecks, `[popup-click]`, `[backing]`, `[spaces]` with two full-screen test windows |
| Open Settings after hiding | SettingsWindowPresenter verifies the foreground window on explicit requests and releases its content on close. | `[settings-reentry]` on macOS 15 and 26, `[settings-menu]` and `[settings-lifetime]` for stricter lifetime and passive activation controls |

When fixing a bug, capture the smallest failing seed, fault fixture or observed transition. Check that the old code fails for the right reason. Keep that regression and a successful next take. Run `python3 scripts/architecture.py --mutate` when changing ownership. The rule tests operate on a private copy. They complement type checking and runtime evidence.

## Local diagnostic replay

In **Settings → Configuration → Advanced settings → Export recent events**, save a local report. Replay it privately with `scripts/portable.sh --report /path/to/report.json`. The reader rejects duplicate keys, unexpected fields and oversized inputs. It audits submission, readback and Return order, and projects the recorded edges onto the deterministic simulator. A wrapped history has an unknown prefix. The replay cannot recover hardware values, sound, text or the original scheduling of native calls.

The ring holds 128 events with elapsed milliseconds. Exports carry version, build, short Git revision if available, wrap state and export-local take numbers for late delivery, player and volume events. Schema 5 associates playback replies with the operation running on the audio queue even after cancellation or a later shortcut. Replay accepts formats 2 through 5 and counts missing playback prefixes separately. The API accepts a closed set of events. It has no fields for audio, transcript, clipboard content, device names, persistent IDs, paths, secrets or native error messages. There is no timer, periodic write or upload. Keep reports off public CI.

Read `routeVerified` separately from `receiving` or `silent`. A sample-clock jump can be a driver timing issue. Duration bands require independent host-time agreement. A command, an observed pause, a resume request and a confirmed resume have separate events. A missing observation is inconclusive. `playerConsentNeeded`, `playerAccessDenied` and `playerAccessUnknown` distinguish an unrequested Automation grant from denial and an inconclusive permission lookup. No player identity is exported.

## Apple Silicon

Use a disposable standard GitHub-hosted macOS 26 runner in the public repository. The workflows run on the listed isolated branches. **Dictation verification** runs Linux, native ARM64 package tests, process failure cases, mock cloud inference, fixed-voice local inference, strict formatting and an ad hoc release build. **original-speech** independently keeps the original default-voice full-sentence requirement for both main and candidate. Either helper omitting a word fails the job even if their returned bytes match.

**Apple Silicon experiments** selects jobs by literal tags in the head commit message. Combine independent tags on the same push. Use just one of `[v3-visible]`, `[v3-flip]`, `[v3-verification]`, `[v3-compare]` and `[v3-equal]` per push because they select different comparisons in the same job. Choose `[v3-default-series]` for the default confirmation popup or `[v3-series]` for immediate closure. Both run a paired test twice in opposite order. `[v3-confirmation]` runs a single pass with the default popup. `[measure]` runs the separate Tiny EN clipboard comparison in Dictation verification. `[worker-cost]` compares the pinned TypeWhisper benchmark worker. A job that did not run contributes no evidence.

Do not run hosted experiments on a workstation. The UI tests use synthetic keystrokes, the VM pasteboard, test windows and generated content. The virtual-input jobs register a new input-only HAL fixture in a fresh VirtualMac and restart the VM audio service. They do not grant privacy permissions, play sound or change system routes. A failing preflight is a failure. Silent player fixtures test ownership and Apple event values. Physical Bluetooth transitions, an actual Music or Spotify session, hardware pickup, audibility, arbitrary third-party editors and physical display latency need separate evidence.

## Review a single integrated revision

See [Installation and offline analysis](docs/DIAGNOSTICS.md). Use `python3 scripts/candidate/audit.py --plan` to print the required jobs. The complete commit message in `scripts/candidate/review.txt` selects them together. Only the isolated candidate branch can upload these review artifacts. Packaging compares signatures, executables, resources and variant flags, then runs the extracted builds, interrupts one test process and verifies recovery after relaunch. A standalone Linux job uses a fresh headless Chrome profile to test the offline viewer and its network policy.

The review includes strict adverse controls such as an intentionally inactive recipient, exact bytes after WebKit paste, immediate AppKit window retirement and a permission check that cannot prompt. A failed check stays red even if the current implementation matches a reference. Record failures and coverage limits before evaluating any numerical target. A workflow conclusion alone cannot distinguish them.

From the measured checkout, collect and audit the three completed run IDs. The audit exits unsuccessfully if any requested job was skipped, failed, cancelled or missing. The command only reads job metadata. Do not pass a private diagnostic file to the CI tools.

```sh
python3 scripts/candidate/audit.py --collect "$SHA" "$PACKAGES" "$VERIFICATION" "$LAB" > jobs.json
python3 scripts/candidate/audit.py jobs.json > checks.md
```

## Reproduce the release comparison

```sh
gh run view --job "$JOB" --log > "$JOB.log"
python3 scripts/lab/report.py --require-manifest "$JOB.log"
python3 scripts/lab/report.py --require-targets "$JOB.log"
```

Inspect the job conclusion as well. The first report requires valid receipts, counters, workload and source provenance. The second exits unsuccessfully when a numerical goal is missed. For a single pass, `python3 scripts/lab/report_test.py "$JOB.log"` also corrupts individual measurements to verify rejection. Separate sessions, settings and comparisons must remain separate.

* The source pins live in `scripts/lab/measurements.py`. Both release trees have identical dependency locks. The manifest check permits only the local LightTTSHAL target and its link to the app. The baseline entry file is renamed in the scratch build so SwiftPM accepts its existing @main. Generated PCM, V3 model checksums, preferences and residency match. The file experiments pace the same frames through the application and verify output, history and clipboard. They bypass the microphone. `[virtual-speech]` uses the running app, real shortcuts and Core Audio instead.
* Cold means a fresh app and worker process. The OS cache may already be warm. Each arm has 24 cold takes, 50 warm takes of varying lengths and one post-idle delivery. The endpoint is display and flush in a separate native text receiver after Command-V. The harness compares the complete rendered text to direct inference. Each percentile is computed on its own samples. Stage percentiles cannot be added.
* The primary idle interval starts when the external observer receives the final visible acknowledgment for each app. It includes outstanding app work. A second shared 600-second window measures settled idle. There is a sleeping counter control and a separate unloaded window. CPU sums calibrated user and system counters. Active CPU per minute includes time during the other arm’s turns. Per-clip windows and the microphone-only `[live-cost]` tests answer different questions.
* Report the app, resident helper and total. The helper increment includes runtime and cache allocations. RSS includes clean file-backed pages and may double-count mappings. Physical footprint and RSS are different measures. Summed lifetime peaks bound the simultaneous cost from above. The concurrent sampler runs every 25 ms. Interrupt and package wakeups are separate kernel counters. An energy counter stuck at zero under load is unavailable.

For a short virtual speech log use `python3 scripts/lab/soak.py --count 10 "$JOB.log"`. Choose 720 for `[virtual-soak]` and 1500 for `[virtual-endurance]` or `[session-growth]`. The latter also records numbers of open file descriptors and threads. After the Library fills, the report shows pairwise median slopes. It flags sustained increases of at least one page or handle at each of the last seven transitions between 100-interaction windows. Smaller or intermittent trends remain visible. `scripts/lab/soak_test.py` deliberately corrupts receipts and counters to verify the checker.
