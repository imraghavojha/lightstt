# Reading and replaying the experiment archive

[Study guide](../README.md) · [Benchmarks](../studies/benchmarks.md) · [Current checks](../../../CHECKS.md)

This is a snapshot through the release build commit. It preserves Git identities, test outcomes and machine-readable observations from disposable runners and local synthetic controls. It contains no user exports, sound, dictated words, clipboard contents, device identifiers, crash dumps or raw log files. The separate [analyzer example](../demo/README.md) is synthetic.

## Inspect offline

Run from the repository root with Python 3.10 or later. The reader verifies the compressed data hash, checks labels and row counts, and resolves every job, workflow and commit reference against the local index. These are internal consistency checks. The upstream run and the review commit are the external provenance.

I exercised all five reader modes. In disposable copies, flipping one bit in the compressed series made the digest check fail. A wrong total, unsupported schema, duplicate job, unknown run revision, unknown parent and altered per-job row count each failed at the intended validation. These checks detect corruption and inconsistent references. Someone replacing both the measurements and the index could also replace the hash. Compare the recorded Git revision and job links before trusting a copy.

```sh
reader=docs/evidence/archive/read.py
python3 "$reader"
python3 "$reader" --list 'session-growth'
python3 "$reader" --list 'b8a47c0'
python3 "$reader" --labels 150862630392
python3 "$reader" --show 150862630392 mic.offsets
rows=$(mktemp)
python3 "$reader" --rows 150846328445 > "$rows"
python3 scripts/lab/report.py --require-manifest "$rows"
python3 scripts/lab/report.py --require-targets "$rows"
```

The last command intentionally exits 1 for this historical example. The same two comparisons pass measurement validation but miss 22 of 24 numerical checks. A nonzero exit can also mean an invalid measurement. Inspect the message and the complete table. Use the report version at the measured commit for earlier schemas. Some early observations have only the source script that emitted the row. Do not invent missing intervals or pool incompatible arms. Negative controls that deliberately fail are labeled in the study chapters.

For a final run use the [job list](../checks.md) to substitute the relevant job number. Release series contain both orders in one file. A `verified_per_version` record closes one complete group. The post-delivery window starts separately for each arm. The common settled interval starts after both have finished. Report app, helper and total counters separately. Trial receipts, the receiver and observer are independent of the app. The receiver models an external editor. Its own counters remain in `receiver.totals`. Missing or zero energy telemetry on these VMs is unavailable. The calibrated time unit is not the practical noise floor.

### Verify the handoff tables

I exported each of the 12 [paired jobs](../performance/README.md) with `--rows` and replayed the release report from each independent export. The 21 measurement orders reproduced the CLI section of every table. For publication I removed one trailing space on each line ending in “no evidence of energy savings.” The linked headings, supplements and interpretation are additional. All six main comparisons passed the manifest check, returned exit status 1 on the numerical gate and reproduced the same tables with 22 misses per job. This replay uses the final gate even for the two early jobs that checked only measurement validity on CI.

For example, these commands reconstruct both main comparisons on the exact build. The first invocation of the report per job must succeed. The second is expected to reject a valid measurement for missed goals. Verify the exact failure message and the matching measurements before interpreting the status.

```sh
set -eu
reader=docs/evidence/archive/read.py
scratch=$(mktemp -d)
for job in 150986049955 150986049943; do
  python3 "$reader" --rows "$job" > "$scratch/$job.json"
  python3 scripts/lab/report.py --require-manifest "$scratch/$job.json" > "$scratch/$job.md"
  status=0
  python3 scripts/lab/report.py --require-targets "$scratch/$job.json" \
    > "$scratch/$job.check" 2> "$scratch/$job.err" || status=$?
  test "$status" = 1
  grep -Fx '22 numerical targets missed across 2 measurements' "$scratch/$job.err"
  cmp "$scratch/$job.md" "$scratch/$job.check"
done
```

These commands establish reproducibility of an unfavorable result. The acceptance gate remains failed. They use the repository's synthetic CI data. They never need a diagnostic export.

## Recover an experiment

At handoff I checked the advertised heads against the project Git graph. All 638 public study revisions and original main were reachable. Each had at least one source link in this record. The remaining 19 local trees have reconstruction instructions below. All 528 indexed workflow runs and all 1,104 indexed jobs had direct links. Availability can change if branches are deleted or CI logs expire.

The linked commit supplies the exact change and test inputs. For example, to inspect a historical method safely from a normal clone with full history, use a new directory and start with the workflow. This command only displays source.

```sh
git show 3a80695:.github/workflows/lab.yml
git show 3a80695:scripts/lab/drain.sh
git diff 3a80695^ 3a80695
git log -1 --format=%T c709f1d
git log -1 --format=%T 589ffe7
```

The last two trees must both be `bc53cbf75863fe572ce80a24ef9d24ca0c9f53ab`. The unified branch split the prior development tree into production, tests and documentation commits directly above original main. Later commits changed packaging, diagnostics, lifecycle checks and maintainability.

For arbitrary jobs use `--list` with a job number. Columns give job, run, branch key, full commit, job name, outcome, runner and retained row count. Resolve `.github/workflows/<filename>` from the run in [index.json](index.json). Inspect the commands, checkout settings, model hashes, baseline refs, Swift flags, environment and workload arguments at that SHA. Use `git worktree add --detach PATH SHA` for source inspection in a new directory. A single-branch clone may need a full fetch of the named historical branch. Run Linux-only checks from the matching version. The current release uses [named checks](../../../scripts/candidate/apple.py) in place of historical message triggers. Compare results only if the scenario, endpoint and build configuration still match. Old tags in commit subjects are evidence of the old selection system.

