# Step 28 - Full game integration audit

This is a **static integration audit**, not a claim of completed playtesting.
No game scene, gameplay simulation, test suite, multiplayer instance, benchmark,
build or export was run. The user-managed pre-Jherome save was left untouched.
All prior dirty Step 26/27 work, artwork, tuning and debug stat values were preserved.

## 1. Files created

Three documentation artifacts: this report, [campaign graph](STEP_28_CAMPAIGN_GRAPH.md),
and [exact file inventory](STEP_28_FILES.md).

## 2. Files modified

26 files, detailed in the inventory. Changes extend current owners rather than add
autoloads, battle systems, route calculators or a second cinematic framework.
Thirteen are room scene files containing spawn-marker corrections only.

## 3. Campaign progression issues found

- James's resource omitted `enemy_id`, loading as `dummy` despite being James. This
  bypassed identity-specific dispatch and was inconsistent with other major bosses.
- Chapter 5's opening set its started/title flags without advancing `chapter` to 5.
- The battle entry guard rejected killed outcomes but did not centrally reject an
  already completed nonlethal boss. Individual arcs guarded this, but the shared
  entry point did not enforce the same rule.
- Ordinary story writes could revise completed boss outcomes before the final
  ending, potentially changing the twelve-boss route.
- Inherited/default spawn aliases in thirteen rooms overlapped rectangle walls,
  obstacles or banks for one or more party slots. Current authored campaign exits
  use safe west/east markers, but those aliases remained loadable checkpoints.
- Credits published completion and unlocked history before confirming the final
  campaign write. A disk error could momentarily present an unsaved completion.
- A malformed required story dictionary could fall through to fresh defaults.
- Reconnect tokens restored story identity but did not restore its original slot.
- Some battle helper caches and cutscene effects survived their intended boundary;
  ending montage snapshots could recreate the same room art unnecessarily.

## 4. Repairs

- Set James's enemy ID to `james`; retained every attack parameter, health value,
  SpriteFrames resource and final phase.
- Set chapter=5 in the existing opening; StoryManager normalizes older saves from
  already-established chapter-start flags without replaying chapter introductions.
- Reject completed encounters at BattleController.begin; latch completed boss
  outcome/completion fields in StoryManager. New campaign/reset and validated save
  restore retain their explicit paths.
- Move the 26 unsafe fallback entry aliases to each room's existing safe west-entry
  position and 24-unit party spacing. Active exit destinations and room art remain.
- Save the completed-credit story snapshot first, then publish the completion card
  and local unlocked-ending history. Failed writes retain the credits checkpoint.
- Reject missing/wrong required story dictionaries and incompatible committed
  ending snapshots before applying them; optional fields still receive defaults.
- Check temporary-file write errors before rotating a good save. Failed profile
  writes remain dirty and retry at lifecycle flush instead of silently losing history.
- Remember original slots for host-issued same-session identities; reclaim a free
  slot on reconnect, or clearly reject reconnect if that slot is occupied. An
  existing player is never moved or displaced to satisfy another reconnect.
- Reset audience, momentum, dormancy scratch state and momentum event caches at
  encounter boundaries. Finish releases cutscene presentation effects.
- Deduplicate montage shots by beat ID, stop inactive credits processing, and clear
  ending audio overrides when returning to an unfinished campaign.
- Replace two UID-only autoload declarations with explicit script paths; remove a
  stray BOM-encoded duplicate config key. Existing autoload order is unchanged.
- Guard debug stat overrides, test CLI entry points and the choice-demo helper with
  debug-build checks. Retain the edited 2500 debug HP / 222 debug FIGHT values;
  the override remains opt-in and was not used for balance decisions.

## 5. Chapter-by-chapter status

