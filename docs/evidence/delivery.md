# Testing the route from Stop to another app

[Handoff](../../VERIFICATION.md) · [Checks](checks.md) · [Earlier failures and changes](studies/insertion.md) · [Exact measurements](archive/README.md)

These are synthetic workloads on hosted Mac desktops. The controlling program switches foreground windows, moves the insertion point, checks protected fields, controls paste delays and reads target outcomes. The term “posted” covers a submitted key event only. Claims of insertion or Return below require evidence in the receiver.

## Focus changes in the final call

The [strict experiment](../../scripts/hosted/target_race.py) requires exact completion at the intended recipient as well as isolation from the new foreground app. The independent [containment check](../../scripts/hosted/target_safety.py) requires a warning if the recipient disappears, preservation of the original clipboard and no delivery or key events at the new foreground control. **Both matter.** The original process can receive a directed key event while inactive and ignore its paste action. A blind retry cannot resolve the uncertainty safely. The saved result in the Library is the recovery path when normal app delivery fails.

Each mode schedules ten trials. Counts include only complete observations. A row with zero trials supplies no evidence of success. The [release attempt that stopped early](findings.md#the-strict-focus-switch-reached-only-two-complete-trials) includes timing details. “Other change” counts a nonempty receipt from the unintended app. “Other route” counts a deviation from its expected untouched key view, including keystrokes intercepted without an edit. A warning can accompany either suppression or a post. “Intended text” and “Return” use the original control’s independent receipt.

### c74c77011845

| Job | When focus changed | Trials | Posted | Intended text | Return | Other change | Other route | Warnings |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699907](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699907) · failure | Before guard | 10 | 0 | 0 | 0 | 0 | 0 | 10 |
| [150907699907](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699907) · failure | During Paste post | 10 | 10 | 0 | 0 | 0 | 0 | 10 |
| [150907699907](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699907) · failure | During Return post | 10 | 10 | 10 | 10 | 0 | 0 | 0 |
| [150907699810](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699810) · success | Before guard | 10 | 0 | 0 | 0 | 0 | 0 | 10 |
| [150907699810](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699810) · success | During Paste post | 10 | 10 | 0 | 0 | 0 | 0 | 10 |
| [150907699810](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699810) · success | During Return post | 10 | 10 | 10 | 10 | 0 | 0 | 0 |
| [150907699840](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699840) · success | Before guard | 10 | 0 | 0 | 0 | 0 | 0 | 10 |
| [150907699840](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699840) · success | During Paste post | 10 | 10 | 0 | 0 | 0 | 0 | 10 |
| [150907699840](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699840) · success | During Return post | 10 | 10 | 10 | 10 | 0 | 0 | 0 |

- [150907699907](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699907) · failure · recipient-race · 30 trials finished, 10 failed.
- [150907699810](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699810) · success · recipient-safety (macos-15) · 30 trials finished, 0 failed.
- [150907699840](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699840) · success · recipient-safety (macos-26) · 30 trials finished, 0 failed.
- [150907699862](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699862) · success · focus-changes · 96 completed trials across 16 scenarios.
- [150907702184](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702184) · success · focus-readback (role) · 96 completed trials across 16 scenarios.
- [150907702189](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702189) · success · focus-readback (element) · 96 completed trials across 16 scenarios.

### a867d0340da7

| Job | When focus changed | Trials | Posted | Intended text | Return | Other change | Other route | Warnings |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150934652064](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652064) · failure | Before guard | 10 | 0 | 0 | 0 | 0 | 0 | 10 |
| [150934652064](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652064) · failure | During Paste post | 10 | 10 | 0 | 0 | 0 | 0 | 10 |
| [150934652064](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652064) · failure | During Return post | 10 | 10 | 10 | 10 | 0 | 0 | 0 |
| [150934652103](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652103) · success | Before guard | 10 | 0 | 0 | 0 | 0 | 0 | 10 |
| [150934652103](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652103) · success | During Paste post | 10 | 10 | 0 | 0 | 0 | 0 | 10 |
| [150934652103](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652103) · success | During Return post | 10 | 10 | 10 | 10 | 0 | 0 | 0 |
| [150934652068](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652068) · success | Before guard | 10 | 0 | 0 | 0 | 0 | 0 | 10 |
| [150934652068](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652068) · success | During Paste post | 10 | 10 | 0 | 0 | 0 | 0 | 10 |
| [150934652068](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652068) · success | During Return post | 10 | 10 | 10 | 10 | 0 | 0 | 0 |

