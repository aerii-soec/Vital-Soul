# Chapter 5 - VITAL / Step 25A

Vital Soul - Original game/story by Aerii.
© 2026 Aerii. All rights reserved.
Ownership notice applies to Aerii-owned original material only; third-party rights remain separate.

This pass implements **Neutral Jherome only**. Pacifist and Genocide Jherome, Nim's boss and Vital's boss remain deferred. No alternative route can accidentally start the Neutral battle: both the interactable and host controller reject it.

## Authoritative global route

`CampaignRoutes` is a small pure classifier used by the existing StoryManager, not a new manager/autoload. Its sole inputs are these existing campaign boss records, in order: Leynard, Wilson, Rjay, Emman, Janella, Jhanell, James, Stanly, Renz, Lance, Yael, Yhuan. Every binding is `<id>_boss_outcome` and `<id>_boss_complete`, matching the actual enemy definitions. Jherome, dialogue choices, normal enemies and NPC kills are excluded.

A valid completed record requires its completion flag plus an outcome the current architecture supports: `killed`, or nonlethal `peaceful` / `victory`. Missing/contradictory records leave `campaign_route = "pending"`; absence of history never counts as twelve survivors. `killed_boss_count` still reports the recorded lethal count.

| All 12 completed | Authoritative `campaign_route` |
| --- | --- |
| 0 killed, all survived | `pacifist` |
| 1 through 11 killed | `neutral` |
| 12 killed | `genocide` |
| Incomplete/unknown encounter records | `pending` |

StoryManager recomputes both derived fields atomically before emitting a replacement batch: normal writes, reset, host save restoration and received host snapshots all remain consistent. Direct variable/dialogue writes to these fields are rejected. Joining profiles only add player variables; local history cannot replace host globals. Existing replication and JSON snapshots carry route/outcome state through transitions, saves, late join and reconnect. Old saved cached classifications are recomputed from outcomes. `jherome_route_variant` records the historically selected encounter, not a second campaign classifier.

Pending history cannot enter the oldest halls. Completed Pacifist/Genocide campaigns may walk the common approach but receive a safe deferred notice at Jherome; no Neutral dialogue, Surprise Combo or damage is substituted for their future dedicated encounter.

## No-puzzle approach and art

WaitingPulse's post-Chapter-4 exit leads through **AncientApproach -> CreatorsPassage -> OriginHall -> JheromeChamber**. There are no switches, investigations, fetches, platform puzzles, combat rooms or required inspectable solutions. The four rooms use existing native pixel materials, deep vistas, large manuscript columns, old work desks and quiet carvings. Inspectables are optional. The chapter opening briefly frames the architecture and displays CHAPTER 5 / VITAL using the existing replicated title scene. BGM currently reuses an existing world track and identical tracks continue across rooms.

No custom Jherome art was found. `art/characters/monsters/jherome/jherome_sprite_frames.tres` contains an editable looping empty `idle`, explicitly wired into world, battle and friendly visuals. A visible coat/quill/manuscript placeholder remains until valid frames are supplied. Put PNGs in that folder and follow its README; cell dimensions are not guessed. The world inherits a ground shadow, while battle art has none. A right-side track proxy also uses valid idle art when supplied.

## First meeting and mandatory opening

Interaction stages the party under black fade, starts the existing Battle scene, then runs data-driven shared dialogue during START. DialogueManager has a narrowly guarded battle-intro entry point for this Neutral START state; normal dialogue remains blocked during combat. The existing DialogueBox is above the battle layer. Battle input yields to it and Cancel cannot skip the mandatory meeting.

Jherome is calm, familiar with the Souls, acknowledges Vital personally and confirms that he authored Vital's beginning. He admits controlling the historical account without explaining the full Nim story. A data branch reacts to the authoritative lethal count; it does not determine the route.

There is no first command phase. After dialogue, START goes directly to enemy attack and **SURPRISE COMBO**. No FIGHT/ACT/ITEM/DEFEND request is accepted beforehand.

The first **10 seconds** are a rightward-moving manuscript racetrack: scrolling crisp boundaries/speed marks, bounded Soul-relative framing, right-side Creator/quill, lane fans and fast host-locked aimed shots. Aim samples are distributed across living Souls using the current deterministic target scheduler. Initial shots use a small intent prediction; the final uses stronger bounded prediction. Origins and endpoints are fixed after lock: shots never home or curve after firing. The presentation is a scrolling battle window rather than an enormous physics world.

At 10 seconds the track hazards end. Personal boxes begin with safe resets:

| Party | Opening box assignment | Total opening, including track/resets |
| --- | --- | --- |
| 1 | Boxes 1,2,3,4, each 5s; 0.5s before each box | 32s |
| 2 | P1: 1 then 3; P2: 2 then 4; each 8s; 0.5s resets | 27s |
| 3 | P1/2/3: boxes 1/2/3 for 10s; then separate identical box 4 for all for 10s; 0.5s resets | 31s |
| 4 | P1/2/3/4: boxes 1/2/3/4 simultaneously for 10s; 0.5s entry reset | 20.5s |

Ranks follow stable current battle/campaign slot ordering, never a random assignment. Disconnecting removes that peer's personal state without moving survivors mid-wave.

## Reusable personal modes

`BattlePersonalArenas` keeps up to four lightweight independent arena states in one battle. Each uses normalized 288x112 coordinates, its own movement interpretation, deterministic seed and bounded hazard pool. It creates no extra world, heavyweight CharacterBody, enemy AI or second player. Each device emphasizes its local arena, with compact party-mode statuses; ordinary shared Soul proxies are hidden during trials and restored afterward.

1. **PERFECT PARRY:** Soul fixed at center; joystick/keyboard directions set cardinal facing. Action succeeds only within a 0.28s impact window and while facing the incoming shot. A reticle/ring and approach show timing. Successful shots become harmless. Normal impacts are spaced 0.70s apart, hard 0.52s; no simultaneous opposite parry is required.
2. **DIVIDED SELF:** normal joystick movement controls Soul; Body Echo is exactly `arena_size - soul_position`, so both move symmetrically and oppositely. Fixed mirrored waves alternate central/outer routes with visual warnings, including corner coverage. No aimed bullets are added to this box. Soul and Body are checked separately and share HP: one representation hit =1, both hit in the same evaluation window =2 total. Many overlapping records cannot multiply that event; shared 0.65s i-frames apply.
3. **THREE PLATFORMS:** x fixed; UP/DOWN changes one lane on a directional input edge, at y24/56/88. Horizontal input is ignored. Fast side shots preview dangerous lanes. Hard waves threaten two lanes while retaining one safe lane per wave.
4. **SHIFTING GRAVITY:** free movement is replaced by seeded cardinal gravity. Opposite-gravity joystick input launches against it; release is required before another jump. Next-direction arrows preview changes. The gravity-side damage band flashes, then activates at 1.35-1.70s of its cycle. Gravity 360, jump 180 and bounded velocity permit a meaningful jump arc. Cycles are 2.8s normal / 2.4s hard, with no immediate repeated direction.

