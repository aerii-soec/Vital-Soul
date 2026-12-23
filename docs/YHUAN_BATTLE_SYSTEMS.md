# Yhuan - The Broken Marionette

Step 24C ends Chapter 4. Chapter 5 is unlocked as a story hook; it has no new rooms or encounters in this pass.
See [the exact file inventory](STEP_24C_FILES.md).

## Region and puzzles

Yael's existing analysis opens YhuanApproach -> LastlightDistrict -> StoppedClockwork -> EmptyHouse -> LastMusicBox -> StillstringWalk -> HollowStage -> WaitingPulse. All seven rooms have authoritative exits, four cinematic party markers, two entry markers, revision replication and the existing Chapter 3-4 exploration OGG. Identical room music continues through transitions.

Slate floors, empty benches facing a stage, dead lamps, loose ribbons and neglected clockwork distinguish Lastlight from Lance's violent damage and Yael's dormancy. Native texture regions reuse the project's existing art. Yhuan's original 350x70 PNG is untouched. His dedicated SpriteFrames uses five 70x70 idle cells, explicitly shared by world/battle/friendly visuals. A world shadow remains inherited; battle art has no shadow. Small snapped offsets, suspended strings and a collapsed-to-lifted introduction surround the custom art rather than replacing it.

The recovery console advances deterministic STABLE -> UNSTABLE/retry 1 -> CRITICAL/retry 2 -> DROPOUT/STOP after three failed attempts. A subsequent deliberate interaction connects a manual bypass. It cannot reset all systems or become an endless retry loop. The state and bypass persist and appear on the environment display.

1. **Stopped Clockwork:** inspect force transfer. Gear III spins from its own motor without transferring force. Reconnect gear II to the output shaft after observing/bypassing the exhausted recovery loop. The right answer repairs one connection.
2. **Who Left First:** inspect the dried meal, outgoing luggage tracks, dead-lamp note and stopped clock. Reconstruct meal ended -> luggage left -> Yhuan's later footprints/note. He stayed last; no murder or Memory Layer is implied.
3. **Last Music Box:** the cylinder slots and visible symbols give I / II / empty spacer / IV. Keep the blank, rather than inventing a missing note. The restored sequence reveals strings leading toward the stage. Audio is unnecessary.

Investigations reuse InvestigationDefinition, InvestigationInteractable and ChoiceManager's majority overlay. All evidence and controls have ordinary Interact hitboxes and the shared exclamation indicator. One player can solve everything; 1-4 players share evidence, votes and host writes. Wrong answers preserve evidence/progress. Exits require completion flags. Revisions and existing pending epoch/step checks reject stale concurrent actions and room callbacks.

## Encounter and story boundaries

The host arc stages a black-faded, quiet introduction: collapsed puppet, wrist/head lifted by a real string, blue-eyed hesitant warning. A second deliberate interaction begins the confrontation. Pre-battle checkpoints use SaveManager; the arc releases its cutscene reservation for every terminal battle outcome and guards teardown/null multiplayer access.

The strings remain initially unexplained. Post-battle text identifies residual unstable Pulse instructions without inventing a puppeteer villain or claiming the strings were imaginary. Yhuan fears abandonment and lost control; he never becomes a cheerful comic reward.

The existing killed/peaceful architecture is retained. No neutral/collapsed outcome or optional short post-collapse attack is added: those would need a separate outcome/death phase contract. The lethal route still receives the full protected final, a quiet death and persistent absence through EnemyWorldPresence. The peaceful route shows an independent hand movement and requires explicit MERCY / SPARE. The party stays quietly afterward.

## String Tension and ACT

`BattleYhuan` supplies encounter rules to BattleModel/Controller. `tension` is an encounter-local float 0-100, displayed as LOOSE 0-24, PULLED 25-49, CONTROLLED 50-74, BOUND 75-99, FULL CONTROL 100. It is never a StoryManager flag or saved transient status.

Starting tension is 65 for six or more previous boss kills, 25 when peaceful outcomes outnumber kills, otherwise 40. A distinct encounter line reflects that history. Peaceful actions remain available on every route.

Each FIGHT adds 12 plus up to 15 from actual enemy-health fraction damaged. A turn with no communicating ACT adds 4. Player hits never raise tension. LISTEN -10, COMFORT -20, HOLD HIS HAND -15, command UNTANGLE -12; clamp after actions. Unique listened/comforted/held-hand flags advance trust; repeating one cannot substitute for all three. The command UNTANGLE consumes a reachable string once that turn and gives failure feedback if another participant already used it. After the final it is unavailable.