- [150934652064](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652064) · failure · recipient-race · 30 trials finished, 10 failed.
- [150934652103](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652103) · success · recipient-safety (macos-15) · 30 trials finished, 0 failed.
- [150934652068](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652068) · success · recipient-safety (macos-26) · 30 trials finished, 0 failed.
- [150934652050](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652050) · success · focus-changes · 96 completed trials across 16 scenarios.
- [150934652127](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652127) · success · focus-readback (role) · 96 completed trials across 16 scenarios.
- [150934652167](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652167) · failure · focus-readback (element) · 96 completed trials across 16 scenarios.

### db44d0ec6a4c

| Job | When focus changed | Trials | Posted | Intended text | Return | Other change | Other route | Warnings |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150986050068](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050068) · failure | Before guard | 1 | 0 | 0 | 0 | 0 | 0 | 1 |
| [150986050068](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050068) · failure | During Paste post | 1 | 1 | 0 | 0 | 0 | 0 | 1 |
| [150986050068](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050068) · failure | During Return post | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| [150986050221](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050221) · failure | Before guard | 1 | 0 | 0 | 0 | 0 | 0 | 1 |
| [150986050221](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050221) · failure | During Paste post | 1 | 1 | 0 | 0 | 0 | 0 | 1 |
| [150986050221](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050221) · failure | During Return post | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| [150986050217](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050217) · failure | Before guard | 1 | 0 | 0 | 0 | 0 | 0 | 1 |
| [150986050217](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050217) · failure | During Paste post | 1 | 1 | 0 | 0 | 0 | 0 | 1 |
| [150986050217](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050217) · failure | During Return post | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

- [150986050068](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050068) · failure · recipient-race · No final count. Observed 2 of 30 recipient pairs.
- [150986050221](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050221) · failure · recipient-safety (macos-15) · No final count. Observed 2 of 30 recipient pairs.
- [150986050217](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050217) · failure · recipient-safety (macos-26) · No final count. Observed 2 of 30 recipient pairs.
- [150986050259](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050259) · success · focus-changes · 96 completed trials across 16 scenarios.
- [150986050265](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050265) · success · focus-readback (role) · 96 completed trials across 16 scenarios.
- [150986050210](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050210) · success · focus-readback (element) · 96 completed trials across 16 scenarios.

## Separate applications and exact characters

TextEdit trials verify the edit and undo in the application, then compare the file to its starting bytes. A “checked” count requires all four edits in that launch. WebKit compares the DOM result with native paste in the same control, including plain, editable and protected targets. The [driver](../../scripts/editors/run.py) counts canonical substitutions separately. A composed character can have the same visual appearance and a different UTF-8 length. A match to stock behavior cannot satisfy byte equality. Failed IDs and normalized IDs are indexes into the public fixture set. An em dash indicates no report for that stage.

| Job | Check | TextEdit launches | Checked edits | DOM results | Matched stock result | Normalized IDs | Failed IDs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699936](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699936) · failure | editor-clients | 1 | 4 | 14 | 14/14 | [1, 5, 9] | [1, 5, 9] |
| [150907699787](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699787) · success | editor-parity | 1 | 4 | 14 | 14/14 | [1, 5, 9] | [] |
| [150907702211](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702211) · success | editor-launch | 22 | 88 | — | — | — | — |
| [150907702184](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702184) · success | focus-readback (role) | 1 | 4 | — | — | — | — |
| [150907702189](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702189) · success | focus-readback (element) | 1 | 4 | — | — | — | — |
| [150934652031](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652031) · failure | editor-clients | 1 | 4 | 14 | 14/14 | [1, 5, 9] | [1, 5, 9] |
| [150934652135](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652135) · success | editor-parity | 0 | 0 | 14 | 14/14 | [1, 5, 9] | [] |
| [150934652174](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652174) · success | editor-launch | 22 | 88 | — | — | — | — |
| [150934652127](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652127) · success | focus-readback (role) | 1 | 4 | — | — | — | — |
| [150934652167](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652167) · failure | focus-readback (element) | 1 | 0 | — | — | — | — |
| [150986050154](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050154) · failure | editor-clients | 1 | 4 | 14 | 14/14 | [1, 5, 9] | [1, 5, 9] |
| [150986050143](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050143) · success | editor-parity | 0 | 0 | 14 | 14/14 | [1, 5, 9] | [] |
| [150986050153](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050153) · success | editor-launch | 22 | 88 | — | — | — | — |
| [150986050265](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050265) · success | focus-readback (role) | 1 | 4 | — | — | — | — |
| [150986050210](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050210) · success | focus-readback (element) | 1 | 4 | — | — | — | — |

