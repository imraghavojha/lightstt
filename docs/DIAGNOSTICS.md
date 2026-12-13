# LightSTT review builds and local diagnostics

The app, package and menu still say **LightTTS**. Both review builds target Apple Silicon and macOS 14.2 or later. Both use the same optimized executables and helper. Only the launch setting in the app bundle and its signature differ. Check the exact revision in `BUILD.txt`.

- **Standard** runs without the persistent trace. It keeps the normal 128-event in-memory history. It can export or erase an existing Diagnostics journal.
- **Diagnostics** starts a local trace automatically unless you previously selected **Stop tracing** or erased the journal. For several days of ordinary use, start with this build. You can stop and start tracing in Settings.

## Install one build

1. Download the artifact for the build you want from the linked GitHub Actions run while signed in. Expand the outer artifact once. Keep the enclosed app ZIP, `SHA256SUMS`, `BUILD.txt`, this guide and `LightTTS Analyzer.html` together. If your browser also expands the inner ZIP automatically, keep its original archive for verification.
2. Check the exact revision against the review handoff. In Terminal type `cd` followed by a space, drag the extracted folder into Terminal and press Return. Run `shasum -a 256 -c SHA256SUMS`. Expect **OK** for every file. Compare the inner app ZIP hash with the review report. A GitHub artifact digest covers the entire outer download.
3. Finish or cancel your current recording. Quit the existing app via its menu. Resolve any unsaved-history warning with **Retry Saving** or **Cancel Quit** until you can save. Keep the existing app as a backup outside Applications. Before trying a candidate, back up your data as described below.
4. Double-click the inner `LightTTS-…-arm64-….zip` and put **LightTTS.app** in your usual Applications folder. Keep just one installed copy. Leave the helper and frameworks inside the app. You can check the extracted signature with `codesign --verify --deep --strict LightTTS.app` from the folder containing it.
5. The review bundles have **ad hoc signatures**. They have no Developer ID or Apple notarization. The signature check verifies bundle integrity. It cannot establish publisher identity. Gatekeeper may block a downloaded copy. If you trust the source and verified the hash, use the individual **Open Anyway** option in System Settings → Privacy & Security if offered. Keep system security enabled. Stop if the hash differs, the signature fails or macOS reports a damaged or unsafe file. You can also rebuild from reviewed source.
6. Start the app and look for its menu bar icon. Open **Settings… → Models** and confirm your chosen model is installed. Weights are separate. The default is Parakeet V3. Choose an installed local model to keep recognition offline. Selecting an existing cloud provider still uses its network service. Diagnostics adds no network service.

### Permissions

Review only the permissions you intend to use. macOS may ask again after a build or location change. Microphone allows recording. Accessibility supports global controls and focused text insertion. macOS may also request Input Monitoring for event observation. Automation controls supported running players when you select **Pause**. Speech Recognition is relevant for Apple speech features. Keychain may ask about an existing provider credential. Skip unrelated permissions. You can review the current app entry in System Settings → Privacy & Security and reopen the app after a change. No blanket permission or system security change is needed.

### Switch back safely

Both builds use the same bundle identifier, `com.lighttts.app`. They share preferences, models, Library and any custom history folder. With the app fully quit, back up `~/Library/Application Support/LightTTS` and the history folder displayed in **Configuration → Advanced settings** if different. Include `history.json` and `Recordings` together. Keep backups private. Preferences can be backed up separately with `defaults export com.lighttts.app ~/LightTTS-review-preferences.plist` using a fresh local destination. Credentials remain in Keychain. A preferences export is sensitive.

To return to Standard, stop tracing, export what you need and quit. Replace only the app bundle with Standard at the same location. Keep the support folders, preferences and Keychain intact. Launch it, check your model selection and Library, then confirm the correct app in Login Items if you use it. Use the same process to restore a previous app, retaining a backup before opening an older version. Replacing an app cannot undo changes to the Library or retention settings made during use. Never run both copies at once.