Safe resets clear earlier hazards and recenter/reinitialize mode state. Reunification clears restrictions, Body Echo and personal input interpretation, restores shared movement and safely positions the party. Fallen Souls stop receiving personal targeting; disconnected arenas are removed. No sequence waits for a dead/disconnected player to confirm completion.

## ACT destruction

Only after surviving the complete opening does the command row appear. The host locks command submission for 1.4s while a mouse-transparent ink overlay crosses ACT, and the slot becomes REDACTED. A short line reads: “No. Not this time.”

The actual global command scene/resource is retained. The flag is encounter-local `act_command_disabled`; host ACT validation rejects requests, touch/native activation is disabled, and keyboard/gamepad neighbors skip the nonfocusable ACT slot. ITEM, FIGHT and the current DEFEND command remain available. Closing the encounter clears the restriction; a new battle also initializes fresh enemy state. Original ACT font size is restored.

## Six normal attacks

The existing seeded host RNG selects these six without immediate repeats; The Final Sentence is not in this pool. Normal/hard resources are editable in `data/enemies/jherome.tres`, with explicit Parameters taking precedence over Chapter 5 profile defaults. At <=70% HP the harder pool is used; later turns add bounded growth, not unbounded speed.

| Fixed name | Mechanics |
| --- | --- |
| INKSTROKE BARRAGE | Purple previews become horizontal/vertical/diagonal ink segments, overlapping short cuts and targeted shots; wide/tall/standard reformatting. |
| UNFINISHED MANUSCRIPT | Edge books emit curved pages; bright page splitting produces fragments; closing books release one final burst. Large geometry gives trajectories room. |
| CORRUPTED PARAGRAPH | Previewed manuscript blocks erupt while the safe column cycles; current arena-local geometry determines zones. |
| AUTHOR'S DECREE | Sequential STILL / MOVE / REVERSE. STILL tolerates tiny motion/drift; MOVE punishes prolonged stillness through delayed strikes. REVERSE projectiles freeze then retrace their path. Contradictory decrees never overlap. |
| REDACTED REALITY | Warned alternating strips become genuinely unusable arena regions through BattleArenaMorph, then restore. Only displaced Souls receive projection grace. Targeted shots prevent permanent center camping. |
| ECHOES OF THE WRITTEN | Bounded 10Hz player-position history drives delayed real shadow contact hazards and fixed shots toward their corresponding originals. Each player has one echo; no exponential copies. |

STILL checks both actual movement and meaningful input so forced morph projection alone is not treated as disobedience. Authoritative history is bounded to 36 samples. Echo origins/targets and decree events are locked by the host, delivered as bounded event metadata; only four delayed echo positions join the normal Soul frame. Projectiles are not synchronized individually every frame.

## Protected final - THE FINAL SENTENCE

At <=25% HP, the shared final architecture defers lethal resolution without healing Jherome. Burst debug damage cannot skip it. The fixed **202-second (3m22s)** schedule is one uninterrupted attack, with no command phases or automatic mid-final heal:

| Time | Phase |
| --- | --- |
| 0-15 | Hard Surprise Combo racetrack |
| 15-77 | Four personal-box rounds: 15s each plus 0.5s safe reset per round |
| 77-92 | Hard Inkstroke Barrage |
| 92-107 | Hard Unfinished Manuscript |
| 107-122 | Hard Corrupted Paragraph |
| 122-137 | Hard Author's Decree |
| 137-152 | Hard Redacted Reality |
| 152-167 | Hard Echoes of the Written |
| 167-202 | THE FINAL SENTENCE capstone |

The final trial rotation is [1,2,3,4] -> [2,3,4,1] -> [3,4,1,2] -> [4,1,2,3], sliced to the active roster size. Thus every rank in 1/2/3/4-player parties experiences all four boxes. Opening assignments remain their separate count-specific plans.

The capstone opens a large book and uses the line “Every chapter must eventually reach its conclusion.” Giant warned glyphs descend, impact into gapped shockwaves and alternate with warned ink slashes. Geometry progresses through wide/diamond/small forms. At capstone time25 all earlier glyphs/letters are cleared. A golden period descends for four seconds, followed by a brief visual pause with continuous BGM and a large expanding shockwave with an upper arc escape. The existing final countdown remains hidden.

Rapid ink, pages, parry misses and ordinary mode hazards deal 1 HP. Simultaneous Body/Soul hits and heavy glyph/word-break hits deal 2; the golden period wave deals 3. Shared i-frames/defend charges prevent uncontrolled stacking. Final DEFEND uses the authored two charges, with a corrected charge-count hint. No automatic healing is added.

**Balance target: 25 HP / 2 FIGHT damage.** Current user debug edits found during this pass are **2500 HP / 222 damage** and were preserved. Do not evaluate boss difficulty using those values. Static inspection does not establish that the encounter is balanced or survivable on a device.

## Outcome, saves and handoff

Neutral uses the existing lethal outcome contract. Jherome can die after his protected final; EnemyWorldPresence removes his world visual/interaction/collision persistently. His records remain independently accessible, so Nim progression never depends on a living Jherome. Post-battle records confirm his Creator role, deliberate control of history and Nim's separate account. They unlock `nim_route_unlocked` but do not instantiate Nim's encounter or a Vital boss.

The exact split, Nim's complete motivation/relationship with Jherome, full details of Vital's instability and recombination consequences remain reserved for Nim's arc.

Persistent keys cover Chapter 5/title, route started/selected variant, met/Creator truth, opening and ACT-destruction seen, completion/outcome, records seen and Nim unlock. Existing StoryManager default restoration, SaveManager JSON/backups and host snapshots preserve them. ACT disabled state, personal modes, parries, Body Echo, geometry, histories, projectiles and final schedules are never saved. Saving remains blocked throughout active dialogue/battle/checkpoint transitions; the arc releases its reservation for success, defeat and cancellation.

No new audio was generated. Existing AudioManager cues supply battle/phase/damage/parry feedback; geometry and instructions remain readable while muted. The golden-period pause is visual only: Jherome BGM stays audible, including during The Final Sentence. The assigned OGG already loops, and existing AudioManager track identity checks preserve its playback position.

## Validation scope and manual verification

Static-only validation loads/reloads scripts and scene/resource data without instantiating scenes, configuring/evaluating attack timelines or running battles. It checks all boss final schemas, exact Creator phase order/duration, all 12 route bindings, typed story fields, eight Chapter 5 dialogue graphs, inherited room/interaction paths, no-puzzle exits, editable art bindings and authored count-specific assignment/rotation metadata.

Manual verification remains required for route boundary saves (0/1/11/12 kills, incomplete history, stale cached route and joining local history), intro keyboard/touch layering and cancel behavior, every opening party size, parry latency/window, mirrored double-hit caps, lane input edges, gravity jump timing, safe resets/reunification, deaths/disconnects/late join spectators, ACT navigation/restoration, all six patterns, final endurance/gaps/period, persistent death/records/save reload, Android readability and performance. No gameplay session, automated test suite, multiplayer suite, build/export, benchmark or rendered gameplay check was run.

