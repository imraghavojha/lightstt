# Playback and volume ownership

[Study guide](../README.md) · [Source, job and measurement formats](../archive/README.md) · [Final verification](../../../VERIFICATION.md)

Read the decision first. Each expandable record links the exact revision to its workflow and individual jobs. Numbers in parentheses after results count retained measurement rows, including partial results. A successful negative control may demonstrate a defect. A failure in a reference, fixture or adverse control still appears as a failure.

## media

`cloud/lightstt-media-dec12` · last hosted branch tip [4d1a57b2](https://github.com/imraghavojha/lightstt/commit/4d1a57b2122c0972ab5ea583e3f5a558523b78bf) · local tip [`e85ef594` local](../archive/local-trees.json)

**Separate player presence, consent, command and observed state.** Two silent AppKit fixtures exposed incomplete event codes and missing launch dates. Use process lifetime as part of identity. [150614206949](https://github.com/imraghavojha/lightstt/actions/runs/48968665321/job/150614206949) observed −1744 for cross-process consent checks by PID and bundle. A same-process trial also failed to establish the full exchange. Do not prompt, change permissions or imply Music or Spotify was controlled. Exercise descriptor encoding, timeouts and state via a separate local transport. After an SDK type fix [150638464746](https://github.com/imraghavojha/lightstt/actions/runs/48976308044/job/150638464746) checked 20 start/stop cycles of a silent, all-zero virtual output stream. Activity alone cannot identify a player.

**Recover only playback the take owns.** [150616652398](https://github.com/imraghavojha/lightstt/actions/runs/48969445185/job/150616652398) reproduced item replacement without a pause notification. [150641707227](https://github.com/imraghavojha/lightstt/actions/runs/48977330084/job/150641707227) reproduced replacement within the reply itself. [150617157798](https://github.com/imraghavojha/lightstt/actions/runs/48969604850/job/150617157798) and [150642384405](https://github.com/imraghavojha/lightstt/actions/runs/48977541161/job/150642384405) verified checks around Pause and immediately before Play, including missing identifiers. Use the same opaque item for system playback and relinquish resume when identity is unknown. Retain the consent-blocked live test separately.

<details>
<summary>14 revision(s) · 8 failure, 4 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [bdba451c](https://github.com/imraghavojha/lightstt/commit/bdba451cc89c0a8218c4ebded49ca89ccd751ae4) Cross-check Apple events with two silent AppKit player processes `native-player` | **[lab 48968152724 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968152724)**<br>[silent-players · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48968152724/job/150612578976) (1) |
| [3d2e08bf](https://github.com/imraghavojha/lightstt/commit/3d2e08bf34b91548b4c1a4fd9f654134895127bb) Audit running-player identity fields and register full 32-bit event codes `native-player` | **[lab 48968409895 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968409895)**<br>[silent-players · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48968409895/job/150613394500) (3) |
| [a7e257f0](https://github.com/imraghavojha/lightstt/commit/a7e257f050c509b3457da937ddb524036777462c) Resolve player lifetime from its kernel start time when launchDate is missing `native-player` | **[lab 48968537460 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968537460)**<br>[silent-players · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48968537460/job/150613795939) (4) |
| [5e1f30f3](https://github.com/imraghavojha/lightstt/commit/5e1f30f322b23bb628c9eb87657c06929c9deb47) Compare PID and bundle Automation preflights without prompting in a packaged sender `native-player` | **[lab 48968665321 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968665321)**<br>[silent-players · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48968665321/job/150614206949) (6) |
| [1db60c3c](https://github.com/imraghavojha/lightstt/commit/1db60c3c9af041de5497d1b95ce180144de544d6) Exercise in-process Apple events independently of cross-process consent `self-player` | **[lab 48968820085 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48968820085)**<br>[local-events · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48968820085/job/150614715400) (4) |
| [9aa3333c](https://github.com/imraghavojha/lightstt/commit/9aa3333ca043b0ec47387cd7f395d24c34796dc1) Separate Automation transport and test descriptor encoding and readback locally `player-port` | **[lab 48969090899 · success](https://github.com/imraghavojha/lightstt/actions/runs/48969090899)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/48969090899/job/150615537167) (28) |
| [5278eac4](https://github.com/imraghavojha/lightstt/commit/5278eac43786c7b251d43a38265734599a772724) Reproduce track replacement when the first pause notification never arrived `player-port` | **[lab 48969445185 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48969445185)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48969445185/job/150616652398) (32) |
| [01c063b5](https://github.com/imraghavojha/lightstt/commit/01c063b5763482459575e766814ee9639fb871bc) Recheck the actual paused track before resuming even without notifications `player-port` | **[lab 48969604850 · success](https://github.com/imraghavojha/lightstt/actions/runs/48969604850)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/48969604850/job/150617157798) (34) |
| [e58b26b6](https://github.com/imraghavojha/lightstt/commit/e58b26b6af848332ef1fbc279f02dce79978dcae) Compare the production output-activity probe with independently observed all-zero VirtualMac callbacks `observe-output` | **[lab 48975803049 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48975803049)**<br>[observe-output · failure · compiler OutputWatch.swift:8](https://github.com/imraghavojha/lightstt/actions/runs/48975803049/job/150636859646) |
| [667048b2](https://github.com/imraghavojha/lightstt/commit/667048b2daf939a6352c819d38fd25ec3a6b6012) Use the SDK type for the Core Audio system object `observe-output` | **[lab 48976308044 · success](https://github.com/imraghavojha/lightstt/actions/runs/48976308044)**<br>[observe-output · success](https://github.com/imraghavojha/lightstt/actions/runs/48976308044/job/150638464746) (22) |
| [92168715](https://github.com/imraghavojha/lightstt/commit/92168715d45dd1e95b5796a89ae83b6f67e8fcdd) Use the verified descriptor baseline in the media fixture | No separate hosted run |
| [be0a9c02](https://github.com/imraghavojha/lightstt/commit/be0a9c026cdc90676e13715ddcb946ff425e9669) Reproduce an unintended resume after a track changes inside a pause reply `player-port` | **[lab 48977330084 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48977330084)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48977330084/job/150641707227) (38) |
| [4d1a57b2](https://github.com/imraghavojha/lightstt/commit/4d1a57b2122c0972ab5ea583e3f5a558523b78bf) Check the same item before sending pause, after pause and immediately before resume `player-port` | **[lab 48977541161 · success](https://github.com/imraghavojha/lightstt/actions/runs/48977541161)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/48977541161/job/150642384405) (42) |
| [`e85ef594` local](../archive/local-trees.json) Bind system playback to the same opaque item and fail closed on an unknown track | No separate hosted run |

</details>

## pauseproof

`cloud/lightstt-pauseproof-dec12` · last hosted branch tip [717631be](https://github.com/imraghavojha/lightstt/commit/717631beea768562bc539636ff202e6e6c143d11) · local tip [`5e796bd7` local](../archive/local-trees.json)

**A slow item query can make the observed player state stale.** [150703964498](https://github.com/imraghavojha/lightstt/actions/runs/48996838055/job/150703964498) placed manual Pause or Stop in that interval. Read transport again after the item query and invalidate a system snapshot if the subscription changes during setup. [150704877761](https://github.com/imraghavojha/lightstt/actions/runs/48997125290/job/150704877761) passed 50 native local exchanges including eight stale observations. Keep checks for all five contracts even during a single-seed replay. Apple Events do not make the final state query and a subsequent command atomic.

<details>
<summary>3 revision(s) · 1 failure, 1 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [7b3b385a](https://github.com/imraghavojha/lightstt/commit/7b3b385ae0bfb2066730c024b1a09ededd4096ad) Reproduce a manual pause or stop racing with player item lookup `player-port` | **[lab 48996838055 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48996838055)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/48996838055/job/150703964498) (50) |
| [717631be](https://github.com/imraghavojha/lightstt/commit/717631beea768562bc539636ff202e6e6c143d11) Verify transport after item IPC and invalidate stale Now Playing snapshots during subscribe `player-port` | **[lab 48997125290 · success](https://github.com/imraghavojha/lightstt/actions/runs/48997125290)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/48997125290/job/150704877761) (50) |
| [`5e796bd7` local](../archive/local-trees.json) Check all five transport contracts before faulting an item query, including in single-seed replay | No separate hosted run |

</details>

## track

`cloud/lightstt-track-dec12` · last hosted branch tip [63320a5e](https://github.com/imraghavojha/lightstt/commit/63320a5e4f43901be5dc14c60f061cc622ab2b2a)

**Close later races independently.** [150767696533](https://github.com/imraghavojha/lightstt/actions/runs/49016472657/job/150767696533) swapped the item inside the last paused-state query. [150768114245](https://github.com/imraghavojha/lightstt/actions/runs/49016608100/job/150768114245) passed 48 local descriptor cases after another check of both identity and state. [150796993776](https://github.com/imraghavojha/lightstt/actions/runs/49025510701/job/150796993776) then paused manually across rapid restarts, including a different track. [150797247253](https://github.com/imraghavojha/lightstt/actions/runs/49025590001/job/150797247253) passed after retiring superseded consent and consuming every resume attempt exactly once. Simulated five-take overlaps caught further lost-reply and replacement races. Require fresh matching system snapshots and consume an unanswered Play instead of replaying it. [150822663806](https://github.com/imraghavojha/lightstt/actions/runs/49033459225/job/150822663806) held replies at seven boundaries across 462 queued starts with no mixer changes. Separate permission and command races are covered below.

<details>
<summary>10 revision(s) · 2 failure, 3 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [9d834ef5](https://github.com/imraghavojha/lightstt/commit/9d834ef572cab2fe08e5dc55b7c4b35515861499) Reproduce silent track replacement during the last paused-state query `player-port` | **[lab 49016472657 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49016472657)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/49016472657/job/150767696533) (52) |
| [1d674020](https://github.com/imraghavojha/lightstt/commit/1d674020deedc513f179d14a63e219611db26a0d) Observe both player and item again after the transport replies before Play `player-port` | **[lab 49016608100 · success](https://github.com/imraghavojha/lightstt/actions/runs/49016608100)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49016608100/job/150768114245) (52) |
| [55aa3ff8](https://github.com/imraghavojha/lightstt/commit/55aa3ff80dd8a7f3d76bf09afb2dac9c50040c7d) Exercise state and item faults independently at both reads | No separate hosted run |
| [635d058b](https://github.com/imraghavojha/lightstt/commit/635d058b8b0d2a3f5527492ee9a4a14e3b3f48f5) Reproduce a user pause during rapid restart on the same and replacement tracks `player-port` | **[lab 49025510701 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49025510701)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/49025510701/job/150796993776) (56) |
| [e883831c](https://github.com/imraghavojha/lightstt/commit/e883831cd876a57f5dea0ee9f420d2ba4b2ad71b) Retire old direct-player consent on observed changes and consume every resume attempt once `player-port` | **[lab 49025590001 · success](https://github.com/imraghavojha/lightstt/actions/runs/49025590001)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49025590001/job/150797247253) (56) |
| [ff9f4cb6](https://github.com/imraghavojha/lightstt/commit/ff9f4cb6d865896e5b9ae75f291d8fa5d33e9538) Exercise 100,000 five-take player overlaps and a restart inside a lost Play reply | No separate hosted run |
| [8592c85b](https://github.com/imraghavojha/lightstt/commit/8592c85bf57adf006a041bffe0cc8f6995aeaf15) Use the combined audio gate, history and helper checks as controls | No separate hosted run |
| [dabb057b](https://github.com/imraghavojha/lightstt/commit/dabb057bcc9de46769d9aa6b3a531902ce41cb49) Reproduce replacement item and lost remote Play at recording handoff | No separate hosted run |
| [a31b0f07](https://github.com/imraghavojha/lightstt/commit/a31b0f07b1948a08af3c59d11d028dff36820fbb) Require two fresh Now Playing snapshots and consume even an unanswered Play | No separate hosted run |
| [63320a5e](https://github.com/imraghavojha/lightstt/commit/63320a5e4f43901be5dc14c60f061cc622ab2b2a) Hold AppKit audio queue replies at seven boundaries across 462 starts without touching the mixer `queued-players` | **[lab 49033459225 · success](https://github.com/imraghavojha/lightstt/actions/runs/49033459225)**<br>[queued-players · success](https://github.com/imraghavojha/lightstt/actions/runs/49033459225/job/150822663806) (56) |

</details>

## resume

`cloud/lightstt-resume-dec12` · local working branch · local tip [`8e31f2f8` local](../archive/local-trees.json)

**Keep the pending system pause with its original item.** In the `play-base` and `play-base3` Linux reproductions, A then B could cancel the newer claim, or resume A when it silently reappeared. Bind ownership to the opaque identity, test five cases and keep the replacement mutant failing for its intended reason. See [66e2129c](https://github.com/imraghavojha/lightstt/commit/66e2129c2d290a7e44a11301b186935deee5ebcb) and [a8d47b00](https://github.com/imraghavojha/lightstt/commit/a8d47b0055610eee572ed6a71ca09ae672e6a77d). This is simulated system playback.

<details>
<summary>1 revision(s) · no independent hosted run</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [`8e31f2f8` local](../archive/local-trees.json) Bind the pending Now Playing claim to the paused item across overlapping sessions | No separate hosted run |

</details>

## permissions

`cloud/lightstt-permissions-dec12` · last hosted branch tip [a41609eb](https://github.com/imraghavojha/lightstt/commit/a41609eb1aefcd0fb53712b55e399a6398420014)

**Keep one slow authorization or player from blocking everyone else.** After correcting OSStatus width, bound unattended checks and invalidate stale Settings results. Stalled preflight, Stop, restart and blocked restoration cases led to simultaneous read-only checks, bounded in-flight work per application and waking retired waits. [150855296762](https://github.com/imraghavojha/lightstt/actions/runs/49043527138/job/150855296762) observed four held restores yielding within 13–18 µs in the instrumented trial. [150870706924](https://github.com/imraghavojha/lightstt/actions/runs/49048222258/job/150870706924) showed a further 12/12 delays from serial command work. [150871352070](https://github.com/imraghavojha/lightstt/actions/runs/49048417966/job/150871352070) passed all 12 with independent owners, tested cancellation and Thread Sanitizer, then reproduced all 12 by deliberately restoring serialization.

**Resolve the address before the final check.** [150865184956](https://github.com/imraghavojha/lightstt/actions/runs/49046535313/job/150865184956) reproduced changes during a slow lookup. [150865771445](https://github.com/imraghavojha/lightstt/actions/runs/49046711573/job/150865771445) exercised the correction with both cancellation and manual control. Two later faults in [150881374539](https://github.com/imraghavojha/lightstt/actions/runs/49051492878/job/150881374539) changed transport after readback and before authorization, leaving both fixtures playing. Observe manual changes before Pause, then atomically consume internal consent before Play. [150881939289](https://github.com/imraghavojha/lightstt/actions/runs/49051665948/job/150881939289) and [150881940857](https://github.com/imraghavojha/lightstt/actions/runs/49051665948/job/150881940857) passed those cases. Carry asynchronous event records on the originating take. External process state can still change outside the client's last observation. These controls test the adapter with simulated observations, without Automation grants.

<details>
<summary>19 revision(s) · 5 failure, 8 success</summary>

| Revision and change | Run and checks with retained row counts |
|---|---|
| [1da29fac](https://github.com/imraghavojha/lightstt/commit/1da29fac48d6cb9314563b7143bd90eb20a7b92d) Bound unattended Automation checks, coalesce player changes and revoke stale Settings results `permission-order` `player-port` | **[lab 48991212676 · failure](https://github.com/imraghavojha/lightstt/actions/runs/48991212676)**<br>[player-descriptors · failure · compiler Adapter.swift:11](https://github.com/imraghavojha/lightstt/actions/runs/48991212676/job/150685969803)<br>[permission-order · failure · compiler SystemPlayerController.swift:12](https://github.com/imraghavojha/lightstt/actions/runs/48991212676/job/150685970100) |
| [14d9f283](https://github.com/imraghavojha/lightstt/commit/14d9f283389f06e9f30065a541d5b135e7f73906) Match native Automation constants at the signed OSStatus width `permission-order` `player-port` | **[lab 48991708636 · success](https://github.com/imraghavojha/lightstt/actions/runs/48991708636)**<br>[permission-order · success](https://github.com/imraghavojha/lightstt/actions/runs/48991708636/job/150687565905)<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/48991708636/job/150687566239) (42) |
| [a6a2071f](https://github.com/imraghavojha/lightstt/commit/a6a2071fcf9d038e980b08ef158f66fa9003ebc8) Use the integrated session, player and live input checks for overlapping preflights | No separate hosted run |
| [3b916809](https://github.com/imraghavojha/lightstt/commit/3b916809ce9a068276c80948c3be05ce31f3fc56) Reproduce an authorized second player waiting behind the first permission probe | No separate hosted run |
| [d74a916d](https://github.com/imraghavojha/lightstt/commit/d74a916dcb7c32fc415472c7d9a307909b78ff2b) Issue simultaneous read-only permission checks and pause an authorized player as soon as the reply arrives | No separate hosted run |
| [9cb7eb46](https://github.com/imraghavojha/lightstt/commit/9cb7eb467046cc204e0dbee39f528002e219d223) Detect cancellation waiting behind an obsolete grant while an authorized player needs to resume | No separate hosted run |
| [5f8fc73d](https://github.com/imraghavojha/lightstt/commit/5f8fc73dd6db065add1ea841de0f7392a0707dd5) Wake the serialized player queue on Stop or restart and bound outstanding preflights per application `player-port` | **[lab 49043114207 · success](https://github.com/imraghavojha/lightstt/actions/runs/49043114207)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49043114207/job/150854002877) (64) |
| [000fd20c](https://github.com/imraghavojha/lightstt/commit/000fd20c6aedca513171bb1c596990439c9db936) Catch blocked restoration of an unrelated player and restart waiting on stale authorization | No separate hosted run |
| [c8448c9f](https://github.com/imraghavojha/lightstt/commit/c8448c9f473f0aaf88ca9170c84567e77c45ba96) Retire pending Play preflights on restart while preserving only confirmed ownership `player-port` | **[lab 49043527138 · success](https://github.com/imraghavojha/lightstt/actions/runs/49043527138)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49043527138/job/150855296762) (76) |
| [7ef190a1](https://github.com/imraghavojha/lightstt/commit/7ef190a1579897fcc5c4bda9570e22c635dad952) Check the updated player mutation locations in this study | No separate hosted run |
| [b70f3ecb](https://github.com/imraghavojha/lightstt/commit/b70f3ecbe5b2d8238ae48e1d1fc192f07cc9bb07) Keep late player and mixer evidence on the originating take and audit observed Play replies | No separate hosted run |
| [370ff7e1](https://github.com/imraghavojha/lightstt/commit/370ff7e1beb22d5cb1ce65137ff5d6c12a6d5198) Check displaced direct media commands on release 50925ae | No separate hosted run |
| [09e85bc8](https://github.com/imraghavojha/lightstt/commit/09e85bc8f28db5144c34b0f1f2e620a0838bf700) Interleave cancel, new recording and manual pause during the final Apple event address lookup `player-port` | **[lab 49046535313 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49046535313)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/49046535313/job/150865184956) (62) |
| [aa410f1a](https://github.com/imraghavojha/lightstt/commit/aa410f1ac3a21b591c483daf42dda55a1f544cfa) Address direct player requests before rechecking the user and recording generation `player-port` | **[lab 49046711573 · success](https://github.com/imraghavojha/lightstt/actions/runs/49046711573)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49046711573/job/150865771445) (82) |
| [e4d7bfed](https://github.com/imraghavojha/lightstt/commit/e4d7bfedc65959408049c68103c3a149a69da532) Block the first of two silent players at every state and command boundary `independent` | **[lab 49048222258 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49048222258)**<br>[independent · failure](https://github.com/imraghavojha/lightstt/actions/runs/49048222258/job/150870706924) (13) |
| [52f53d84](https://github.com/imraghavojha/lightstt/commit/52f53d848fd69648a3c537e641fc5f62a7368a8c) Isolate pause ownership and Apple event replies by application and wake all retired checks `independent` | **[lab 49048417966 · success](https://github.com/imraghavojha/lightstt/actions/runs/49048417966)**<br>[independent · success](https://github.com/imraghavojha/lightstt/actions/runs/49048417966/job/150871352070) (105) |
| [5a2eeb1f](https://github.com/imraghavojha/lightstt/commit/5a2eeb1fdca7d26187f48e7b888f994269ae5853) Align media handoff probe with current Apple Silicon controls | No separate hosted run |
| [9bc1fcc7](https://github.com/imraghavojha/lightstt/commit/9bc1fcc70f3394fb66122c6252cf98de2b9fb6fe) Interrupt both native transport commands after readback and before playback ownership changes `player-port` | **[lab 49051492878 · failure](https://github.com/imraghavojha/lightstt/actions/runs/49051492878)**<br>[player-descriptors · failure · assertion](https://github.com/imraghavojha/lightstt/actions/runs/49051492878/job/150881374539) (66) |
| [a41609eb](https://github.com/imraghavojha/lightstt/commit/a41609eb1aefcd0fb53712b55e399a6398420014) Observe manual transport changes before Pausing and atomically consume authorization before Play `player-port` `independent` | **[lab 49051665948 · success](https://github.com/imraghavojha/lightstt/actions/runs/49051665948)**<br>[player-descriptors · success](https://github.com/imraghavojha/lightstt/actions/runs/49051665948/job/150881939289) (86)<br>[independent · success](https://github.com/imraghavojha/lightstt/actions/runs/49051665948/job/150881940857) (109) |

</details>