## Trace an incident

1. Open **Settings… → Configuration → Advanced settings → Diagnostics**. In Diagnostics, check for **Local tracing is on**. Select **Start tracing** if needed. The app remembers **Stop tracing** even after a restart. Standard has no switch to turn persistent logging on.
2. Use the app normally. If something goes wrong, note the approximate time and what you intended, without writing down the dictated words. If the app has closed unexpectedly, reopen Diagnostics to record the missing clean exit marker. A force quit or power loss can leave the same marker as a crash.
3. Select **Export trace…**. Choose a new filename ending in `.jsonl` in a private, local folder outside synced storage. Wait for the export status and check the count of unreadable records. **Export recent events…** is a separate small snapshot with another format.
4. **Stop tracing** leaves earlier files intact. **Erase traces…** stops tracing and removes the rotating journal after confirmation. It leaves Library data and exported copies intact. Erase any copies, CSVs and backups you no longer need separately. Neither app uploads traces.

The journal lives under `~/Library/Application Support/LightTTS-Local-Traces`. It rotates through eight files of up to 4 MiB each, keeping at most 32 MiB. There is no fixed day guarantee. Export promptly after an incident. The recorder keeps typed event names and numbers only. It excludes audio, transcript and clipboard contents, typed text, titles, secrets, file paths and device names. It includes **activity times**, counts, selection policies, OS and app versions, anonymous aliases and resource use. Treat it as private. The app's normal recordings and history remain separate and can contain sensitive content.

## Read the report without installing anything

Double-click **LightTTS Analyzer.html** in the artifact. Use a current local browser with JavaScript enabled. No web server, account, network or browser extension is required. The page has no external resources and blocks network connections. Keep the report local.

- **Explore sample** uses generated records only. Expect 28 starts, 25 observed insertions, one cancellation and two incident markers. Select take 26 to see an unconfirmed paste. Take 27 has an input stall. In Comparison, 24 matched warm examples per period show p95 to proof moving from 194 to 234 ms. Helper p95 stays at 140 ms. The deliberate 40 ms increase is flagged.
- **Open trace…** reads the exported JSONL. Start with **Incidents**. Choose a take number to see its events or search **Timeline** by event or UTC time. Use **All takes** to recover the context across a restart. Session numbers are local to this view. Take zero includes background and startup observations.
- **Takes** separates cancellation, history-only outcomes, fallback copies, posted pastes and exact observations. A posted event alone cannot confirm inserted text. Some applications provide no reliable readback. **Stop to proof** ends at Accessibility confirmation, which may lag screen display. The hosted benchmarks use an independent rendered-text observer. Avoid comparing those endpoints directly.
- **Latency** reports nearest-rank p50 and p95 in ms. p50 is the typical observation. p95 is the value at or below which 95% of observations fall. Each line has its own count. A blank means missing evidence. *Load at stop* includes model preparation, *first ready* starts with the model available and *warm repeat* has a preceding inference. Helper inference is reported by the helper itself. Outside-helper time can include the receiving application and observation delay.
- **Daily resources** and **Samples** separate the app, the group of helpers and the combined total. Physical footprint and resident memory (RSS) differ. Shared pages may be counted twice in summed RSS. CPU is measured in milliseconds of processor time. CPU and disk counters are differences over covered intervals. A change of helper, a missing counter or a tracing pause breaks continuity. No energy estimate is available if the system supplies no usable counter. The sampled maximum can miss short peaks. The app samples at stage boundaries and about every five minutes while tracing. Allow for sampling delay when reading a single event.
- **Comparison** uses the earliest and latest eligible UTC days in one export. Alternatively use **Compare earlier trace…** with a separate, earlier export. Exports are cumulative until rotation or erasure. For two clean periods, save and verify the earlier copy, erase the journal, then start tracing again. Keep the same Mac, target application, model, audio setup, workload and power conditions. The analyzer matches verified default-model takes on OS, input policy, duration band, readiness, recording, delivery, playback and residency settings, idle deadline and power. It cannot check device identity, spoken content or destination identity. It rejects gaps, mixed revisions within a group and overlapping periods. With at least 20 matched observations in each period it flags p95 increases of at least 10% and 10 ms. This is a screening rule. Small groups, machine load and different use can distort tails.
- **Save CSV** saves the selected, filtered table. **Clear** or closing the page clears the analysis view. Keep any downloaded tables private.