| Chapter | Static integration status | Manual verification still needed |
| --- | --- | --- |
| Arrival / 1 | Startup, lobby, Arrival checkpoints, Leynard -> Wilson -> Rjay, post-boss flags and Chapter 2 gate traced. All three have persistent final outcomes and mandatory final resources. | Intro/private and party choices, calibration/relay puzzles, lethal and peaceful paths, post-boss Continue/cinematics. |
| 2 | Emman -> Janella -> Jhanell puzzle gates, saved completion and RootSanctuary -> OldQuarter transition traced. Reveal remains the earlier four-person origin clue, not Nim's complete explanation. | Touch mixer/connection/garden controls, individual Echo choice, all outcomes and chapter completion. |
| 3 | James -> Stanly -> Renz and TrialArchive -> FracturesApproach traced. Archive names Vital; no full Nim truth sequence was moved earlier. James ID repaired. | Focus/True Sight, audience, Brace/Momentum, final phases and archive sequence. |
| 4 | Lance -> Yael -> Yhuan, WaitingPulse analysis/hook and gated AncientApproach transition traced. Morph, gravity and string mechanics remain battle-owned. | Each puzzle on touch, dormant clocks, arena resizing, string finale and one-shot chapter transition. |
| 5 | Numeric chapter repaired. Jherome -> records -> NimObservation/NimChamber -> VitalThreshold/PulseHeart gates traced for all three routes. | Each Jherome variant, Pacifist Nim trust, Neutral mandatory Nim final, Genocide synchronized death, all Vital variants. |

## 6. Route logic

CampaignRoutes remains the only classifier: all twelve required encounters must be
complete; 0 killed -> Pacifist, 1-11 -> Neutral, 12 -> Genocide. Incomplete campaigns
remain pending. Jherome, Nim, Vital, Gamble, damage and unrelated choices do not
contribute kills. Completed outcomes cannot now be revised by ordinary story writes.
Save restore and host-to-client snapshots rederive the same value.

## 7. Boss persistence

All fifteen major boss identities (with three Vital resource variants) were traced
through outcome/completion keys, arc gates and presence. Killed bosses retain hidden,
disabled visuals/interactions/colliders through EnemyWorldPresence or Vital's existing
presence rules. Resolved survivors can have follow-up dialogue but cannot restart
combat through the controller. Nim's Genocide death remains a persisted story event;
Neutral Nim is nonlethal; Pacifist Nim has no battle. Epilogue actors require explicit
survival predicates. No bodies/nodes were deleted, preserving replication paths.

## 8. Battle cleanup

Phase exit clears attack timelines, hazards, personal arenas, resonance/control
state and Gamble; END/IDLE now additionally reset helper caches. Model initialization
starts fresh members, HP, boss state and meters. Focus, phase/gravity, Brace, string,
corruption and final-boss meters remain encounter-local. BattleScreenShake resets
outside DODGE; BattleView/AudioManager select exploration audio when battle closes.
Runtime interruption and sequential-fight checks remain manual.

## 9. Gamble

Visible commands remain FIGHT / ACT / GAMBLE / MERCY; DEFEND is internal timeout
guard. MERCY intentionally delegates to the existing eligible spare ACT rather
than entering the model's ordinary command index. No normal ITEM command remains
in runtime scripts. Host-only result generation, seeded reels, one-action reservation,
spin lock, one-time effect application, six symbols, pair/triple metadata, capped
modifiers and minimum-one self-damage were inspected. JACKPOT cannot write story,
route, boss friendliness, phase completion or final flags. Healing respects the
active Jherome HP cap; forced gravity/inversion remain boss rules. No balance changes.

## 10. Save/load

Existing version-1 JSON shape, backup/rotation, host profile-history remapping,
room-entry identifiers, world state, story defaults, settings and unlocked endings
remain. Missing required dictionaries/invalid committed endings are rejected before
story application. Old numeric chapter metadata is repaired from existing flags.
Temporary battle/Gamble state is absent from campaign serialization. Write failures
preserve the previous good save and do not publish completion. Optional history
field defaults remain compatible; no campaign is erased or rewritten by this audit.

## 11. Solo

The recent OfflineMultiplayerPeer host session is preserved: no UDP/relay is needed
for Web Play Solo, host is registered/ready, world readiness includes local peer 1,
and absent companions do not create remote-player barriers. Native Local/IP hosting
with one participant remains available. No change to the recent Web solo fix.

## 12. Multiplayer authority

Host still owns movement simulation, interaction distance/revision validation,
room transitions, world/story snapshots, battle results, Gamble, final vote decisions
and campaign writes. NetworkInput has peer ownership but Player/state authority stays
host. Roster registration and max four players remain centralized. Reliable story,
choice and cutscene RPCs validate authority; action requests validate sender/member,
battle/turn/phase. No backend authority or host migration was introduced.

## 13. Late join

World spawners reveal only after matching world paths are ready; story/puzzle state,
current room, roster and active battle views are sent by current owners. Existing
battles treat newcomers as spectators (UI explicitly says so); they do not inherit
another Soul's frozen final consent. Cutscene snapshot includes locks, camera,
actor poses/effects and last epilogue beat. Credits send elapsed/rate snapshots.
Duplicate ending shot reconstruction is now suppressed. Actual packet ordering
and arrival during transitions still require manual multi-instance verification.