The single-branch clone in the [package instructions](../packages.md) is sufficient to rebuild **the apps**. The optional full Mac study uses a normal full-history checkout across branches. In addition to the pinned inputs retained in [Tests/Controls](../../../Tests/Controls/README.md), three checks use whole historical checkouts.

| Check | Historical commit | Ref that includes it at handoff |
|---|---|---|
| Capture blocked during a drain | [35117a4dd8c31c2a529d35faf739d203f350876f](https://github.com/imraghavojha/lightstt/commit/35117a4dd8c31c2a529d35faf739d203f350876f) | `cloud/lightstt-render-dec12` |
| Storage comparison | [010d03d556ec71ccaaca11db5b6e8329c12bceff](https://github.com/imraghavojha/lightstt/commit/010d03d556ec71ccaaca11db5b6e8329c12bceff) | `cloud/lightstt-storage-dec12` |
| Earlier optimization | [b2012aa8b7b4486831ee4e6dcfe49cc6db526b74](https://github.com/imraghavojha/lightstt/commit/b2012aa8b7b4486831ee4e6dcfe49cc6db526b74) | `cloud/lightstt-efficiency-dec12` |

These are test inputs. Avoid deleting historical refs without first preserving their trees. Verify the full IDs with `git rev-parse` before replay. An unavailable baseline should fail the comparison.

**Use only fresh disposable hosted runners for Mac scenarios.** They control synthetic apps, test window focus, post test keys, use a VM pasteboard, and in some jobs install an input-only fixture in the VM. No runner has access to a user's personal session. Do not run these scripts on a personal Mac or change privacy permissions to pass a check. Historical tests can include broken implementations and temporary probes. For a historical rerun, review the original job and dependencies, preserve the pinned source and use the same public standard runner class in an isolated workflow. Captured results remain reviewable if a host image, model or remote ref later disappears. Host scheduling cannot be replayed exactly.

## Formats

- [index.json](index.json) contains `base`, `review`, `topics`, `commits`, `runs`, `jobs`, `sha256` and `row_count`. Topics map a short key to branch, last local tip and last hosted tip when present. Each commit lists SHA, parent, topic, public reachability, Git timestamp and subject. Each run lists ID, SHA, workflow filename, outcome and creation time. Jobs list ID, run, name, conclusion, runner label, failed step numbers, optional diagnostic hints and row count. Hints are short matches from public logs, sometimes from deliberate faults or the test fixture. Use the chapters for causal interpretation. A parent and a descendant can live in different topics. Shared ancestors appear once.
- [measurements.jsonl.gz](measurements.jsonl.gz) has one JSON line per job with retained numeric results, indexed by job number then ordered pairs of label and value. Repeated labels and partial results are deliberate. Includes structured `LAB` records, selected early GitHub measurement notices and counters, and additional numeric packet and memory summaries where available. This preserves sequence order inside each stream. Supplements follow the main series. Inspect the collector for a metric at the study revision, such as `scripts/lab/resources.m`, `scripts/lab/releases.py` or `scripts/virtual/speech.py`. Do not interpret every job as following the final timing schema.
- Jobs with no structured measurements still have a status. A job may have failed before a run could start. Early event workflows contained conditional placeholders for unrequested jobs. Their run links remain, while the index counts selected, non-skipped jobs. The separate final audit checks the full required job set, including any missing or skipped result. Cancellations 150793122617, 150818726938 and 150880364162 had no retrievable logs. Their conclusions remain recorded.
- [local-runs.jsonl](local-runs.jsonl) summarizes additional local outputs by study label, count of PASS and FAIL lines, largest parsed test total with skips and failures, named failing tests, source locations, broad markers and measurement count. Runs may include multiple stages, interrupted invocations and expected failures. A PASS line count is not a test count. Unbound local output is auxiliary, never evidence that a particular Mac artifact passed.
- [local-measurements.jsonl](local-measurements.jsonl) holds the numeric records from those files. `index.local.*` samples use entry count, generated size parameter, CPU ms per save from Linux scheduler counters, first save, median and p95 subsequent elapsed ms, current RSS delta and peak RSS above initial current in MiB. Negative size denotes unique data. The skip variants intentionally removed hashing, exact comparison or trust checks for cost attribution and are ineligible production changes. Other labels retain their original workload shapes.
- [local-trees.json](local-trees.json) preserves the source trees of 19 local revisions that are not reachable by their original SHA on the public branches. Five already have an identical public tree. Fourteen carry a Git delta against a public base. `equivalent` records patch-ID matches when known. The actual test of equality is the tree ID. No authorship, credentials or workstation metadata are needed to reconstruct these trees.

## Verify the local revisions

The following uses disposable Git indexes and does not change the working tree or any branch. It requires the historical public commits and writes reconstructed objects into the local clone. This reproduces source contents, not the unpublished commit IDs.

```sh
python3 - <<'PY'
import json, os, pathlib, subprocess, tempfile
data = json.loads(pathlib.Path('docs/evidence/archive/local-trees.json').read_text())
with tempfile.TemporaryDirectory() as tmp:
    for sha, source in data.items():
        env = {**os.environ, 'GIT_INDEX_FILE': str(pathlib.Path(tmp) / sha)}
        subprocess.run(['git', 'read-tree', source['base']], env=env, check=True)
        if source['patch']:
            subprocess.run(['git', 'apply', '--cached', '--whitespace=error', '-'],
                           input=source['patch'].encode(), env=env, check=True)
        tree = subprocess.check_output(['git', 'write-tree'], env=env, text=True).strip()
        if tree != source['tree']:
            raise SystemExit('tree mismatch for ' + sha)
        print(sha[:8], tree)
PY
```