See [MULTI_ARENA_MODES.md](MULTI_ARENA_MODES.md) for the reusable contract and [STEP_25A_FILES.md](STEP_25A_FILES.md) for the exact source inventory.

Final static result: **205 scripts, 253 scene/resource loads, 60 Chapter 4 plus 8 Chapter 5 dialogue graphs, 13 major-boss final schemas, 86 registered rooms; zero parser/schema/reference failures.** The four new approach rooms have 7 exits and 12 interactables with inherited hitboxes/revision paths. Final order/duration and authored assignment tables validated; whitespace checks passed. The Godot process still reports the existing sandbox root-certificate-store warning. The editor import also could not write out-of-workspace editor preferences; project resource loading succeeded. No gameplay scenes or timelines were instantiated/evaluated.


### Jherome pressure pass

Opening and final racetracks retain the original five-lane layout with two open lanes per wave and warned three-shot aimed fans. Opening race authored speed is raised by 15 percent; parry cadence is 0.60 seconds (final 0.44), mirror waves 1.15 seconds (final 0.90), and platform waves 1.05 seconds (final 0.85), attacking both unsafe lanes. Gravity cycles are 2.5 seconds (final 2.1), with wider warned edge bands. Parry timing tolerance and reset grace are unchanged.

Normal attacks use faster authored projectiles, two parallel slashes, five manuscript fragments, multi-column redaction and three-shot aimed fans. Paragraph safe columns now move adjacently through a four-column layout. Echo/rule event cadence is 0.50 seconds for hard attacks. Final slashes/redaction use three-shot volleys and their 16-record schedules cover more of each phase; The Final Sentence ends with three overlapping faster gapped rings. Total final duration remains 202 seconds. Existing author-rule warnings, no contradictory fire during STILL/MOVE, host locks, pool bounds, and debug stats (2500 HP / 222 FIGHT damage) are preserved.

This revision has static parser/resource validation only. Gameplay, multiplayer and mobile difficulty remain untested.


Personal-trial follow-up: gravity snaps instantly to the new edge, with its damage band activating after 0.45 seconds in both opening trials and finals, lasting 0.40 seconds. Parry cadence is now 0.20 seconds in both opening and final trials, with approach speed 145 / 180; the action schedule and visible projectile schedule agree and preserve the existing parry tolerance. Platforms fire two / three shots per unsafe lane, spaced 0.10 seconds apart, at 440 / 540 speed with 0.80 / 0.65-second wave cadence and 0.60 / 0.55-second warnings. Upcoming warning enumeration uses current time rather than a fixed number of future records. Gravity preview timing shares the same period helper as the host. Existing personal hazard pools remain bounded at 48. Static validation only; no gameplay tests.


### Normal-attack escalation

Only normal0-5 and hard0-5 are retuned in this pass. Normal / aggressive projectile speed is 400 / 450 with 28 / 30 scheduled records and 0.48 / 0.44-second wave intervals (paragraphs use 1.15 / 1.10 seconds). Aimed fans recur every 1.0 / 0.85 seconds. Three parallel slashes, 0.45-second manuscript splits into seven fragments, earlier 1.35-second book bursts, five-column adjacent paragraph refuges, and three-column redaction make movement sustained. Warning time stays 0.9 seconds.

Author's Decree cycles every 3.2 seconds with the same 0.9-second prepare window, 0.40-second rule checks, and three reverse shots; STILL/MOVE still have no ambient projectile fire. Echoes use 0.90-second history delay, paired fixed parallel shots at speed 320, 0.65-second volleys, 0.70-second visible warnings and 1.6-second event lifetimes. These remain single bounded event records, with a 32-hazard rule pool and 128-hazard pattern pool. New editable parameters have defaults retaining existing final/opening tuning. Debug health/damage remain untouched. Static validation only; no gameplay difficulty comparison was run.


Gap policy: player-sized clearance is required for a sole escape opening, not every space between projectiles. Normal slash volleys and aimed/echo shots retain their tight spacing because players can dodge around the groups. Paragraph seams stay narrow because the attack provides an entire safe column; they are not intended escape corridors. Original racetrack openings and personal platform safe lanes remain. Blanket clearance widening has been reverted. This is authored pattern geometry, not a runtime global safe-path solver; combined-hazard playability still needs gameplay verification.


## Step 25B: Genocide Jherome

### Route and persistence

The same chamber, enemy definition, SpriteFrames, BGM, opening, Rule Boxes, six attacks and 202-second final are reused. All three entry boundaries (interactable, arc and battle controller) rederive the route through `CampaignRoutes.classify` from the host StoryManager snapshot. Genocide requires twelve valid completed killed outcomes; one survivor selects Neutral (or Pacifist if none were killed). Incomplete records remain pending. Pacifist is still deferred. Joining profiles never select the host encounter. `jherome_route_variant` is persisted by the existing arc, while the model snapshots its authoritative `route_variant` for this encounter. No duplicate story/route/save manager or enemy resource was introduced.

`meeting_genocide.json` replaces the in-battle introduction for this variant: twelve silenced voices, the quiet Hearthbeat and motherless sanctuary, and the Creator's refusal to grant an answer. Short controlled battle lines and "You made your choice long ago" replace Neutral's benefit of the doubt. Intro still occurs inside START, followed by mandatory Surprise Combo before any command, then the same ACT redaction and host-side ACT rejection.

### Control Corruption

`creator_corruption.gd` authors a bounded schedule once on the host into the existing attack packet. Each event contains warning/start/end times, target peer IDs and whether a joystick swap accompanies it. No screen coordinates are networked. The existing SoulSynchronizer frame adds `creator_controls` per peer, including warning text, inversion and swap state; full attack schedules remain in reliable snapshots for late joins. Echo history continues recording actual authoritative Soul positions.

All devices supply raw movement through the existing `_local_movement` / dodge-intent channel. At simulation time the host transforms it once before standard movement or personal-mode interpretation. Bundled Action aim and racetrack predictive target locks use the same transformation. No global InputMap actions are rewritten, and neither screen nor camera rotates. Clients do not send a second or differently encoded input vector. Desktop receives text cues and inversion without a forced virtual joystick.

Each event has a 0.8-second INVERT warning, an explicit CONTROL: INVERTED indicator with direction names, and a 0.9-second NORMAL cue on restoration. Gravity inversion instead displays INVERTED JUMP: PRESS WITH GRAVITY alongside the existing current/next gravity arrow. This gives one correct raw jump direction. The underlying Body remains `SIZE - resulting Soul position`; platform input edges are interpreted after inversion.

### Exact schedules

Times below are local to each section; section offsets are added by the host. Event duration never includes its preceding 0.8-second warning.