### Follow the sequence

| Symptom | Evidence to inspect |
| --- | --- |
| Wrong mic or silence | Compare `requestedRoute`, `selectedRoute`, `actualRoute`, `routeVerified` and `sealVerified`. Requested zero means follow the system default. Positive numbers are local aliases. A verified route only identifies the active input. `samplesArrived` and `silent` mean frames arrived. `waiting` or `inputStalled` means arrival is still unknown or stopped. `fileInput` bypasses microphone capture. |
| Music keeps playing | Check permission, `pauseRequested`, `pauseObserved` and ownership. A change in playback or volume can revoke restoration. Look for an actual observed resume. |
| Stuck after Stop | Look for `draining`, frame counts, model preparation, `helperRequest`, `reply`, cancellation, deadlines and worker exit. A kill request is separate from a reaped child. |
| Wrong or missing paste | Check focus, clipboard verification, post, exact observation, clipboard restoration and history save. A superseding clipboard write is preserved. A withheld Return can be a safety decision. |
| Popup or shutdown issue | Compare panel requests and visibility on the active Space, sleep and wake, pending history writes, quit approval and shutdown. A visibility check is a snapshot. A missing clean exit does not identify the cause. |

The **Value** column uses frame counts for audio boundaries, microseconds for names ending in `US`, seconds for the idle deadline, days for history retention and ordinal numbers for route, model and worker aliases. Aliases reset when tracing restarts. Compare them only within one uninterrupted tracing interval in the same app session. Rapid signal changes keep the first and latest state in each one-second burst. The count includes intermediate updates, whose individual states are unavailable. Route notifications, route matches and popup moves have separate counts for each take. Configuration masks are sums of bits. In recording options, 1 enables silence removal, 2 normalization, 4 close after transcription, 8 menu click recording, 16 Mini, 32 hidden and 64 Island. In delivery options, 1 enables paste, 2 clipboard restoration, 4 clipboard history and 8 Shift-to-send. Playback uses 1 Pause, 2 Lower, 4 Mute, 8 microphone gain and 16 effects off. Model policy 1 means keep loaded. Audio frames at the drain and preprocessing boundaries use 16 kHz.

## Optional command line and rebuild

From a checkout of the measured commit with Node 22 or later, each command creates a new destination. Only the demo generates synthetic files.

```sh
node scripts/trace/test.js
node scripts/trace/cli.js --demo ./demo-report
node scripts/trace/cli.js ./current.jsonl ./local-report
node scripts/trace/cli.js ./current.jsonl ./comparison-report ./earlier.jsonl
node scripts/trace/cli.js --build ./viewer.html
```

For a rebuild use a clean checkout on Apple Silicon with Xcode 26, Git, Node and internet access for the pinned build dependencies. Use the full revision from `BUILD.txt` or the review report. These commands build both review variants locally. The commands require no account or installation of the resulting app.

```sh
git clone https://github.com/imraghavojha/lightstt.git
cd lightstt
git switch --detach FULL_COMMIT_FROM_BUILD_TXT
scripts/candidate/build.sh "$PWD/build/review"
```

Use a new output directory for a second build. The builder verifies both signatures, compares code and generates checksums. Build timestamps, compiler versions, UUIDs and signatures can change ZIP hashes across builds. A fresh build is verified against its own manifest. Hosted fault injection, UI and audio-driver tests belong only on disposable GitHub-hosted VMs.