HOLD HIS HAND is nonromantic, has a small symbolic Soul approach during action resolution and suppresses one wall-hand layer during the next dodge. Host-locked hands remain. All three peaceful steps and tension <=35 enable STAY. STAY sets the existing protected-final test state, never immediate friendship. The state advances through AFRAID / RESISTING / LISTENING / UNSURE / TRUSTING / HOLDING_ON / FINAL_PERFORMANCE / FREE / SPAREABLE. A lethal-triggered final does not lock later peaceful recovery out.

Low tension seeds visibly snapped nondamaging string lanes, wider shockwave gaps and fewer/slower shadow echoes. Higher tension increases cadence/speed and real delayed layers without increasing base damage. Authored Parameters still override profile defaults before bounded chapter/turn/tension multipliers. Current player debug tuning is preserved: 25 HP and FIGHT damage 2 at implementation.

## Dodge interaction and arena

Two green-marked reachable knots use the existing Action input and mobile battle button (UNTANGLE; the same Action releases a caught Soul). The host checks session membership, world loaded state, battle/turn/phase, living Soul, cooldown, proximity <=24 and once-only consumption. Each knot reduces tension by 10, suppresses a hand layer for three seconds, weakens the next forced pull and widens the next contraction. It does not clear every attack or reset all future morphs. Two knots per dodge/final keep it limited and solo viable. Client requests never provide resulting state or target positions.

The shared BattleArenaMorph schedule supplies tall, narrow, shifted, diamond, small/large and standard shapes. Corner strings, destination outlines and barrier previews warn before changes. Diamond sections have short top/bottom partitions with a broad connected central crossing. Only actually displaced Souls receive the existing 0.18-second projection grace; no global Yhuan morph invulnerability is added. Knots track the current clamped geometry.

Grasp hits cause 0.85 seconds at 72% speed, never a stun; moving away from the grabbing side releases faster, and one Action releases immediately. Immunity is 3.5 seconds. Damage invulnerability/defend rules remain shared. Forced Dance pulls toward four distinct slot markers, capped at 9 (low tension) or 18 logical units/sec with normal movement retained. Untangle cancels the next three seconds of pull.

## Six signature attacks

| Signature | Shared analytic geometry and warnings |
| --- | --- |
| PUPPET'S LAMENT | Warned vertical/diagonal/crossing blue string segments, with seeded snapped harmless lanes at low tension. |
| PORCELAIN TEARS | Slow blue drops burst at the floor into four real porcelain fragments; high tension adds a delayed fragment. |
| DESPERATE GRASP | Alternating wall hands plus host-locked aimed hands, partial restraint, escape and immunity. |
| FORGOTTEN AUDIENCE | Real shadow circles/puppet silhouettes repeat after 0.8/0.5s, including marked past Soul positions. They are not fake James attacks. |
| EMPTY STAGE | A moving blue spotlight, dim but visible surroundings, expanding waves with a broad gap and bright silhouettes. |
| BROKEN MUSIC BOX | Orbiting gears, a visually skipped third beat and repeated second beat; the visible cue uses the actual attack interval. |

Seeded records are constructed once in the existing Timeline component. Position locks use the shared host round-robin living-Soul schedule; clients receive snapshots, not projectile RPCs. Normal selection avoids immediate repetition. Every attack also pressures host-locked positions so staying at the center is not a permanent safe plan.

## THE FINAL PERFORMANCE - exactly 90 seconds

HP <=25% or STAY triggers the existing protected final. FIGHT cannot bypass it. The shared BossFinalSequence gains optional ordered puppet phases while all existing bosses retain their previous stage handling.

| Time | Phase |
| --- | --- |
| 0-12 | STRING PRISON: three seeded four-second string clips; initial motionless beat then tightened strings and tall/narrow geometry. |
| 12-24 | SHATTERED MEMORIES: real tears and delayed audience echoes overlap. |
| 24-36 | FORCED DANCE: distinct marked Soul pulls, gears and warned strings. |
| 36-48 | HEARTBREAK: blue expanding gapped shockwave, tears and grasp together in a larger arena. |
| 48-66 | RANDOM FINAL PERFORMANCE: five 3.6s choices from the approved five combinations, without immediate repeats. |
| 66-84 | ALL SIX: a coherent six-signature passage in two nine-second groups of three layers, rather than six unrestricted streams at once. |
| 84-90 | THE LAST STRING: all earlier children have ended, standard arena, one host-locked slow strongly warned string; music continues through the ending. |