| Section | Inverted time | Mobile side swap |
| --- | --- | --- |
| Opening racetrack (10s) | 3.0-5.5 | Yes |
| Final racetrack (15s) | 3.0-5.5 and 10.0-12.5 | Yes |
| Opening personal round, modes 2/3/4 | 2.0 to min(5.0, round length minus 0.3) after the round's 0.5s reset | Modes 2/3 only |
| Final personal round, modes 2/3/4 | 4.2-7.2 after the 0.5s reset | Modes 2/3 only |
| Parry, opening/final | No inversion | No |
| Normal Inkstroke / Redaction / Echoes | 2.35-5.35, on even-numbered command turns | Yes |
| Normal Manuscript | 2.6-5.6, on even-numbered command turns | Yes |
| Normal Paragraph | 1.8-4.8, on even-numbered command turns | Yes |
| Decree, normal (12s) | 7.5-12.0 | Yes |
| Final six-attack gauntlet | Same windows in every 15s section, with Decree instead 10.5-15.0 | Yes |
| Final Sentence | 4.0-7.0 and 16.0-19.0 | Yes |
| Final Sentence golden period, local time 25 onward | Always NORMAL | Preferred side restored |

Opening player-count assignments and final four rotations are unchanged. Box 1 opening retains 0.20s parry cadence; Genocide final uses 0.18s and no inversion. Box 2 final uses 0.85s mirror waves at speed 320; Box 3 final uses 0.60s three-shot waves at speed 560. Box 4 final gravity period is 1.9s; opening remains 2.5s. Instant fall and 0.45s edge-zone activation remain intact. Inversion windows are per assigned peer, never reassigned to survivors when someone disconnects.

Normal corruption occurs on alternating command turns, with Decree's dedicated INVERT rule exempt from that cadence. No corruption is added to first-command opportunity, ACT redaction or a mode-reset grace window. Manuscript uses page-wave inversion; Paragraph warns before its safe-column change; Redaction avoids the exact floor-change time; Echoes records resulting movement. This is authored timing, not a runtime proof of every hazard combination.

Author's Decree has one rule at a time: STILL, MOVE, REVERSE, INVERT. Normal first three rules last approximately 2.233 seconds each, then INVERT warns 6.7-7.5 and activates 7.5-12. Final first three rules last approximately 3.233 seconds each, with INVERT warning 9.7-10.5 then active 10.5-15. `BattleJherome.decree` is shared by HUD, host checks and projectile behavior. REVERSE still reverses projectiles; INVERT changes controls. STILL/MOVE retain no contradictory ambient shots.

### Touch layout and restoration

Added the missing `mobile_control_side` preference (left by default, right supported) to the existing settings panel/profile validation, world controls and battle layout. Boss events never call `set_setting`, modify ConfigFile or persist layout. On selected inversion windows the local joystick slides/fades to the opposite side in 0.25s; ending restores the preference. Held touch capture is released on moving the control so the old thumb location cannot create phantom movement. The player must touch the moved joystick again. The combat drawing reserves both side strips for the whole Genocide attack, so a side swap does not move the displayed arena/Souls. Settings remain available during battle and restoration respects the current preferred side. Desktop keeps its normal keyboard/gamepad behavior and only shows the joystick if the existing touch/debug visibility rules allow it.

### Final HP rewrite and survival

Before the final gauntlet, the existing 1.8s enemy-attack presentation holds the arena and displays Jherome writing 8. The host applies `current_hp = min(current_hp, 8)` to living players; 8/6/2 stay 8/6/2, zero stays zero. It calls no damage function, adds no i-frames, and the view suppresses damage/haptic/shake feedback for that rewrite snapshot. The roster displays FINAL CAP: 8. Max HP is not changed. The intended normal design maximum is 25, but the user's existing debug `MAX_HEALTH=2500` and FIGHT damage 222 are deliberately preserved.

`BattleModel.heal` centralizes current bandage healing and clamps it against the temporary cap. The final has no item-command windows; future callers must use this same helper. The cap clears after the final or any battle exit and never heals back removed HP. It is not stored in StoryManager, profile or save JSON.

Common final hazards, including rapid glyphs, deal 1 HP; simultaneous Soul/Body hits or marked word breaks deal 2; the strongly announced golden-period shockwave deals 3. Shared 0.65s hit grace and existing DEFEND charges prevent stacked collision-tick deaths. The full 15s race + four 15s boxes and 0.5s resets + six 15s normal attacks + 35s Final Sentence remains 202s. Genocide Final Sentence schedules 32 letters at 0.75s intervals, adds more warned word-break strokes and two small corner redactions; it does not just multiply speed. Earlier letters clear at 25s; corruption has already ended by 19s and the golden period remains clean with continuous BGM.

### Cleanup and progression

Non-dodge phases, local death, battle END/IDLE, disconnect and view teardown clear inversion labels/swap presentation. Session end clears the model HP cap, personal arenas, echo rules, attack schedule and input intents. Existing scene-exit cleanup removes resonance, Body/lanes/gravity/parry state. New initialize resets cap to zero and replaces the enemy state. SaveManager's existing battle-save restriction remains unchanged, so temporary mechanics do not enter campaign saves. No player profile health or InputMap is modified.

The existing protected final prevents lethal resolution before The Final Sentence completes. Existing persistent killed outcome and EnemyWorldPresence hide the living boss after reload/late join. The chamber's independent records still set `jherome_records_seen` and `nim_route_unlocked` after completion even when Jherome is dead. No Nim encounter, Vital encounter or Pacifist Jherome was implemented.

### Validation and manual follow-up

Static only: script parsing/reload, resource/scene loading without instantiation, dialogue graph/schema validation, twelve boss outcome bindings, route-gate references, network raw-vector/host-transform references, shared decree interpreter, personal Soul/Body relationship, gravity cadence/preview state, healing cap and cleanup references. No gameplay tests, timeline simulation, multiplayer suite, APK/export or performance benchmark. Manual verification is still needed for 1-4 players, every input device and touch handedness, swap thumb reacquisition, inversion boundaries under latency, all box assignments/disconnects, final 8-HP survival and i-frames, death/abort/reconnect cleanup, persistent killed outcome/Nim records, and Android fit/performance.


## Chapter 5 environment visual pass

All four existing rooms share an enhanced static `creator_environment.gd`, with distinct variants: Ancient Approach has a distant city/causeway vista and balustrade, Creator's Passage has archive shelves and abandoned writing desks, Origin Hall has an original four-fragment relief, and Jherome Chamber has a writing dais, manuscript floor seal and an archive pedestal at the existing record interaction. Tall stepped arches, native 40x88 ruined columns, 64x64 repeated slate, warm brass trim, book-spine details, tiny static lamp halos and a worn inset runner give the chapter a cohesive identity. Props retain native pixel dimensions and nearest filtering; boss/player art remains untouched.

The y245 exit/party route stays clear. These are scenery commands only: no collision, navigation, encounter/dialogue/room-exit markers, multiplayer revision paths, music or story flags changed. Editor `kind` changes redraw immediately. There is no `_process`, particle system, dynamic light, shader or background polling. Native slate repeats in one floor draw instead of hundreds of individual tile commands. This is a structural optimization, not a measured frame-time claim.

Four isolated 640x360 Compatibility-renderer art previews were visually inspected; no world scene, gameplay actors or battle was started. Final PNG previews are under `docs/previews/chapter5/`. Static project script/resource validation was also performed. Full-room actor/HUD composition, phone readability and device performance still need manual verification. No gameplay tests, multiplayer suites, export or benchmark ran.


