# Offline analyzer demonstration

**Generated data only.** These dates, model groups, latencies, resource readings and failures are invented test inputs. No field traces or user material were collected. This is a regression test of the analyzer.

Open `LightTTS Analyzer.html` from either [download](../packages.md) and select **Explore sample**. The same JavaScript runs in the command-line tool. On the [review commit](https://github.com/imraghavojha/lightstt/commit/db44d0ec6a4ceacdecfe4fc76c48ed427a64eac5), a fresh Linux run with Node 24.22.3 generated the two input periods. The CLI test used a complete source checkout because the viewer gets its event list from the Swift definitions. Reading those files again through the regular local-file CLI produced byte-identical CSVs for attempts, comparison, latencies, incidents, resources, timeline and trends. The four small examples here have LF line endings. Reproduce the complete set from the checkout root with Node 22 or later.

```sh
node scripts/trace/test.js
node scripts/trace/cli.js --demo example
node scripts/trace/cli.js example/synthetic-current.jsonl replay example/synthetic-earlier.jsonl
for x in attempts comparison latencies incidents resources timeline trends; do
  cmp "example/$x.csv" "replay/$x.csv" || exit 1
done
```

## What to find

The current period has 826 records, 28 starts, 25 observed pastes, one cancelled take and [two incidents](incidents.csv). Every row passed structural validation.

| Take | Inspect the events before the marker | What follows |
|---|---|---|
| 26 | The helper replied. Paste was claimed, the board verified, the key posted and the take saved. | `pasteUnconfirmed`. Stop to post is 119 ms. There is no stop-to-proof observation. Do not retry blindly or count a confirmed insertion. |
| 27 | The previous clipboard was restored and the app returned to idle. A new start entered waiting. | `inputStalled`. Look for a route change and new frames before attributing the problem to the model. |
| 28 | A separate take was cancelled. | Excluded from delivery latency. A later observation would warrant investigation. |

The [comparison](comparison.csv) matches 24 verified warm observations in each period. Each row below gives p50 / p95 in ms. The [pooled latency view](latencies.csv) also contains attempts without insertion proof for stages measured earlier in the flow. Do not subtract unrelated percentiles.

| Stage | Earlier | Later | p95 change | Analyzer verdict |
|---|---:|---:|---:|---|
| Helper inference | 120 / 140 | 120 / 140 | 0% | Within screen |
| Transcription service | 123 / 143 | 123 / 143 | 0% | Within screen |
| Stop to exact proof | 174 / 194 | 214 / 234 | +20.6% | Review increase |
| Outside helper through proof | 54 / 54 | 94 / 94 | +74.1% | Review increase |

The test inserted a 40 ms delay outside inference. The single load-at-stop example per period is labeled too few. The [resource trends](trends.csv) place 335.4 ms of app CPU and 1,716 ms of helper CPU into 2,051.4 ms combined over the covered 129.066 seconds. Missing predecessors are marked as gaps.

[Hosted Chrome test](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986049339) · [test cases](../../../scripts/trace/test.js) · [generator](../../../scripts/trace/demo.js) · [ordinary-use guide](../../DIAGNOSTICS.md)

For real sessions, use the packaged viewer locally and keep every export private. A matched slowdown is a reason to review comparable takes. A change of microphone, target app, subject matter or background load can change the result without any software change.
