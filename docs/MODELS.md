# Model installation and lifetime

The app has one catalog, one selected ID and at most one live dictation helper. The helper loads a configuration that includes the language. The list of installed models is independent of the loaded model. History retries have separate ownership and must release their worker.

## Regression checks

Run `scripts/model-files.sh --mutate` with Swift 6 and a C toolchain. The test removes each required component in turn, substitutes an empty file and a directory, restores it and checks both catalog and local layouts. A mutant deliberately accepts an empty file and must fail for that reason. The tests require no downloads.

Run `scripts/worker.sh` for process exits. It launches an isolated test child, sends repeated cancellation requests and verifies reaping including the case where the child ignores termination. The test fails on an overdue wait, a stray child or a false success.

In the Apple Silicon workflow, `[model-install]` runs those checks, Swift package tests of the publication and download owners, and `scripts/lab/install.py` on an empty hosted runner. It creates a partial model, requires the installed check to reject transcription, downloads through the shipped CLI and helper, runs inference, repeats the install and verifies a second inference against the first. It reports no transcript. The public downloads cover Parakeet V3 and TDT-CTC 110M. The cancellation and progress-race fixtures use controlled transfers. They do not simulate Hugging Face or require a key.

Use `[interactions]` for switching at the recording and processing boundaries with real V3 and Whisper Tiny helpers. A Stop snapshots the current selection. Later changes apply to the next take. A selection, a successful process launch, a loaded engine and a successful inference are separate observations.

## Where to make a change

- Review the required files in the [pinned loader](https://github.com/FluidInference/FluidAudio/blob/6b516c3dbf6275cff692ea38bed2bd5764ea74cd/Sources/FluidAudio/ASR/Parakeet/SlidingWindow/TDT/AsrModels.swift#L323). The 110M encoder is inside its preprocessor. The Japanese model has a different decoder, joiner and vocabulary.
- Keep cheap filesystem checks in `LocalModelAssets`. Built-in layouts require each compiled component's descriptor, program and weights. Imported models can have a different representation. The presence check cannot identify an arbitrary nonempty corrupt file. The download checksums, manifest lengths where declared and native loader remain necessary.
- Keep the staging directory separate from the live catalog path. The helper receives only a staging UUID. A failed or cancelled transfer must leave the prior installation usable. An incomplete directory must remain repairable.
- Keep operations in `ModelLibrary` and run the selected helper through `ModelSession` and `TranscriptionService`. A new transfer of the same model needs a distinct progress token. An overtaken callback must never revive old progress. The capture, stopped take and history retry independently protect their model and fallback against deletion.