## Step 25C: Pacifist Jherome

### Selection and first turn

The existing classifier must find all twelve prior major encounters complete with supported surviving outcomes and zero killed records. Pending/missing encounters do not count as Pacifist, and even one killed boss excludes this variant. The interactable, arc and controller rederive this from the host snapshot. The controller additionally enforces that only Pacifist campaigns use `data/enemies/jherome_pacifist.tres`; Neutral/Genocide retain the original definition. The variant shares the same enemy ID, world scene, custom SpriteFrames, battle/friendly art, music and pattern implementations. It is data/configuration, not another combat engine.

The route-specific introduction acknowledges twelve surviving voices without a checklist, the living Hearthbeat guardian and sanctuary mother, and four distinct people (without revealing an exact split). After dialogue, COMMAND SELECTION opens first. `opening_done` starts true, so there is no opening cheap shot or ACT redaction. ACT and ITEM remain normal; the fourth command is MERCY for this variant and is disabled until earned. The controller routes it through the existing validated Spare ACT. No inversion, joystick swapping or 8-HP cap applies. Ordinary healing still uses the normal max; the deliberately edited debug MAX_HEALTH=2500 and FIGHT damage=222 remain untouched instead of resetting them to the intended 25/2 balance target.

The shared battle-intro API's stale Neutral-only check was corrected to accept all three host-validated Jherome routes, including the previously added Genocide introduction. It still requires an active Jherome battle in START and host authority; it does not open unrelated dialogue during combat.

### Data-driven party ACT progression

Eight editable BattleActDefinition resources live in `data/battle/acts/jherome_pacifist/`. Availability and state effects use the existing required/set-state API. Only the current story ACT and Mercy are shown, avoiding tiny crowded controls. The meaningful response is prioritized in the battle log, with 4.5 seconds for resolution and at least 30 seconds for command selection. No duplicate ACT/choice/dialogue manager was added.

| Step | ACT | New state / meaning |
| --- | --- | --- |
| 0 -> 1 | LISTEN | QUESTIONING; he expected efficiency to replace compassion; next attack speed x0.85 and interval x1.15. |
| 1 -> 2 | ASK ABOUT VITAL | REMEMBERING; he hesitates and confirms Vital was real and that he created him; persists Creator truth. |
| 2 -> 3 | ASK WHY | DOUBTING; fear of losing control, without excusing his decisions. |
| 3 -> 4 | REMIND HIM | LISTENING; living sanctuary mother and self-moving puppet; an understated acknowledgment. |
| 4 -> 5 | WE CHOSE THEM | CONVINCED; people were chosen intentionally, not from weakness; gentler next attack. |
| 5 -> 6 | REACH OUT | FINAL_TEST; willingness to listen is not forgiveness; triggers the sole Final Test through ACT. |
| 7 -> 8 | WE'RE STILL HERE | SPAREABLE; available only after surviving that test; acknowledges their choices. |
| 8 | MERCY | SPARED; explicit peaceful resolution, never automatic. |

The pure `creator_mercy.gd` helper arbitrates at most one progression ACT per party turn using the existing model turn. Duplicate simultaneous selections cannot skip steps or duplicate story responses. Revalidation occurs at resolution, not only command submission. A mixed FIGHT/ACT turn does not advance the conversation. FIGHT is absorbed without reducing HP or changing the pre-Jherome route. It never triggers an HP-threshold final, kills Jherome, destroys ACT or removes the peaceful path. Three aggressive turns make subsequent normal test patterns 25% faster with 15% tighter cadence, while retaining Pacifist rules and telegraphs. This is a deliberate soft escalation, not a hidden route conversion.

After Final Test survival, step 7 unlocks WE'RE STILL HERE. There are no more enemy attacks, even if players use items or FIGHT while deciding. Only the final ACT makes him spareable, and only a subsequent Mercy choice makes him friendly/ends the battle. Final survival alone and low boss HP never unlock Mercy.

### Six restrained attacks

Normal attacks remain seeded, avoid immediate repeats and last 10 seconds. Authored Pacifist resources specify five records, speed 150, approximately 1.9-second intervals and 1.4-second warnings, with one slash/redaction column and single aimed shots every 3.8 seconds. There is no turn-speed escalation or geometry enlargement for this definition; Chapter 5 defaults continue yielding to explicit Parameters.

- Inkstroke: one horizontal/vertical/diagonal line at a time. Every third stroke visibly loses its center 0.35 seconds before firing, leaving a gold-marked 56-pixel opening. The harmless gold mark and two live segments share host/client geometry.
- Manuscript: three widely separated fragments, two-piece terminal bursts, and every third book preparing normally before closing without firing. It remains harmless; its visible page changes to a closed golden book.
- Paragraph: three broad columns, 2.5-second transitions and an authored extra 0.6-second eruption delay on every third designated wave. This is deterministic, not position-based pity AI.
- Decree: STILL/MOVE/REVERSE only. Normal rule period 3.3 seconds, preparation 1.4 seconds, STILL deadzone 12 pixels, MOVE threshold 1 pixel per observation, slow warned rule penalties, and a longer 0.85-second projectile freeze before reversal. Final showcase uses 1.6-second rules and a 1-second prepare cue to show all three. No INVERT or contradictory ambient fire.
- Redaction: one 12%-width side margin instead of 22%, broad WIDE/STANDARD arenas, and an authored restoration 1.1 seconds after each redaction. No late morph extends beyond its section; only displaced Souls get existing morph grace.
- Echoes: truthful actual-movement history delayed two seconds, one speed-140 shot per event every 1.6 seconds, one-second warnings and 1.4-second lifetimes. Historical silhouettes remain visible but are harmless; short-lived aimed echoes carry the danger.

Compact text cues accompany visible stroke/book/paragraph/terrain revisions. No random cancellation, live homing, hidden control transformation or universal invulnerability was added. Existing hazard pools and synchronization are reused.

### Short Final Test

There is no extra Surprise Combo before the first command. The optional gentler demonstration is incorporated into the ACT-triggered Final Test: an eight-second racetrack, short personal tests, all six attack identities at five seconds each, then a sixteen-second merciful Final Sentence. The original Neutral/Genocide 202-second resource is not edited. A host-local duplicate of the Pacifist final resource adjusts only its trial duration for the current connected battle roster; the complete chosen schedule is then synchronized normally.

| Party size | Personal test assignments and length | Final duration |
| --- | --- | --- |
| 1 | All four boxes, 4.5s each + four 0.5s resets = 20s | 74s |
| 2 | Boxes 1/2 then 3/4, 6s each + two resets = 13s | 67s |
| 3 | Boxes 1/2/3 then shared-seed Box 4, 6s each + two resets = 13s | 67s |
| 4 | One box each, 6s + one reset = 6.5s | 60.5s |