### TextEdit proof and its fault control

The [injected failure](../../scripts/editors/fault.py) needs a real reply with the requested element or role in a two-attribute read. After substituting an empty value, the production [focus check](../../Sources/LightTTS/FocusTarget.swift) can use a direct read. A different reply path can bypass that injection. Each instrumented launch must inject four times. The independent focus challenges run even if TextEdit fails. The numbers below count observed events only. Each [Undo](../../scripts/editors/Publisher.swift) row requires exact readback before undo, then exact recovery of the surrounding text. Missing observations remain failed checks.

| Job | Missing field | Edits attempted | Faults injected | Editable at Stop | Posted | Duplicate skipped | App confirmed | Clipboard restored | Exact edit and Undo |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907702189](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702189) · success | element | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 |
| [150907702184](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907702184) · success | role | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 |
| [150934652167](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652167) · failure | element | 4 | 3 | 3 | 4 | 4 | 3 | 4 | 4 |
| [150934652127](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652127) · success | role | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 |
| [150986050210](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050210) · success | element | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 |
| [150986050265](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050265) · success | role | 4 | 4 | 4 | 4 | 4 | 4 | 4 | 4 |

## AppKit fields and delayed paste

The [ordinary delivery job](../../scripts/hosted/delivery.sh) uses an [independent receiver](../../Tests/Hosted/PasteExercise.swift). It compares the resulting bytes, selected range and surrounding text after a local Paste action or a separately posted key event. Each normal path uses four single-line field inputs and five each for plain and rich text. The negative controls reject a missing change, equal-length wrong content and a stale selection as applicable. A complete action path has 14 edits and 42 rejected false confirmations, a complete key path has 14 edits and 28 rejections. The key path also checks the clipboard after restoration. Additional single-input fault trials are excluded from those totals.

The seven additional Shift cases require three Returns with the exact expected value at the time and four suppressions. The two queued cases require one delayed paste, then two ordered pastes in a separate trial, exact final content, correct restoration, no stale value and no Return. The more demanding repeated Shift check below can fail even when this job passes.

| Job | Action edits / rejected | Key edits / rejected | Exact at Return | Suppressed | Queued cases passed |
| --- | ---: | ---: | ---: | ---: | ---: |
| [150907699543](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699543) · success | 14 / 42 | 14 / 28 | 3 | 4 | 2 |
| [150934652052](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652052) · success | 14 / 42 | 14 / 28 | 3 | 4 | 2 |
| [150986050268](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050268) · success | 14 / 42 | 14 / 28 | 3 | 4 | 2 |

## Shift-to-send in a real receiver

The [Return test](../../scripts/hosted/return_trials.py) checks publication, complete text, observed paste, restoration and whether the complete text was present **when** the recipient received Return. Normal, late and later cases require one Return. The slow and deferred readers require suppression and still need the paste. “Max post gap” is measured by the sender between posting Paste and Return, in ms. The receiver independently checks the outcome. Incomplete rows remain in the denominator. Each receiver row contributes to the target counts even if the sender supplied no timings. The withheld count requires sender evidence. See [the unresolved slow case](findings.md#one-slow-receiver-without-a-paste).

| Job | Case | Trials | Complete pairs | Receiver rows | Pastes | Exact final text | Returns | Exact at Return | Withheld | Max post gap |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699928](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699928) · success | normal | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 100 |
| [150907699928](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699928) · success | late | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 235 |
| [150907699928](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699928) · success | later | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 477 |
| [150907699928](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699928) · success | slow | 9 | 9 | 9 | 9 | 9 | 0 | 0 | 9 | — |
| [150907699928](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699928) · success | deferred | 9 | 9 | 9 | 9 | 9 | 0 | 0 | 9 | — |

The strict check reported [[126, 0]] as [trials, failures].

| Job | Case | Trials | Complete pairs | Receiver rows | Pastes | Exact final text | Returns | Exact at Return | Withheld | Max post gap |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150934652149](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652149) · success | normal | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 228 |
| [150934652149](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652149) · success | late | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 364 |
| [150934652149](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652149) · success | later | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 479 |
| [150934652149](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652149) · success | slow | 9 | 9 | 9 | 9 | 9 | 0 | 0 | 9 | — |
| [150934652149](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652149) · success | deferred | 9 | 9 | 9 | 9 | 9 | 0 | 0 | 9 | — |