## 14. Disconnects / identities

Disconnected actors and battle participants are removed, transition barriers shrink,
shared dialogue driver falls back to host and choices use existing rules. A Neutral
merge refusal/disconnect is an immediate veto. Same-session reconnects recover their
original free slot through the host-issued resume identity, not a claimed peer ID.
If someone else occupies it, the reconnect gets a clear explanation instead of a
silent identity swap. Host close uses existing clean title return; no migration.
A fresh host session/save reload restores profile history, while slot allocation
still follows that new session's roster; cross-session slot reservation is not a
new persistence/migration system added in this audit.

## 15. Cutscenes / dialogue

All 375 dialogue graphs parse with valid definition references. Two other JSON files
are authored choice menus, deliberately not dialogue graphs. Chapter-specific
one-shot flags, alive/dead post-boss branches and existing reveal order were reviewed.
CutsceneDirector still controls camera/fades/input; finish now clears presentation
effects. Local touch input release gates remain. No second director or writing rewrite.
Static `$Node` path inspection across packed/inherited scenes found no missing paths;
dynamic/constructed paths and timing still need runtime checks.

## 16. UI / mobile

Existing safe-area controls, landscape 640x360 viewport scaling, touch action sharing,
52-unit choice rows, 48-unit ending/Gamble/menu buttons, ACT paging and responsive
battle control bounds were inspected. Credits retain keyboard/gamepad focus,
three-second real-time skip protection and explicit confirmation. Inactive credits
stop processing. No visual redesign or rendered-frame verification was performed.

## 17. Web

ENet hosting/joining remains explicitly blocked on Web; Play Solo remains exposed.
Relay configuration is currently empty and produces a clear unavailable message
without disabling solo. WSS foundation, cancellation and timeout paths remain.
No required OS shell/process calls or desktop filesystem paths were found in campaign
scripts. Saves remain user://. No export preset, threading, signing or credentials
were changed. Browser storage, audio autoplay and single-threaded loading need manual
browser verification; a functioning deployed relay was not available or tested.

## 18. Audio / camera

Existing same-track exploration continuity is preserved. BattleView switches tracks;
shake envelopes reset; director finish restores its camera and clears effects.
Ending overrides now release and reselect current room/menu tracks when leaving
ending presentation. DEAD PULSE still fades existing music/assigned ambience to
silence with no fanfare. No audio files were added or replaced. Manual ears/frames
are required to verify transition timing and viewport/camera feel.

## 19. Endings / credits

Resolver mapping remains strict: Pacifist -> VITAL SOUL; unanimous Neutral -> ONE
SOUL; other definitive Neutral decision -> FOUR SOULS; finalized Genocide Vital death
-> DEAD PULSE. The ending ID is committed before irreversible presentation. Credits
completion is now written before publishing the completion screen/history, avoiding
transient unsaved completion on failed writes. Old presentation checkpoints remain
resumable. Aerii, actual Godot notices and runtime BuildInfo version are reused;
no unsupported asset/license attribution was fabricated.

## 20. Obsolete/placeholders

Removed only the stray duplicate project configuration key and disabled release
access to development shortcuts. Kept the three disconnected development rooms,
unused reusable classes/scenes, historical documents and empty editable boss frames.
No file was deleted based on a superficial orphan scan. Existing Step 26 test-file
changes were left alone; no tests were added or run.

## 21. Static validation

Godot 4.7.2 metadata/parser inspection: **236 scripts, 424 scene/resource files,
375 dialogue graphs, 90 room IDs, 178 exits, 87 reachable campaign rooms**.
No parser/resource/exit/declared-gate-flag errors. No missing literal `$Node` paths in
packed/inherited scene metadata. Axis-aligned static rectangle overlap review for
the four 10x8 player footprints at authored entries now has no flagged overlaps.
This is not a physics simulation; runtime state-dependent colliders and shape types
outside that narrow metadata scan still need manual review. Boss IDs, required final
resources, all 42 ending beats / 34 ending dialogue graphs, ending IDs and epilogue
guards passed. Gamble metadata passed six symbols, total weight 100, three reels and
a 48-unit minimum SPIN target; no rolls or simulations were executed.
`git diff --check` passes. The engine emits the environment's existing root-certificate
store message; it did not prevent script/resource loading.

## 22. Remaining known risks