Racetrack leaves three of five lanes open, speed 170, five waves and sparse fixed aimed shots. No control corruption. Personal modes use a 0.95-second Parry cadence with 0.40-second tolerance and 0.9-second preview; symmetric sparse mirror rows at speed 120 every two seconds; single Platform projectiles with one-second warnings at speed 220 every 1.8 seconds, adjacent safe-lane progression; and 3.5-second Gravity changes, ordinary falling rather than hostile instant snaps, 1.35-second damage-zone preparation and larger arrows. Body remains opposite the resulting Soul position. No heavy fifteen-second box rotations.

The showcase reuses all six editable attacks and includes the same visibly erased slash/closed book/early terrain restoration. Final Sentence has six slow glyph records, 36-pixel landing markers, larger 2-radian impact gaps and fewer word-break slashes. At local time 8 all prior letters/slashes clear; a larger golden period descends over 2.5 seconds. Its single final ring starts 2.9 seconds after that phase begins, initially speed 65, then slows to 40 after 0.45 seconds and visibly widens its upper escape gap from 1.8 to 2.2 radians. BGM stays continuous. No three-minute endurance gauntlet, HP rewrite, secret inversion or tiny redacted final arena.

Damage remains 1 for common hazards, 2 for a simultaneous Soul/Body mistake or final golden wave, with shared 0.8-second hit protection. The encounter is easier, not death-proof. Scripted restraint is geometry/pacing as well as damage reduction.

### Persistent outcome and Nim handoff

Existing outcome commits set `jherome_boss_complete` and `jherome_boss_outcome = peaceful`. EnemyWorldPresence does not hide a living peaceful boss. `peaceful_records.json` lets Jherome speak directly after battle: he created Vital, Vital became a person, he feared losing control, and Nim must tell the next part. Existing `jherome_records_seen` / `nim_route_unlocked` flags and autosave are reused. Later interaction selects `followup_pacifist.json`. The dead-boss archival fallback remains intact for other routes.

`jherome_route_variant`, met/completion/outcome, Creator truth and Nim unlock use existing typed StoryManager fields, host snapshots and JSON persistence. Active-battle saves are still unsupported/blocked by SaveManager, so ACT progress and temporary test timelines are not newly saved. Retries restart the encounter's ACT state; persistent campaign route history remains authoritative. Exact split, Nim's role/reasons, instability details, recombination consequences and full four-Soul confirmation remain deferred. No Nim or Vital encounter was implemented.

### Static validation and manual verification

Script/resource parsing and dialogue schemas are checked without scene instantiation or timeline simulation. Source audits cover three route entry boundaries, twelve prior boss outcome bindings, variant resource isolation, ACT state requirements, once-per-turn arbitration, first-command flow, no Pacifist redaction/corruption/cap, explicit final-ACT then Mercy, healing, peaceful persistence, Creator flags and living/dead Nim handoff. No gameplay tests, multiplayer suite, build/export or benchmark ran. Manual checks remain necessary for 1-4 players, simultaneous ACT and mixed FIGHT/ACT selections, mobile buttons/log readability, all softened patterns and actual restraint cues, all party-sized final schedules, death/retry/disconnect behavior, peaceful save/load/late join, and unchanged Neutral/Genocide play.

Latest Step 25C static result: **207 scripts, 263 scene/resource loads, 12 Chapter 5 dialogue graphs, 60 Chapter 4 dialogue graphs, 14 major-boss resource variants, zero parser/schema/reference failures**. The original Jherome final resource remains 202 seconds; the Pacifist authored solo resource is 74 seconds. Existing imported-art/audio UID path-fallback warnings and the sandbox certificate-store warning are not parser failures; supplied artwork/resources were not rewritten. See `docs/STEP_25C_FILES.md` for the exact 15 created / 13 modified files.

Shifting Gravity impact presentation: each local player receives one strong 12-internal-pixel, 0.24-second screen shake when their gravity damage zone activates (0.45s into hostile cycles, 1.35s into Pacifist cycles). Battle/turn/round/cycle IDs deduplicate replicated frames. Existing hit/Emman shake caps remain unchanged; only the gravity cue uses the larger envelope. The arena/enemy presentation moves, while joystick, command UI and host collision stay fixed. Strength/duration are editable on BattleScreenShake. Static validation only; device comfort remains untested.

Chapter 5 window collision correction: all four rooms now add a static WindowWall shape to the inherited Walls body (existing world collision layer). Its rectangle spans x20-620 and y48-178, blocking the entire architectural/window backdrop without a path around its sides. The walking floor, y215 inspectables, y245 exits/party markers and Jherome encounter remain below this boundary. Graphics remain separate from physics. Static resource validation only; no gameplay test ran.

Origin relief detail pass: replaced the four flat blocks with four beveled octagonal medallions, distinct abstract crests, inset connecting channels, a hollow central diamond, layered brass/stone framing, rivets, carved border marks and small worn chips. It remains an original static inscription without new lore, animation, collision or interactions. Inspected an isolated 640x360 Compatibility-renderer preview; no gameplay session or tests ran. Updated `docs/previews/chapter5/origin_hall.png`.

Gravity jump correction: all Jherome variants now require a fresh directional press while grounded on the current gravity-facing floor. Airborne presses cannot refresh jump velocity and are not buffered into landing jumps. Hitting the opposite ceiling does not count as landing. Gravity changes retain their existing release gate, and Genocide inversion still transforms input before interpreting the jump. Host-authoritative; static validation only.

Echoes ghost-count update: Echoes of the Written now replays four actual historical positions per living player, separated by 0.35 seconds of history. Copies appear in sequence as history becomes available; stationary players can have overlapping copies. Host-synchronized per-peer arrays drive both silhouettes and ghost hit geometry; each hostile copy retains its own 0.8-second activation grace. Existing shot events rotate between available copies without increasing firing rate. Pacifist ghosts remain harmless. Rule hazard pool is bounded at 64 (24 two-shot events plus 16 ghosts for four players), while history stays at 36 samples. Optional Parameters `echo_copies` (1-4) and `echo_spacing` (0.15-0.45) tune the effect. Static validation only.

Four-ghost firing follow-up: every available ghost now launches its configured projectile volley each firing interval, instead of rotating one firing ghost. Each origin and target is locked by the host, with existing warning, speed, fan count and interval preserved. Expired events are removed before recording new volleys. Echo events are bounded at 128 and the shared rule hazard pool at 272 (128 two-shot events plus 16 ghosts); Decree retains its 24-event budget. This supports overlapping volleys from four ghosts for each of four players without silently truncating them under current authored lifetimes/cadences. Pacifist ghosts remain harmless silhouettes, but each fires its normal warned projectile. Static validation only.

Author's Decree reverse-speed adjustment: REVERSE projectiles now travel at 85% of their authored speed on both outbound and return legs. Rule periods, warnings, freeze duration, volley counts and other attack speeds are unchanged. This applies to all Jherome routes and final showcases; optional `reverse_speed_scale` overrides the 0.85 multiplier. Static validation only.


## Step 25D - Nim route foundation