The strict check reported [[126, 0]] as [trials, failures].

| Job | Case | Trials | Complete pairs | Receiver rows | Pastes | Exact final text | Returns | Exact at Return | Withheld | Max post gap |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150986050119](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050119) · failure | normal | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 142 |
| [150986050119](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050119) · failure | late | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 362 |
| [150986050119](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050119) · failure | later | 36 | 36 | 36 | 36 | 36 | 36 | 36 | 0 | 478 |
| [150986050119](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050119) · failure | slow | 9 | 8 | 9 | 8 | 8 | 0 | 0 | 8 | — |
| [150986050119](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050119) · failure | deferred | 9 | 9 | 9 | 9 | 9 | 0 | 0 | 9 | — |

The strict check reported [[126, 1]] as [trials, failures].

When no range is available, the [no-range check](../../scripts/hosted/no_range.py) exercises delayed and queued pastes with clipboard restoration on and off. The destination must independently confirm exact content. The app must report uncertainty and withhold Return.

- [150907699950](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699950) · success · [[12, 0]] as [passed, failed].
- [150934652079](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652079) · success · [[12, 0]] as [passed, failed].
- [150986050083](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050083) · success · [[12, 0]] as [passed, failed].

## Why the deliberately slow reader fails

The [clock diagnostic](../../scripts/lab/ReadCost.swift) starts a nominal 110 ms synthetic response at or after 355 ms. The production [authorization](../../Sources/LightTTSRuntime/Insertion/PasteObservation.swift) expires at 550 ms. In one arm the reader itself sleeps. In the other a separate strict timer releases the reply. Each arm is repeated with and without a latency-critical activity. The experiment demands all 360 authorizations and no unsafe late decision. A refusal can be correct for a response that arrived too late. This is a synthetic stress case, separate from the receiver outcomes above.

“Unconfirmed” is the eventual paste evidence. “Late grant” uses the end of the observed read. “Last end” is the maximum observed read finish in ms after start. Read p50 / p95 measure the actual response duration. A positive miss count keeps the test red even if all eventual confirmations arrive.

| Job | Mode | Rows | No grant | Unconfirmed | Late grant | Read p50 ms | Read p95 ms | Last end ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [150907699868](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699868) · failure | Sleep | 90 | 51 | 0 | 0 | 197.684 | 264.611 | 629 |
| [150907699868](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699868) · failure | Independent timer | 90 | 0 | 0 | 0 | 112.237 | 120.189 | 491 |
| [150907699868](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699868) · failure | Sleep + activity | 90 | 53 | 0 | 0 | 205.625 | 262.503 | 760 |
| [150907699868](https://github.com/imraghavojha/lightstt/actions/runs/49059572233/job/150907699868) · failure | Independent timer + activity | 90 | 0 | 0 | 0 | 112.964 | 120.252 | 488 |
| [150934652061](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652061) · failure | Sleep | 90 | 23 | 0 | 0 | 170.752 | 243.716 | 614 |
| [150934652061](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652061) · failure | Independent timer | 90 | 0 | 0 | 0 | 111.968 | 120.150 | 487 |
| [150934652061](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652061) · failure | Sleep + activity | 90 | 24 | 0 | 0 | 168.441 | 258.323 | 626 |
| [150934652061](https://github.com/imraghavojha/lightstt/actions/runs/49067961250/job/150934652061) · failure | Independent timer + activity | 90 | 0 | 0 | 0 | 111.882 | 119.805 | 486 |
| [150986050223](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050223) · failure | Sleep | 90 | 1 | 0 | 0 | 156.653 | 185.907 | 554 |
| [150986050223](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050223) · failure | Independent timer | 90 | 0 | 0 | 0 | 110.497 | 116.176 | 482 |
| [150986050223](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050223) · failure | Sleep + activity | 90 | 1 | 0 | 0 | 170.892 | 187.412 | 551 |
| [150986050223](https://github.com/imraghavojha/lightstt/actions/runs/49084275971/job/150986050223) · failure | Independent timer + activity | 90 | 0 | 0 | 0 | 110.446 | 116.408 | 481 |

These results do not warrant extending the authorization period or sending Return on an ambiguous edit. See the archive for individual `paste.evidence`, `shift.*`, `web.dom`, `recipient.swap` and `read.time` rows.