Approved random combinations: Lament+Tears, Grasp+EmptyStage, Audience+MusicBox, Tears+Audience+Lament, EmptyStage+Grasp+MusicBox. Tension changes density/gaps/pull strength, not damage. Final countdowns remain hidden. Yhuan's BGM stays audible through opening beats and The Last String, matching Yael's continuous BGM behavior. The assigned Yhuan OGG already has looping enabled; battle snapshots retain the current playback position.

The final ending leaves earlier hazards behind via segment `until` boundaries, then shows Yhuan's unstrung movement on peaceful progress. MERCY / SPARE remains an explicit subsequent choice. Lethal damage can resolve after the final; dead Yhuan has no visible sprite, live interaction or collision after reload/late join.

## Pulse record and Chapter 4 completion

Both outcomes unlock WaitingPulse. The record displays, in order:

```
REGIONAL RECOVERY: FAILED
NETWORK RECOVERY: SUSPENDED
REQUIRED SIGNATURE: VITAL
SIGNATURE STATUS: ABSENT
PULSE STATE: WAITING
```

After a pause:

```
RECOVERY WILL NOT CONTINUE UNTIL VITAL RETURNS
```

Mind explicitly concludes: **The Great Pulse is waiting for Vital.** Living Yhuan adds that it is waiting too; the killed route reaches the same essential clue without him. No gate depends on a living boss.

The next record names VITAL / JHEROME / NIM and directs investigation toward Jherome. It does not confirm that the four protagonists were Vital, who created/split Vital, why the Pulse needs him, merging/individuality consequences or ending choices. Chapter 5's future boss order remains JHEROME -> NIM -> VITAL; none are implemented or begun here.

Persistent global keys include puzzle evidence/progress/completions, recovery attempts/bypass, met/confrontation, outcome/completion, post-battle access and `fractures_pulse_waiting_for_vital`, `chapter_4_complete`, `chapter_4_completion_seen`, `chapter_5_unlocked`. Existing StoryManager snapshots/default restoration and SaveManager JSON/backups carry them without a save format change. Tension, restraints, consumed knots, shadows and final schedules are battle-only. The completion title says CHAPTER 4 COMPLETE / FRACTURES, uses the current title scene and sends the active title to peers becoming world-ready during its display.

## Validation scope and manual handoff

Static-only checks: GDScript parse/reload; scene and resource loading without instantiation; 82 registered room links/entry markers; inherited interaction hitboxes/revision paths; six normal attacks and six ACTs; five supplied sprite cells; typed persistent keys/investigation references; every major boss's final resource validation; all Chapter 4 dialogue graphs. No gameplay, attack timeline simulation, multiplayer suite, build/export or benchmark was run.

Manual verification still required: solo/2-4-player puzzle voting and disconnects, muted music-box readability, restoration mid-puzzle, both battle routes, each tension tier, reachable knots and once-only simultaneous actions, escape/catch immunity, mobile joystick plus Action comfort, morph partitions/projection, all final overlap gaps, 90-second finale/last string, late join and killed-boss restoration, Pulse reveal/title/save, and Android frame-time/memory. Static validation cannot establish difficulty, touch comfort or device performance.

Latest static result: **193 scripts, 244 scene/resource loads, 60 Chapter 4 dialogue graphs, 12 major-boss final schemas, 82 registered rooms; zero parser/schema/reference failures**. The Yhuan duration assertion is 90.0 seconds (the inherited inspector also prints Yael's unchanged 78.0-second duration). The engine reports the pre-existing sandbox Windows root certificate-store warning; no script/parser errors were reported. Export configuration remains all resources plus JSON/CFG include filters; no export was performed.


### Final pressure revision

The final now lasts 114 seconds: String Prison 0-24 (four six-second clips), Shattered Memories 24-48, Forced Dance 48-60, Heartbreak 60-72, Random Final Performance 72-90, All Six 90-108, and The Last String 108-114. Prison starts strings after 0.3 seconds and repeats waves at authored 0.85-second intervals (existing tension scaling still applies). Memories has 16 waves per component at 1.25-second intervals to sustain its longer phase.

Every final Puppets Lament appearance now uses up to ten columns and six rows of warned strings, omitting lines around a gradually moving 32-pixel refuge. Existing one-second warning and 0.38-second live cut remain. Normal attacks retain their original single-string behavior. The Last String now descends in multiple parallel strings around a warned narrow corridor at the original speed. All authored speed values, existing tension speed scaling, host geometry, the 64-hazard component pool, continuous BGM and player debug stats are preserved. Other overlapping attacks can still threaten the grid opening; it is not global immunity.

Static parsing/resource validation only; no gameplay or mobile difficulty test was run for this revision.