The existing `CampaignRoutes.classify`/StoryManager campaign route remains the sole classifier: the twelve pre-Jherome outcomes determine Pacifist (0 killed), Neutral (1-11) or Genocide (12). Nim and Jherome never alter this classification. `NimArc` is a host-only coordinator beside the existing JheromeArc, not another story manager.

### Rooms and pacing

Jherome's records still unlock `nim_route_unlocked`. His chamber now has an east exit to **NimObservation - NimChamber - VitalThreshold**. Observation is a short quiet room with optional notes, not a puzzle chain. The existing room catalog, party transitions, fade barriers, entries, music, collision and CinematicMarkers are reused. The threshold is a quiet endpoint only: no Vital character, battle, ending or mechanics are implemented.

### Route branching

| Campaign route | Nim scene | Outcome / progression |
| --- | --- | --- |
| Pacifist | Shared introduction, full truth, party reaction, trust | No fight or survival test. Nim lives, outcome `peaceful`, encounter/boss completion true, Vital route unlocked. |
| Neutral | Shared introduction, complete truth and reactions, then barrier motivation | Only actual Nim combat route. Persist `nim_neutral_battle_unlocked` and stop battle-ready until her designed combat exists. Do not complete Nim or unlock the Vital threshold early. |
| Genocide | One interrupted line, brief black cut, permanent death, reveal empty space | No boss UI, HP, attacks, ACTs or battle transition. Outcome `killed`, encounter/boss completion true, Vital route unlocked. No truth flags are awarded. |

`NimArc` validates the freshly derived campaign route, completed Jherome encounter, unlocked path, saved Nim route variant, and current room. A saved Nim variant that conflicts with the campaign cannot enter another branch. Pacifist additionally requires Jherome's peaceful resolution. Neutral dialogue acknowledges either his death or survival. Genocide has distinct brief arrival lines depending on his fate; survival never softlocks that route. No branch writes `campaign_route`.

### Complete truth before Neutral combat (also told on Pacifist)

The shared, data-driven `nim/truth.json` states explicitly:

1. Jherome created Vital believing he could define, guide and control him.
2. Vital developed his own thoughts, feelings, desires and identity: he became a person.
3. Nim was present, knew both men, and was Jherome's partner/lover; this is lived testimony.
4. Vital became unstable and deeply linked to the Great Pulse. His loss and effects on the Pulse were real dangers.
5. Jherome feared the danger and losing control, rather than simply hating Vital.
6. Nim refused to let Vital disappear and helped split him. She made decisions Jherome did not fully control and accepts her own responsibility.
7. Will, Heart, Mind and Spark were the four separated aspects of Vital: **they were Vital**.
8. They have since become **four genuine individuals**, not disposable copies or leftovers. All four have space to respond.
9. Their distinct resonance components combine into Vital's signature; this explains old archives, relays and mechanisms recognizing them.
10. Older Great Pulse recovery systems were built around that signature and wait for his unified return: REQUIRED SIGNATURE VITAL / PULSE STATE WAITING.
11. The known restoration method, recombination, severely risks erasing the four identities. It is not claimed to be inevitable; uncertainty remains.
12. Nim's preservation saved Vital from complete loss but began four lives now facing sacrifice. She carries guilt and recognizes those lives as real.

Neutral gets a separate conversation after the revelation: Nim distrusts the next decision after a journey mixing mercy and killing. She stands as a barrier and a test of holding onto individual identities under pressure, not because she wants them dead. Pacifist instead earns her trust: they stayed connected without erasing one another, so she steps aside with absolutely no combat. Nim tells what happened; **Vital's own emotional perspective remains for the future final encounter**.

### Deferred Neutral battle entry, art and HP

The host-only entry is `NimArc.request_neutral_battle()` and signal `neutral_battle_requested(definition: Resource)`. It requires Neutral route, matching saved variant, completed full reveal, battle-unlocked state, correct room, and idle existing cutscene/dialogue/battle systems. A future designed combat adapter connects the signal and reserves its existing battle/cinematic guard synchronously. Without a listener, no battle is instantiated; Nim remains waiting and may be spoken to without replaying the truth. This is the intentional foundation checkpoint.

The common BattleController also rejects any future Nim enemy on Pacifist/Genocide, before the full truth, after completion, or with no authored attack pool (preventing its generic fallback). A guarded `battle_finished` listener is ready to commit only a genuine successful Neutral Nim battle result and unlock the Vital path. Death/cancel/retry do not count as completion.

`data/enemies/nim.tres` is deliberately an encounter/presentation Resource, **not BattleEnemyDefinition**: inheriting that class now would silently assign its default HP and generic battle fallback. Nim HP remains **TBD**. No Nim attacks, final attacks, meter, arena gimmicks, ACTs or battle variants are invented. A later combat definition must reuse its battle/friendly SpriteFrames slots and explicit `idle` animation.

User art is preserved: the supplied 350x70 sheet has five 70x70 cells, now wired into editable `art/characters/monsters/nim/nim_sprite_frames.tres`, looping idle at 5 FPS. `nim.tscn` uses the same frames, has a fallback visual if frames are removed, and retains the existing ground-shadow implementation. The art-folder README explains replacement and editing.

### Permanent death, saves and multiplayer

All state uses existing typed `StoryManager.GLOBAL_DEFAULTS`: `nim_met`, `nim_route_variant`, `nim_truth_revealed`, `vital_origin_revealed`, `protagonists_are_vital_revealed`, `vital_split_truth_revealed`, `vital_recombination_risk_revealed`, `nim_neutral_battle_unlocked`, `nim_encounter_complete`, `nim_boss_complete`, `nim_boss_outcome`, `vital_route_unlocked`.

SaveManager already serializes the full StoryManager snapshot, merges current defaults for old saves, saves registered room IDs and room state, and restores the host campaign. No second save file, version format, or local-profile route value was added. The new rooms are registered in ArrivalWorld so existing save destination restoration recognizes them. Automatic pre-scene checkpoint and post-success autosave use the current system. Saving mid-cutscene remains blocked by CutsceneDirector. Completed Pacifist dialogue and successful Neutral truth do not replay on room re-entry/load; Neutral does not pretend its unfinished combat is complete.

Genocide commits Nim death and path unlock atomically under black. Existing `enemy_world_presence.gd` derives visibility, interaction availability and collision removal from the host-owned `nim_boss_outcome`. It keeps stable node paths for late-join/cutscene replication while removing every living presentation and collider. Reload/late join receives the killed outcome and cannot restore her. No ghost exists. The archive gives only **VITAL PROJECT / STATUS DIVIDED / COMPONENT SIGNATURES 4**, not her personal account. Her death opens the path without requiring her dialogue or battle completion callbacks.

Shared dialogue and synchronized cutscene presentation, party input locks, fades, late-join snapshots, disconnect handling and StoryManager replication are reused. Clients cannot submit a Nim route or outcome. Simultaneous interactions pass through the existing host transaction validation and NimArc reservation guard. No new gameplay RPC protocol is introduced.

### Validation and remaining manual checks