- No runtime playthrough, rendered UI/layout review, audio playback or networking
  exercise was authorized, so static success cannot certify a complete playthrough.
- Slot recovery is same-session resume-token based; a fresh host session still uses
  its new roster's slots. Profile history persistence does not imply host migration
  or automatic persistent four-slot reservations across separate hosting sessions.
- Internet relay URL is unset; Internet rooms remain intentionally unavailable until
  configured. No live service was contacted.
- Axis-aligned entry sanity checks do not replace testing dynamic bridge/gravity
  collision, puzzles, party movement or mobile safe-area layouts.
- Interrupted epilogue shots/credits can replay from their saved presentation
  checkpoint; the committed ending and consent do not reroll.
- Semantic save rejection reports an error; users may need their existing recovery
  backup if the primary is parseable JSON but contains incompatible campaign data.

## 23. Manual verification checklist

1. Start fresh through startup/menu, native lobby and Web Play Solo; cancel unavailable
   Internet-room requests and confirm solo/native IP still work.
2. Play Chapters 1-4 in order: all twelve puzzle/boss/post-boss gates and chapter cards.
   Specifically check James's restored identity/Focus and every mandatory final.
3. Save/reload after each boss; revisit a killed boss and a resolved survivor. Verify
   no repeat combat, route changes, blocker colliders or duplicated story triggers.
4. Try all party sizes and the repaired fallback/default entry markers, plus ordinary
   east/west travel. Check notched/wide/narrow landscape UI and touch puzzle controls.
5. Run two fights consecutively and after a defeat: Focus, audience, Momentum/Brace,
   Fracture/dormancy/strings, gravity, corruption, Convergence and Gamble must reset.
6. Confirm editor debug overrides still honor the intentional 2500/222 values when
   enabled; release UI/normal stats must not expose or apply those debug helpers.
7. Play Jherome/Nim/Vital on Pacifist, Neutral and Genocide; check redacted ACT, active
   HP cap, inversion, nonlethal Nim, synchronized Nim death and required final phases.
8. In Neutral final consent, test solo YES/NO, multiplayer all YES, one NO while
   others wait, and disconnect during human/Echo replies. Nobody forces another YES.
9. Late join during exploration, battle, dialogue, room fade, ending shot and credits;
   verify spectator status and identical host story/route/room/ending state.
10. Disconnect/reconnect with another slot vacant: reclaim the original free slot.
    If occupied, expect the explicit rejection. Check fresh-host/save-load roster
    order separately; no cross-session slot reservation is claimed.
11. Finish all four endings; check boss survival guards, signatures, audio/silence,
    montage pacing, credits speed/skip/notices, completion/history and shared title return.
12. Reload at ending checkpoints; induce a save failure in a disposable manual setup
    and verify no completion card/history before the final write succeeds, then retry.
    Confirm missing/invalid saves show errors without wiping the existing campaign.
13. Close host/client and return to title during allowed sequences; check no lingering
    music, shake, input capture, peer/lobby state, cutscene lock or runtime players.

## Coverage of requested audit phases

| Phases | Inspection coverage |
| --- | --- |
| 1-2 | Project/autoload/startup composition, literal resource paths and full room/exit graph. |
| 3-7 | Chapter arcs, sequence data, boss keys, puzzle gates and all Chapter 5 route variants. |
| 8-9 | Twelve-boss classifier, outcome latches, survivor/death presence and ending predicates. |
| 10-12 | Battle teardown, command mapping, Gamble metadata/caps, mandatory phase guards. |
| 13-14 | Save schema/defaults/restore checks, disk failure ordering, safe entry aliases. |
| 15-18 | Host/peer input authority, roster identities, late-join snapshots and disconnect paths. |
| 19-21 | OfflineMultiplayerPeer solo, native ENet guards and unavailable WSS relay behavior. |
| 22-25 | Director lifecycle, dialogue graph validation, interaction reach/revisions, spawn metadata. |
| 26-29 | Focus/navigation, 640x360/safe-area controls, touch actions and Web API assumptions. |
| 30-33 | Music/camera/shake cleanup, inactive processing, signal wiring and static node paths. |
| 34-35 | Registration/save errors and canonical typed story/outcome flags. |
| 36-40 | Resolver/consent/checkpoints/credits, title cleanup, invalid-state rejection, debug guards. |
| 41-42 | Parser/resource/metadata checks only; all prohibited runtime/testing/build actions omitted. |

Step 29 was not started.
