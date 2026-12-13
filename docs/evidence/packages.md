# Two macOS review builds

Both artifacts come from [db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5) on [cloud/lightstt-unified-dec12](https://github.com/imraghavojha/lightstt/tree/cloud/lightstt-unified-dec12). macOS 14.2 or later on Apple Silicon is required. **Ad hoc signed, no Developer ID, no notarization.** These are time-limited GitHub Actions artifacts. There is no release, installer or automatic update.

Read the [step-by-step installation, permissions, safe rollback and offline analysis guide](../DIAGNOSTICS.md). It is included as `START-HERE.txt` with each download. Use **one** copy of LightTTS.app at a time and keep your existing data folders intact. Weights are separate.

Sign in to GitHub to download. The outer archive is produced by GitHub. The ZIP inside contains the signed application. Check the correct layer. If your browser expands archives automatically, preserve the original ZIP for the check.

| Choose one | Trace policy | Download bytes | Scheduled expiry in UTC |
|---|---|---:|---|
| [Standard](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/artifacts/16664190008) | No persistent tracing | 21608699 | 2027-01-03 08:01:41 |
| [Diagnostics](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/artifacts/16664095460) | Starts locally by default unless previously stopped or erased | 21608720 | 2027-01-03 08:01:44 |

## SHA-256

Check the outer archive using `shasum -a 256` followed by its path. After expanding it, open Terminal in the extracted directory and run `shasum -a 256 -c SHA256SUMS`. Compare the app archive digest with the matching line below. The installation guide also provides a signature check.

### Standard

```text
c72010f9d18ff8b7349124db8b000d8fe77ee33aeaa2bb52564d57b2723359c8  LightTTS-Standard-arm64-db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5.zip
d4d7392358055da6bc302d170dc7e3e2af7ff7206ef5aeb364f0bcd43d792e8e  LightTTS-Standard-arm64-db44d0ec6a4c.zip
b07e014122321f6e045f218b0b21eed5d7b2b86025f6e2d1885cf6adebc4422a  LightTTS Analyzer.html
fe7653fe6187c72ba8265b469fe460de60d7e56b9cd55f5c4e78c4ced39a12fc  START-HERE.txt
a32cf67d512d70acc28968ccc2e0bbbe7af71106325e14d2fca62b0aa64b9e7e  BUILD.txt
```

### Diagnostics

```text
784b1a9a5a2d30a0b8a5400c35bb25f1956e41bfcb8c75e27a83ec89b437237b  LightTTS-Diagnostics-arm64-db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5.zip
7a77eefdcd8d78fe051cfe6f1f5650bfd68216efc78ee8c7f5cb35d7e2a5925c  LightTTS-Diagnostics-arm64-db44d0ec6a4c.zip
b07e014122321f6e045f218b0b21eed5d7b2b86025f6e2d1885cf6adebc4422a  LightTTS Analyzer.html
fe7653fe6187c72ba8265b469fe460de60d7e56b9cd55f5c4e78c4ced39a12fc  START-HERE.txt
a72e2281430c5c5434923e9e3a9a8a48025ba1417f78250cd1ca6b00c846c9ab  BUILD.txt
```

## Checks before handoff

The [package job](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049239) used Xcode 26.6 (17F113), Apple Swift 6.3.3 and an arm64 macOS 26 GitHub-hosted runner. It built one release executable set, copied the wrapper, changed the launch flag and resealed it. Extracted Standard and Diagnostics had identical helper bytes, app code after removal of the wrapper signature for comparison, resources and frameworks. Both passed deep strict signature checks before and after download. Execution used the extracted apps **before** upload. The runner then downloaded both packages, compared the retrieved directories byte for byte with the originals, checked the inner manifests, extracted fresh copies and verified both signatures again. It did not launch them a second time after download. The two build records differ by the variant name. The viewer and guide hashes also reproduced independently on Linux.

The original extracted Standard app transcribed generated **file** audio without creating a journal. The extracted Diagnostics app handled a forced stop and restart, recorded a file take, measured the child and recorded shutdown. Pausing and replacing the bundle with Standard left the existing journal untouched. [Browser verification](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049339) loaded the offline viewer in headless Chrome with no external page dependencies. The fault and synthetic tests run before upload. These checks cover extraction and execution on the hosted VM. They do not cover Finder quarantine approval, a personal Keychain, a preexisting Library or physical microphones.

## Rebuild after expiry

Use a fresh directory on Apple Silicon with Xcode 26, Node 22 or later, Git, and network access for build dependencies.

```sh
git clone --single-branch --branch cloud/lightstt-unified-dec12 https://github.com/imraghavojha/lightstt.git
cd lightstt
git switch --detach db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5
scripts/candidate/build.sh "$PWD/build/review"
for v in Standard Diagnostics; do
  (cd "build/review/$v" && shasum -a 256 -c SHA256SUMS) || exit 1
done
```

Use the exact commit even if later evidence-only commits exist. Toolchain, UUIDs, timestamps and signatures can change the newly generated hashes. Verify a rebuild with its own manifest. Only the original download should match the hashes above.