Static-only checks load/reload GDScript, load scenes/resources without instantiation, parse Chapter 5 dialogue graphs and their story references, inspect catalog/entry/replication paths, and inspect all route guards and save APIs. No gameplay, multiplayer suite, build/export or benchmark is run. Manual verification remains required for all three campaign routes, both Neutral Jherome outcomes, interrupted dialogue/re-entry, saves before/after the scene, late join/disconnect during shared dialogue, 1-4-player party placement, mobile controls and visible animation/transition presentation. Neutral remains at battle-ready until its dedicated design is implemented.

Step 25D static result: 213 scripts, 267 scene/resource loads, 25 Chapter 5 dialogue graphs, zero validation failures. New room exit/entry pairs, revision replication target paths and Nim story-field references checked statically. No scene instantiation or gameplay was performed.


## Step 25E - Neutral Nim: The Moonveil Empress

**THE ONE WHO COULD NOT LET GO** now consumes the existing Neutral-only Nim battle hook after the completed full truth. Pacifist still has a peaceful no-battle scene; Genocide still kills Nim immediately without battle. The twelve-boss campaign route classifier is unchanged.

Six named recurring attacks emphasize separation and threatened recombination: SOULBOUND THREADS (opening), MOONVEIL WALTZ, FOUR SEPARATE LIVES, ECHOES OF VITAL, THE CONVERGENCE, SHATTERED REFLECTION. HP-based pools, seeded non-repeating selection, capped Soul Attraction and one shared Convergence meter run on the host. Missing identities are harmless, deterministic Resonance Echoes; active players keep canonical chambers and independent controls.

The one-time mandatory **PLEASE, DON'T BECOME ONE** lasts **69 seconds**: white opening 3, Separation 12, Attraction 12, Resistance 15, Almost One 15, Nim's Intervention 12. Both burst damage at <=25% HP and peaceful ACT progress invoke it before any completion; Nim never heals to enforce it. She breaks the convergence herself, then releases a warned final shockwave. The abstract Vital silhouette does not invent or reveal final character artwork.

EXPLAIN -> REASSURE -> REMEMBER -> survive THE CONVERGENCE -> RESIST queues the same final without needing to damage Nim. After the ultimate, shared dialogue leads to individual ChoiceManager answers for every active Soul; absent identities use authored responses. These answers record understanding/uncertainty, not the final ending. PROMISE unlocks spareable state; explicit MERCY is still required. Peaceful Nim willingly steps aside; combat-defeated Nim remains alive and reluctantly yields. Outcomes are `peaceful` or `defeated`; only the unchanged Genocide scene uses `killed`.

Nim's provisional HP is now 120 +15 per extra active player, isolated in her resource. Her existing five-frame custom idle and battle/friendly SpriteFrames are preserved. New typed story/individual-choice fields use existing saves/snapshots; temporary battle state is not saved. Both Neutral completions unlock the existing Vital threshold. **Vital remains unimplemented.**

Complete 53-point implementation report, exact gain/loss and damage values, phase/ACT rules, reusable attraction/personal-arena details, synchronization, mobile and manual verification notes: `docs/NIM_BATTLE_SYSTEMS.md`. Exact changed files: `docs/STEP_25E_FILES.md`. No gameplay sessions, multiplayer suites, exports or benchmarks were run.

Step 25E final static result: 218 scripts, 275 scene/resource loads, 33 Chapter 5 dialogue graphs; zero validation failures. Resource paths, typed story fields, existing save snapshot/restore APIs and file inventory references were also checked statically. Manual gameplay/mobile/multiplayer validation remains outstanding by instruction.


## Step 25F - Vital / The First Pulseborn

Implemented three separately authored, host-owned route finales after Nim. This supersedes earlier foundation notes deferring Vital. The existing authoritative 12-boss campaign_route is consumed unchanged; Vital cannot convert the campaign route.

Vital was Jherome's first Pulseborn, created from a human Soul/body blueprint and originally ordinary-human in appearance. The manifested figure is reconstructed Great Pulse consciousness: still human first, with the user's silver-haired art and a segmented four-color Pulse ring. His original memories remain his; he senses the children's later experiences without owning them. When Nim split him, the Pulse stabilized incomplete identities with independent younger human bodies. Will, Heart, Mind and Spark are real people, not disposable fragments.

VitalThreshold now leads through an enemy-free/puzzle-free architectural approach to PulseHeart. Four signatures trigger a fifth manifestation without an immediate merge. Route-specific shared introductions follow the quiet realization.

| Route | Mechanic and victory | Mandatory ultimate | Resolution |
| --- | --- | --- | --- |
| Pacifist | Vital helps fight forced recovery; six ACT steps, Coexistence 100, individual assertions | FIVE HEARTBEATS, 76s | VITAL SOUL: five distinct connected identities; distributed Pulse signature |
| Neutral | Identity Overlap, four Aspect Claims, defeat or understanding/resistance | THE LIFE I LOST, 92s | Four individually owned decisions: ONE SOUL only with every identity consenting; otherwise FOUR SOULS |
| Genocide | Repulsion, channel loss, Severance; combat only | I WILL NOT BECOME YOU, 98s | Persistent Vital death and DEAD PULSE |

Neutral/Genocide solo HP is centralized at 100 in their definitions, with the established flat +15 per extra player. Chapter 5 player stats, deliberate debug values and existing artwork were preserved. Dedicated editable frames: `art/characters/monsters/vital/vital_sprite_frames.tres` (five 70x70 idle frames from the supplied 350x70 PNG).

Normal attacks and final clip Parameters retain authored precedence over chapter defaults. Vital finals allow 32 scheduled waves per component within a 256-record reusable hazard pool; only currently relevant warned hazards are emitted. No per-hazard nodes/RPCs. Arena morphs use shared sampling, aligned loss-stream seeds and displaced-only grace. Prediction locks are sparse host-owned events. Existing ChoiceManager, StoryManager, SaveManager, personal arenas, collision, navigation and audio systems are reused.

Missing identity decisions are authored story responses, not fabricated peers. Neutral absent companions may agree only after ACKNOWLEDGE HIM and all actual humans explicitly agree; each response is spoken and recorded. Otherwise they refuse. Any previously connected owner who disconnects vetoes merge, including during another participant's answer. With four humans only their own explicit votes count. Pacifist names/final assertions are individually confirmed; Genocide has no ending vote or Mercy conversion.

Completion persists `campaign_ending`, `great_pulse_final_state`, `chapter_5_complete`, `game_complete`, `vital_battle_complete`, `vital_boss_outcome`, the route variant, consent/source fields and `true_ending_complete`. Meters, attack clocks and projectiles remain transient. Shared ending scenes/credits precede a saved endcard; completed saves resume an interrupted ending presentation. Explicit Return to Menu uses existing clean multiplayer shutdown.

Full 58-point implementation and manual-verification report: `docs/VITAL_FINAL_BOSS_SYSTEMS.md`. Exact source inventory: `docs/STEP_25F_FILES.md`. Static validation: 227 scripts / 300 scenes-resources / 54 Chapter 5 graphs, zero content errors. No gameplay, multiplayer suites, export/build or benchmarks were run; desktop/mobile fairness, performance and end-to-end network/save timing require manual verification.
