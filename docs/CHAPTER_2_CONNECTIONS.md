# CHAPTER 2 - CONNECTIONS / STEPS 22A-22C

## Scope and continuity

Emman is a male **octopus monster DJ prince**, not a humanoid DJ. His preserved royal harmonic equipment links the damaged VITAL record to a new investigation. Chapter 1 death outcomes remain authoritative; the opening uses a Relay record, and no prior boss is revived to provide exposition. Step 22A ended at the Janella index. Step 22B, documented below, continues through Janella; Step 22C continues through Jhanell and closes Chapter 2; Chapter 3 remains a future arc.

The Legacy Soul Relay departure notice now leads to Resonance Avenue only after chapter_1_complete and the recovered harmonic lead. EmmanArc presents the lead after the existing Chapter 1 aftermath, then shows CHAPTER 2 / CONNECTIONS once per campaign using the existing title scene. chapter becomes 2; title/start/lead flags are saved through the current schema.

## Areas and puzzles

| Room | Purpose and forward gate |
| --- | --- |
| Resonance Avenue | Visible four-block timing strips and Beat Alignment; emman_beat_aligned |
| Harmony Plaza | Public rehearsal setting and Layer Mix; emman_layers_stable |
| Royal Soundworks | Preserved royal equipment and Royal Mixer; emman_mixer_stable |
| Beat Hall | Performance entrance, staff audience, independent-channel experiment; emman_met |
| Pulse Stage | Escalation, boss, persistent recorder and Janella index |

Five small 640x360 rooms inherit the current Room, walls, camera, spawn markers, interaction registry and synchronization. Back exits remain usable, and west_entry/east_entry markers preserve party transitions. Warm stone blocks, timber platforms, brass acoustic horns and sparse royal crests distinguish the district without neon/cyberpunk imagery. These are code-native placeholders, not generated final environment art.

Puzzles reuse PulsePuzzleController and its validated Interactable operations. Two kinds are appended to the existing enum (old values remain 0-2), with optional control/value labels and completion text that leave existing puzzles unchanged.

1. **Beat Alignment** cycles three offsets 0-3. All target 2. Visible four-block strips pulse at a shared cosmetic reference clock, offset by the saved values; matching offsets visibly align. No timed tapping or musical ability is required.
2. **Layer Mix** cycles OFF/SOFT/FULL. The posted stable recipe is RHYTHM FULL, HARMONY SOFT, RESONANCE FULL (2/1/2). A wrong mix reports DISTORTION, without damage; correction remains possible.
3. **Royal Mixer** reuses the coupled calibration gauges. LOW/MID/HIGH map to 0/1/2; outputs are 2L+H, 2M, 2H+L, with target 5/2/4 and solution HIGH/MID/MID. Targets and arithmetic are displayed. Completion reads ACTIVE SOURCES: VARIABLE / HARMONIC RELATION: ABNORMAL / COMPOSITE RESPONSE: DETECTED.

Solo can operate every panel, multiplayer can split panels, and the host serializes operations through the existing interaction transaction. Nine scalar settings and three completion flags are saved/replicated by StoryManager. Reset cannot undo completed systems. Existing save/checkpoint and room-transition autosaves are reused; no new puzzle save layer exists.

## Emman presentation and performance

EmmanVisual is a replaceable pixel placeholder with a broad mantle, expressive eyes, headphones, a modest crest and **eight articulated tentacles**. Arms work two decks, a mixer, Pulse/light controls and gestures; lower arms support the body. Multiple hands animate together rather than sequentially. A wide booth is scaled around his body, with staff observing. Redraw is limited to 10Hz; one visual node draws limbs, with no tentacle physics bodies or per-frame network messages.

The Beat Hall entrance stages the party while he performs. The system detects an unexpected reference shift. His arms stop one by one via existing cutscene effect events, leaving a quiet pause before introduction. The independent-channel sample adapts to player count: solo reports one active identity and latent channels, a party reports multiple independent samples. Both find a shared harmonic root without identifying what VITAL means. Curiosity and justified technical confidence become overconfidence as he adds another comparison.

Pulse Stage escalation speeds the tentacles up, shows refused correction and feedback locking onto the party, and leads to direct-control battle. He is trying to stop feedback rather than murder the party. Defeat/retry uses the emergency isolator. Alive followup dialogue is separate from the pre-battle waiting dialogue.

Emman now uses the user-supplied emman.png through emman_sprite_frames.tres: four 70x70 idle frames in a 2x2 sheet, looping at 5 FPS, assigned in both world and battle presentation. The procedural body is only a fallback. His existing artwork is preserved by Step 22B. The generic enemy presenter now accepts an optional presentation_scene; existing enemies continue using their original art. Emman reserves 64px presentation height to keep the body/crown inside the battle layout. No new touch overlay or button layout was added.

## Boss and five attacks

Emman has 28 HP +6 per additional participant, 1 damage per hit, 1s hit grace, and one-hit DEFEND. These do not change the user's current player HP. Normal attacks are selected by the existing host-seeded selector with immediate-repeat exclusion, with harder variants below 65% HP. Difficulty is authored as HARD through mechanics, not certified by static checks.

| Attack | Visual/mechanical role |
| --- | --- |
| BASS DROP | Circular beat marks, square beat center, impacts in varying sections; harder versions add double beats |
| WAVEFORM | Traveling gapped wave bands controlled by mixer arms; harder versions add a delayed counter-wave |
| SPOTLIGHT | A light drifts over a sampled Soul, settles before impact, then blasts its visibly marked area; harder versions overlap lights |
| TENTACLE MIX | Warned top/bottom extensions, left/right sweeps/holds and targeted circular slams; suction-dot outlines distinguish limbs |
| EIGHT-TRACK GRID | Four broad lanes each show two conceptual tracks, with alternating marked beat lanes and a shared escape lane |

All five use the existing analytic Timeline and pooled hazard dictionaries. There are no projectile/tentacle actor spawns or projectile-position RPCs. A seeded safe_lane aligns wave gaps, grid exclusions, bass locations and untargeted tentacle ingress. Targeted light/slam markers rotate through current living participants using the current host target lock mechanism. Counts do not scale x4, and disconnected Souls never block progress.

The shared cadence helper also handles Emman's continuous bass/wave/tentacle/grid layers; new waves arrive before earlier ones expire. Modes remain Free for Emman, reusing the current battle movement contract. Mobile warnings are at least 1s; gaps are 72px, conceptual grid lanes are broad, and shape/border cues work muted.

## ACT and Party Sync

Listen -> Match Beat -> Call Out -> Lower Volume -> Grand Finale -> explicit Spare.

Early Call Out is dismissed and grants no late progress. After Match Beat it changes called_out/mood through a small optional state write on the existing response variant; existing variants that contain only text retain their behavior. Lower Volume requires listening/matching/calling out, and sets final_performance instead of granting immediate spareability.

**PARTY SYNC** combines Listen + Match Beat after listening, accepts the shared reference and warning, and accelerates peaceful progression. A second compatible Call Out + Lower Volume combination commits to the final discharge. Neither grants mercy or skips survival. Solo completes the same route without combinations.

## Eight-Arm Grand Finale

**58 seconds**, composed of four 12s sections and a 10s all-five climax. Stage clips switch every 4s, chosen by seeded RNG from boss-owned legal pools:

1. Opening Drop: Bass + Waveform variations.
2. Stage Control: Spotlight + Tentacle variations.
3. Multi-track: Grid + Bass variations.
4. Random Mix: Wave/Tentacle, Light/Bass, Grid/Wave and Tentacle/Light/Grid.
5. All eight arms: simplified **all five mechanics simultaneously** for 10s.

Simplified circle sizes, aligned 72px wave/grid refuge, untargeted limbs outside it and target marks with vertical escape space keep the ending authored rather than blindly stacked. Shared refuges move to neighboring lanes between clips. Existing turn tiers/carryover apply. The final has no visible countdown. Finale presentation activates every arm at a faster rate.

The small global combination overlap limit now allows five children. Spotlight and Tentacle target timestamps are sorted once during host sequence preparation, and each child's marker indices are remapped, preventing one stream from delaying another. Existing final gates, seeds, timing transport, one-hit final defense and cleanup are reused.

## Outcomes, record and information boundaries

30% HP or final_performance queues the one-time finale. A lethal burst to zero is deferred without healing. A surviving party with the emotional condition gets final_survived and spareability, but must choose Spare. An earlier FIGHT-triggered survival counts toward later ACT progression without replaying the finale.

Killed Emman commits emman_boss_outcome=killed through the existing host outcome path. Both placed actors have EnemyWorldPresence: no visible body, interaction, collider or living post-cutscene remains, including save/load and late join. Alive Emman stops the gain and acknowledges the mistake. The independent recorder finishes in either outcome; dead Emman is not required for progression.

The result establishes distinct identities, a single harmonic root and stable separation, with an incomplete VITAL cross-reference. It marks connections_shared_root_discovered and janella_route_unlocked. Archive/index interactions remain locked until their post-battle flags, preventing premature spoilers.

The arc does **not** state that they were Vital/one person, who created the source, who separated it, why separation happened, what restoration would do, or whether merging would erase them. Janella is only the next lead.

## Ring nerf and audio

Resonance Rings now spawn every 1.80s at medium intensity (floor 1.35s at higher tiers), move 25% slower with a 36px/s cap, warn for at least 1.15s, use a 1.55rad opening instead of 1.1, have 4px thickness instead of 5, and retire at radius 180 instead of 240. Other Rjay attacks retain their current tuning.

AudioManager remains the sole playback owner. Optional Emman battle/world music folders contain assignment instructions, and the existing optional semantic sounds remain available. No audio or final external artwork was generated. Every puzzle and attack remains visually understandable muted.

## Static validation and manual checks

Godot 4.7.2 parser/resource inspection: **110 scripts / 110 scene-resource files**, **zero project failures**. Emman definition: 5 normal +5 harder attacks, 5 ACTs, 2 combinations, 11 legal final clips /4 stages /58s. Current boss finals also validate. Chapter 2 dialogue parser: **17 graphs /68 beats**. All three puzzle resources, schema keys and authoring targets validate.

Serialized scene composition: **25 registered rooms**, 5 new rooms, 10 route links, 32 new interactables and 314 composed new-room nodes, with no missing parents, entries, replication targets, arc script attachments, title paths or death bindings. A self-relative replication path is normalized by the inspector. Exported packed label arrays use the same no-initializer convention as existing state_keys to retain serialized values during editor script reload. The restricted editor's certificate/settings-write/shutdown warnings are separate from these project results.

No automated tests, gameplay sessions, multiplayer suites, builds, exports or benchmarks were run. No battle/Timeline simulation or gameplay-node instantiation was used for validation.

Manual checks required: complete the five-room route forward/backward; inspect pixel scale/booth/arm poses and title on phone aspect ratios; solve all puzzles muted with 1-4 players; save/load mid-route and after completion; verify initial performance, solo/party experiment and cinematic input gates; try early/late ACT and Party Sync, FIGHT burst, final loss/retry, explicit Spare and permanent death; check all-five gap/target readability, joystick reachability, continuous wave balance, new Ring nerf, pause/return-to-menu, target/client/host disconnect and late join. Device performance remains unmeasured.

## Files created

- `art/characters/monsters/emman/README.md`
- `audio/music/battle/emman/README.md`
- `audio/music/world/emman/README.md`
- `data/battle/finals/emman.tres`
- `data/dialogue/chapter2/after_battle.json`
- `data/dialogue/chapter2/avenue_notes.json`
- `data/dialogue/chapter2/battle_intro.json`
- `data/dialogue/chapter2/chapter_opening.json`
- `data/dialogue/chapter2/confrontation.json`
- `data/dialogue/chapter2/emman_followup.json`
- `data/dialogue/chapter2/emman_wait.json`
- `data/dialogue/chapter2/experiment.json`
- `data/dialogue/chapter2/harmonic_lead.json`
- `data/dialogue/chapter2/harmonic_record.json`
- `data/dialogue/chapter2/introduction.json`
- `data/dialogue/chapter2/janella_lead.json`
- `data/dialogue/chapter2/performance.json`
- `data/dialogue/chapter2/plaza_notes.json`
- `data/dialogue/chapter2/retry.json`
- `data/dialogue/chapter2/soundworks_notes.json`
- `data/dialogue/chapter2/stage_notes.json`
- `data/enemies/emman.tres`
- `data/puzzles/emman/beat.tres`
- `data/puzzles/emman/layer.tres`
- `data/puzzles/emman/mixer.tres`
- `docs/CHAPTER_2_CONNECTIONS.md`
- `scenes/art/emman_visual.tscn`
- `scenes/world/chapter2/beat_hall.tscn`
- `scenes/world/chapter2/emman.tscn`
- `scenes/world/chapter2/harmony_plaza.tscn`
- `scenes/world/chapter2/pulse_stage.tscn`
- `scenes/world/chapter2/resonance_avenue.tscn`
- `scenes/world/chapter2/royal_soundworks.tscn`
- `scripts/chapter2/archive_record.gd`
- `scripts/chapter2/archive_record.gd.uid`
- `scripts/chapter2/connection_presentation.gd`
- `scripts/chapter2/connection_presentation.gd.uid`
- `scripts/chapter2/emman_arc.gd`
- `scripts/chapter2/emman_arc.gd.uid`
- `scripts/chapter2/emman_interactable.gd`
- `scripts/chapter2/emman_interactable.gd.uid`
- `scripts/chapter2/emman_sequences.gd`
- `scripts/chapter2/emman_sequences.gd.uid`
- `scripts/chapter2/emman_visual.gd`
- `scripts/chapter2/emman_visual.gd.uid`

## Files modified

- `autoload/story_manager.gd`
- `scripts/battle/attack_cadence.gd`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_model.gd`
- `scripts/battle/boss_final_sequence.gd`
- `scripts/battle/enemy_definition.gd`
- `scripts/battle/enemy_presentation.gd`
- `scripts/chapter1/pulse_puzzle_definition.gd`
- `scripts/chapter1/pulse_puzzle_controller.gd`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter1/legacy_soul_relay.tscn`
- `docs/BOSS_FINAL_ATTACKS.md`


## Step 22B ? Janella / Stillwater Way

Janella is a female monster: calm, attentive and strong, rather than indifferent. She repairs a garden relay beside a bench in Quiet Relay. No custom Janella artwork currently exists in the repository; the neutral non-aquatic pixel placeholder is replaceable through the same WorldArtVisual/presentation_scene API. Her best friendship with Jhanell is established in the garden conversation and post-battle route note. Prior deaths are checked directly from the four existing outcome flags: one loss, Emman specifically, or two or more losses receive restrained branches. Trust/Spare remain available in every branch. No morality manager or revival is introduced.

### Route and environment

PulseStage ? ConnectionPath ? StillwaterCrossing ? LinkedGardens ? QuietRelay ? StillwaterCourt. The existing NextLead interaction becomes the gated exit, retaining its interaction ID and replication path. An alive Emman gives the Soul-connection lead; killed Emman's staff and amplifier archive give the same destination. The existing post-battle flag unlocks both routes, including older saves with that flag already set.

Five native TileMapLayer environment scenes reuse the current detailed Veyra atlas. Ground/path/water/bank cells reference actual defined atlas coordinates; existing v3 houses, trees, shrubs, benches and Pulse props use native 1x size, feet-aligned Y sort and nearest filtering. Small houses and shaded resting areas give the region a quieter residential identity. The Echo bridge has host-owned saved completion plus matching client collision/presentation; upper/lower channel banks prevent walking around its unfinished span. Other channels are decorative, preserving room navigation. The shared current house/child scale is unchanged. Scenery is static; bridge redraw occurs only on story changes. Existing Homefire room music and pulse_hum events are reused through AudioManager. No audio is generated; Janella-specific battle music remains optional.

### Three persisted puzzles

The existing PulsePuzzleDefinition enum appends kinds 5?7. Old kinds 0?4 retain their values and behavior. Validated Interactable operations still serialize on the host.

* Linked Nodes: A advances A+B, B advances B+C, C advances C+A through OFF/HALF/FULL. Target FULL/FULL/FULL. Pressing A, B and C once from reset is one solo solution; the room explicitly shows the coupling and target.
* Echo Bridge: LEFT cycles; a captured target reaches MIRROR after two seconds; independently adjust TRIM to HALF. Target FULL/FULL/HALF. MIRROR is informational rather than another manual knob. LEFT is briefly locked while an echo settles, but TRIM stays usable. Responses latch indefinitely, so there is no timed crossing window. StoryManager saves the pending target (`-1` means none). Leaving/loading while pending restarts a generous two-second response when the host recreates the room. Reset cancels the timer and pending target. Once completed, the bridge remains open and cannot be reset into a trapped party.
* Shared Resonance: individual receivers A/B store HALF, shared receiver stores FULL. Solo records sequential samples: shared advances one level per pulse. With 2?4 active Souls the shared receiver advances two levels; separate receivers may be operated concurrently, serialized by the host. Samples record stable profile IDs, not peer IDs, and capture the party source count. No participant is permanently required, and stored samples survive a disconnect. Result: INDIVIDUAL SIGNATURES STABLE / SHARED FOUNDATION CONFIRMED / SEPARATION AGE UNRESOLVED.

Nine settings, three completion flags, a pending echo target, three sample IDs and a source count use the existing StoryManager snapshot and SaveManager schema merging. Late joins obtain the authoritative story snapshot and derive panel/bridge visuals. Incomplete local panels can reset safely; completed systems stay completed. No new save layer is added.

### Introduction and intentional test

Janella already knows the receivers have noticed the party. She calmly finishes a small repair and discusses Jhanell's older records. QuietRelay's exit requires the introduction; StillwaterCourt requires a deliberate interaction with Janella to begin the test. Existing CutsceneDirector stages up to four Souls, pauses world input, presents a non-gating majority reflection through ChoiceManager, and activates the visible connection field before the battle fade. Retry uses the same safe checkpoint logic. No machine traps the party accidentally.

### Flow Field and five attacks

See BATTLE_FLOW_FIELDS.md. Host movement adds capped current velocity to normal joystick/keyboard intent. No new control, teleport, Soul mode or per-frame current RPC is introduced. Smooth one-second direction blending, visible arrows, advance golden direction/refuge cues, mint still zones and undertow safe markers make the mechanic readable while muted. Maximum current is 34 units/s against normal Soul speed 90, further capped to 45% of a debug-adjusted speed.

Janella has 30 HP +6 per extra participant, one-hit DEFEND, 1s hit grace and the user's existing player HP=5. Five attacks use the existing battle-ID/turn seed and immediate previous-pattern exclusion, including when crossing the 65% HP boundary:

| Pattern | Normal identity | Below 65% HP |
| --- | --- | --- |
| gentle_current | Cardinal current; warned Pulses enter from the opposite edge | Three warned, smooth direction changes |
| ripple_path | Expanding gapped circles plus light drift | Additional ripple and direction changes |
| drift_orbs | Slow edge-entering orbs with analytic current curvature | Additional orb; stronger curvature |
| undertow | Gradually stronger edge-directed pull; sparse warned edge pressure; safe marker | Stronger gradual pull, capped at 34; extra direction change |
| still_point | Regional currents with a temporary calm pocket and warned refuge walls | More frequent pocket/current changes |

Normal/hard raw projectile speeds are unchanged. Positioning, relationship changes and overlap supply difficulty. Hazard count does not multiply with party size; each active Soul samples the same environmental field. Normal UI, Soul identifiers, authority, interpolation, joystick and Action behavior remain current implementations. Difficulty is a design target requiring manual play, not a static-validation conclusion.

### ACT, final test and outcomes

Ask Her ? Stay Still ? Open Up ? Let Go ? FINAL_TEST ? survive Deep Current ? explicit Spare. Requirements are resource data. Let Go relinquishes the need to control every answer, not identity or personhood. Earlier HP-triggered final completion is retained when the party later completes ACT; the final cannot replay or be skipped. Prior deaths do not disable mercy.

Deep Current is exactly **57 seconds** in the authored sequence:

| Time | Composition |
| --- | --- |
| 0?10s | Gentle Current + Ripple Path; two 5s legal clips |
| 10?20s | Drift Orbs + directional Flow/Gentle Current; two 5s clips |
| 20?30s | Undertow + Ripple Path; gradually stronger pull; two 5s clips |
| 30?42s | Seeded valid two-pattern mixtures; three 4s clips, repeat avoidance |
| 42?52s | All five mechanics together, simplified densities/geometry; lower central calm refuge |
| 52?53s | All preceding hazards and currents stop; ordinary player input remains available |
| 53?53.9s | Last ripple warning; currents stay off |
| 53.9?57s | One last centered, expanding gapped ripple |

The reusable BossFinalSequence resource gains an opt-in flow_theme, common serialized Flow schedule and exact clip cutoffs. Other bosses keep their prior carry/cadence/speed behavior. All five climax mechanics share one current rather than stacking five currents. The simplified climax directs damaging pressure above a marked lower central calm pocket. Golden advance cues allow arrival before the first wave. The ending has no carry-over, no repeated waves, and no hidden current. Janella's rings, orbs and calm-zone outlines are clipped to the actual arena so their visuals do not cover touch buttons.

Both low HP (<=30%) and emotional FINAL_TEST use the existing once-only final gate. Lethal burst cannot bypass it, enemy HP is not healed, and Spare requires final survival. Peaceful outcome leaves Janella available for followup. Killed outcome commits janella_boss_outcome before aftermath; existing EnemyWorldPresence hides/disables both world instances and their hitboxes while keeping replication paths stable. This derives from saved/late-join StoryManager state and cannot be undone by returning to QuietRelay.

Killed aftermath addresses only the caretaker, independent archive and Janella's belongings. Living aftermath lets Janella speak. Both unlock the same Jhanell route index and clue: independent Soul states now, shared foundation, separation recorded before the current journey, ORIGIN STRUCTURE SINGULAR / ARCHIVE DETAILS RESTRICTED. Jhanell is identified as the Mother of Monsters and Janella's best friend, at the secluded archive beyond Stillwater Way. The marker records the lead; there is no Jhanell room/battle yet.

Exact Vital history, the reason for separation, Jherome/Nim roles, the Great Pulse requirement and effects of a future reunion remain withheld. Neither full former identity nor the explicit four-origin revelation is delivered in this arc.

### Static validation and remaining manual checks

Only editor/parser/resource loading and static authoring/path/schema inspection are authorized here. No model/Timeline simulations, gameplay sessions, multiplayer suites, exports, builds or benchmarks are run. Godot 4.7.2 inspected 116 scripts and 127 scene/data resources with zero project parser/resource failures; 33 Chapter 2 dialogue graphs / 145 beats parsed. All five bosses' final resources passed authored combination validation (Janella 57s). Static path/schema/atlas inspection resolved 30 registered rooms, five new rooms, ten route links, 31 new interactables and 386 composed new-room nodes with zero failures. The headless editor process still exits 1 because this environment cannot read the root certificate store or save the external editor settings file; it also prints headless RID cleanup warnings. These are reported separately from the project counters. Static inspection cannot certify visual composition, difficulty, actual phone controls, live session behavior or frame rate.

Manual checks to perform later: solo/2/3/4-player puzzle completion; reset while an echo is pending; save/load and leave/re-enter with pending echo; late join before/after each completion; no duplicate party spawns; mobile arrows/joystick/buttons and ring clipping; all five normal/hard attacks; alive/killed previous-boss branches; ACT and lethal-burst final gates; 57s finale including quiet beat/last ripple; disconnect during battle/vote; Janella death on revisits/late joins/reloads; both Jhanell leads; return-to-menu/campaign reset. Confirm medium-hard mobile tuning and rendering with actual frames before release.

Step 22C is deferred: Jhanell's encounter, region, chapter-final fight and major origin explanation. Janella final art/audio remain replaceable optional assets, not invented canon.

### Step 22B exact source-file inventory

Created:
- `res://scripts/battle/flow_field.gd`
- `res://scripts/chapter2/janella_arc.gd`
- `res://scripts/chapter2/janella_interactable.gd`
- `res://scripts/chapter2/janella_sequences.gd`
- `res://scripts/chapter2/janella_visual.gd`
- `res://scripts/chapter2/stillwater_presentation.gd`
- `res://scenes/art/janella_visual.tscn`
- `res://scenes/world/chapter2/janella.tscn`
- `res://scenes/world/chapter2/connection_path.tscn`
- `res://scenes/world/chapter2/stillwater_crossing.tscn`
- `res://scenes/world/chapter2/linked_gardens.tscn`
- `res://scenes/world/chapter2/quiet_relay.tscn`
- `res://scenes/world/chapter2/stillwater_court.tscn`
- `res://scenes/art/environments/connection_path_tiles.tscn`
- `res://scenes/art/environments/stillwater_crossing_tiles.tscn`
- `res://scenes/art/environments/linked_gardens_tiles.tscn`
- `res://scenes/art/environments/quiet_relay_tiles.tscn`
- `res://scenes/art/environments/stillwater_court_tiles.tscn`
- `res://data/enemies/janella.tres`
- `res://data/battle/finals/janella.tres`
- `res://data/puzzles/janella/linked.tres`
- `res://data/puzzles/janella/echo.tres`
- `res://data/puzzles/janella/shared.tres`
- `res://data/dialogue/chapter2/janella_linked_notes.json`
- `res://data/dialogue/chapter2/janella_echo_notes.json`
- `res://data/dialogue/chapter2/janella_shared_notes.json`
- `res://data/dialogue/chapter2/janella_quiet_notes.json`
- `res://data/dialogue/chapter2/janella_court_notes.json`
- `res://data/dialogue/chapter2/janella_wait.json`
- `res://data/dialogue/chapter2/janella_followup.json`
- `res://data/dialogue/chapter2/janella_confrontation.json`
- `res://data/dialogue/chapter2/janella_retry.json`
- `res://data/dialogue/chapter2/janella_battle_intro.json`
- `res://data/dialogue/chapter2/janella_answer.json`
- `res://data/dialogue/chapter2/janella_after_battle.json`
- `res://data/dialogue/chapter2/janella_origin_record.json`
- `res://data/dialogue/chapter2/jhanell_lead.json`
- `res://data/dialogue/chapter2/jhanell_route_marker.json`
- `res://data/dialogue/chapter2/janella_introduction.json`
- `res://docs/BATTLE_FLOW_FIELDS.md`
- `res://art/characters/monsters/janella/README.md`
- `res://audio/music/battle/janella/README.md`

Godot generates a `.gd.uid` companion for each of the six new scripts above (six additional metadata files). Editor/import caches also refresh during static resource loading.

Modified:
- `res://autoload/story_manager.gd`
- `res://scripts/art/world_art_visual.gd`
- `res://scripts/battle/battle_arena.gd`
- `res://scripts/battle/battle_attack_patterns.gd`
- `res://scripts/battle/battle_controller.gd`
- `res://scripts/battle/battle_model.gd`
- `res://scripts/battle/boss_final_sequence.gd`
- `res://scripts/chapter1/pulse_puzzle_controller.gd`
- `res://scripts/chapter1/pulse_puzzle_control.gd`
- `res://scripts/chapter1/pulse_puzzle_definition.gd`
- `res://scenes/world/arrival_world.tscn`
- `res://scenes/world/chapter2/pulse_stage.tscn`
- `res://data/dialogue/chapter2/janella_lead.json`
- `res://docs/CHAPTER_2_CONNECTIONS.md`
- `res://docs/BOSS_FINAL_ATTACKS.md`
- `res://docs/BATTLE_RESONANCE_STATES.md`


## Step 22C - Jhanell / Mother of Monsters

Jhanell is a female monster, caretaker and keeper of the First Shelter's entrusted histories. Mother of Monsters is her protective role, not a literal claim of biological parenthood over all monsters or a royal throne. Her placeholder keeps ordinary adult scale, tended memorials and a composed presence. No custom Jhanell art was present on inspection; native user monster art is untouched. Valid optional SpriteFrames replace her visual through the existing interface.

### Route and three puzzle areas

StillwaterCourt -> SanctuaryApproach -> Rootway -> MemoryGarden -> SoulHall -> RootSanctuary. The existing saved Jhanell lead becomes a gated exit retaining its interaction ID and replication path. Alive Janella personally directs the party at the approach and is present for the sanctuary introduction; killed Janella leaves a note and caretaker guidance. Existing EnemyWorldPresence hides her guide instances from killed snapshots, including saves and late joins.

Approach provides the shelter's history and purpose. Rootway, Memory Garden and Soul Hall are the three major puzzle areas, each with a meaningful environmental inscription and persisted puzzle. Five native TileMapLayer scenes reuse defined Veyra atlas cells and current v3 trees, shrubs, stone memorials, tablets, old columns, shelter/bench/mural art. Static roots and ancient paths replace stage/laboratory imagery. All textures retain nearest filtering and native pixel scale, with feet aligned under Y sort. There are no new generated bitmaps or audio assets. AudioManager reuses the quieter Homefire room loop, existing battle fallback and existing events; Jhanell's future loop is optional.

The existing puzzle enum appends ROOT_CONNECTIONS (8), MEMORY_PAIRS (9), ONE_MANY (10), preserving prior values. Existing validated Interactable operations serialize on the host.

* Root Connections: match root motifs OAK/PETAL/BELL to monuments BELL/PETAL/OAK, using visible carvings and drawn connections. Each socket cycles UNLINKED/OAK/BELL/PETAL. The matching relationship is 1/3/2, not positional copying. Correct connections open Rootway.
* Memory Pairs: complete three neutral fragments: AGAINST THE COLD / WE SHELTERED, WHEN A NAME WAS LOST / WE REMEMBERED, WHEN A VOICE RETURNED / WE LISTENED. These introduce protected memory without exposing the origin answer early. Wrong pairings can cycle/reset safely.
* One / Many Hall: every active Soul records an individual echo at either outer pedestal, saved under its stable profile ID. Outer responses settle at RESPONSE, common pedestal at RESONANCE. Solo stores sequentially; a party gains two common levels per pulse and may operate separate pedestals. The host checks current participants, never a fixed party of four. A disconnect removes that person's requirement; a completed hall stays open for later arrivals. Output: CURRENT PATTERNS DISTINCT / FOUNDATION COMMON / CURRENT COUNT VARIABLE / ORIGINAL CONFIGURATION RESTRICTED.

Nine settings, three completion flags, stable sample attribution and a per-player individual echo flag use existing StoryManager snapshots and SaveManager schema merging. Completed puzzles cannot be reset into a trapped party; incomplete resets clear local settings/current-party echoes. Late joins derive current panels from the shared snapshot. No new puzzle or save manager exists.

### Cinematic introduction and consequences

Jhanell turns from a tended memorial before the party speaks. Janella's alive branch shows quiet familiarity: she can bring visitors and speak without the deference others show. Killed Janella receives a direct, colder acknowledgment of losing a best friend; Jhanell still hears the party, without pretending forgiveness. A small derived count reads existing Leynard/Wilson/Rjay/Emman/Janella outcomes for restrained/mixed/many-loss branches and ACT responses. This is not a new morality system and never resurrects a prior boss.

The first conversation is separate from the battle request. Jhanell explains the responsibility behind her title, refuses to let a missing history erase present names, and offers a deliberate trial. Existing CutsceneDirector stages 1-4 players, presents a majority reflection through ChoiceManager, activates visible Soul threads in the sanctuary field and fades into battle. No accidental malfunction causes the encounter. Defeat/retry retains existing safe checkpoint handling and guarded return-to-menu behavior.

### Soul Links, five attacks and authority

See BATTLE_SOUL_LINKS.md for the reusable API, cleanup and transport. Threads do not affect movement. Host-owned distance pressure uses generous 168-184 unit preferred distances, 1.4s initial/changed-link grace, 2.2s ordinary overstretch buildup, recovery and cooldown. Safe/strained/critical states differ in line thickness, markers and flashing dashed segments with a warning glyph, not color alone. The existing position synchronizer carries compact endpoint/tension records rather than line points. One living Soul uses a deterministic interpolated Echo Anchor; 2 use a pair, 3 a chain, 4 alternate pairs or chain. Compatible mini-clips retain link pressure. Death/disconnect recomputes safely with grace. Normal projectile damage is never globally copied to partners.

Jhanell's enemy definition uses the current simple HP/ACT schema: 40 HP +8 per extra participant, one-hit DEFEND and 1s hit grace. IMPORTANT CURRENT DEBUG SETTINGS: inspection found player MAX_HEALTH=500 and FIGHT damage=100. These manual values are preserved; the old damage log still says 1 as before this task. Difficulty cannot be assessed with these values or by static validation. No stat/debug-system rewrite was made.

| Attack | Normal | Below 65% HP |
| --- | --- | --- |
| Mother's Thread | Forgiving pair/anchor distance pressure plus moving pulses | Two clearly warned link shifts |
| Shared Burden | Targeted primary circle, then a delayed independently warned partner/anchor Pulse | More secondary echoes and marker locks |
| Separate Paths | Numbered adjacent individual lanes plus links | Slowly moving +/-8 lanes; no relocation |
| Memory Bloom | Gapped root/flower expansions with delayed echoes | Additional blooms and echoes |
| Gather / Release | Broad common field, then captured individual danger circles and warned separation pressure | Shorter 2.8s commands with 1.25s warnings |

All five normal/hard selections reuse the existing battle-ID/turn seed and previous-pattern exclusion. RNG is sampled at preparation, not per frame. Hazard count does not multiply blindly by four. Shared Burden and Release extend existing locked-target arrays and cached child updates. Separate Paths records explicitly identify the intended peer for host hit validation. The local UI shows its own lane pressure alongside numbered shared lane outlines. All controls and authority stay current; no extra mobile button is introduced.

### ACT and The First Bond

Ask the Truth -> each living participant Names Yourself -> Reach Out -> Stand Apart -> FINAL_TRIAL -> survive -> explicitly Spare. NAME YOURSELF uses the host-owned selected character ID (Will/Heart/Mind/Spark), not a slot assumption or display nickname. Each stable battle participant must affirm; dead/disconnected participants cannot block the requirement. Cold friend-loss and many-loss responses preserve emotional consequences without forcing lethal progression. No campaign-wide identity scripting language or battle affirmation save layer is added.

The First Bond lasts exactly **62 seconds**:

| Time | Sequence |
| --- | --- |
| 0-12s | Mother's Thread + Shared Burden; two 6s clips |
| 12-24s | Separate Paths + Memory Bloom; two 6s clips |
| 24-36s | Gather / Release + secondary Burden; three 4s clips |
| 36-48s | Seeded valid combinations; four 3s mini-clips |
| 48-58s | Simplified all-five climax, designed together |
| 56-58s | Threads visually tighten; physical tether remains forgiving |
| 58-59.3s | Threads and hazards disappear; each real Soul stands alone |
| 59.3-62s | One synchronized harmless visual Pulse passes through each living Soul |

The all-five climax uses two adjacent central lane groups that fit inside the Gather field, low-density top-edge pulses, a broad downward flower gap, bounded primary/secondary circles and independent Release circles. Players retain vertical room to evade markers within their lanes. There are at most two targeted streams. It does not run full-strength normal patterns together. The farewell has no damage and ordinary movement remains enabled. This is an authored survivable layout, not a gameplay-verified guarantee; phone/co-op checks remain required.

Both <=30% HP and FINAL_TRIAL use the existing once-only final gate. Debug burst damage cannot skip it, enemy HP is never healed to enforce it, and final survival precedes Spare. A prior HP-triggered final remains completed when the party later reaches emotional acceptance. No auto-Mercy occurs.

### Both outcomes, revelation and chapter completion

Peaceful Jhanell survives and willingly answers. Killed Jhanell commits jhanell_boss_outcome before aftermath; EnemyWorldPresence removes visible/interactive/collision presence while retaining replication paths. Saves, late joins and revisits derive permanent death from the same snapshot. Her protected memory opens in the lethal branch. Living Jhanell never speaks in that branch; surviving Janella responds with grief, not a cheerful remark. Dead Janella never appears or speaks in either branch.

Exact peaceful revelation: **You weren't born as four.**

Exact lethal record: **THEY WERE NOT BORN AS FOUR.**

A dedicated pause follows the statement. Context confirms that pre-separation configuration was singular, separation predates retained memories, and the four current identities are real. Solo wording recognizes one currently active identity without erasing the others. Jhanell does not decide individuality for them. Asked whether they were Vital, she does not confirm it; older identity/cause fields remain obscured or restricted. If Janella died, giving the answer explicitly does not equal forgiveness.

After the revelation and restrained Masks lead, the host saves connections_origin_truth_seen, jhanell_post_battle_seen and chapter_2_complete. The existing chapter title scene presents CHAPTER 2 COMPLETE / CONNECTIONS through replicated story state. chapter remains 2. The final marker preserves the investigation record; it is not an exit to unimplemented content.

Chapter 3 handoff only: **MASKS**, seeking old personal records, memories and hidden historical identities. Future documented order: **JAMES -> STANLY -> RENZ**. No Chapter 3 room, boss, battle or story arc is implemented or launched.

Withheld: confirmation that the original being was Vital, exact separation method/reason, Jherome/Nim roles, Vital's instability, the Great Pulse's requirement, consequences of recombination and ending choices. The answer is explicit but the full history remains open.

### Validation scope and manual handoff

Only editor import, parser/resource loading and static authored metadata/path/schema/atlas checks are run. No model/Timeline/link tick simulation, gameplay session, multiplayer suite, Android build, export or benchmark is run. Final static counters: 122 scripts / 144 scene-data resources, 51 Chapter 2 dialogue graphs / 247 beats, all six bosses' final resources (Jhanell 62s) with zero authored validation errors. Room/schema/atlas checks resolve 35 registered rooms, five new rooms, ten route links, 33 new interactables and 406 composed new-room nodes with zero failures. One stale RelayApproach UID in the already-modified world registry was removed; its actual scene path is preserved. The headless editor still exits 1 with root-certificate and external editor-settings-save errors plus headless RID cleanup warnings. Those are reported separately from the zero project parser/resource counters.

Manual checks still needed: solo and 2/3/4-player formations and echoes; all puzzles/reset/save/load/late join/disconnect; actual safe/strained/critical readability on phone; partner target delay and separate-lane pressure; Gather vs Release separation and warnings; compatible link-pressure carry; death/disconnect rebuild and menu/transition cleanup; every normal/hard/final composition; burst-damage and ACT gates; explicit Spare; friend alive/dead and many-kill branches; both revelation paths/pause; Jhanell permanent absence on revisit/reload/late join; completion title on host/clients; no Chapter 3 launch; rendered native-art scale and performance on hardware. Difficulty remains a HARD design target requiring normal debug values and manual play.

### Step 22C exact file inventory

Created (including Godot-generated script UIDs):

- `res://art/characters/monsters/jhanell/README.md`
- `res://audio/music/battle/jhanell/README.md`
- `res://data/battle/finals/jhanell.tres`
- `res://data/dialogue/chapter2/janella_sanctuary_guidance.json`
- `res://data/dialogue/chapter2/jhanell_after_battle.json`
- `res://data/dialogue/chapter2/jhanell_answer.json`
- `res://data/dialogue/chapter2/jhanell_approach.json`
- `res://data/dialogue/chapter2/jhanell_battle_intro.json`
- `res://data/dialogue/chapter2/jhanell_confrontation.json`
- `res://data/dialogue/chapter2/jhanell_followup.json`
- `res://data/dialogue/chapter2/jhanell_introduction.json`
- `res://data/dialogue/chapter2/jhanell_janella_reaction.json`
- `res://data/dialogue/chapter2/jhanell_memory_notes.json`
- `res://data/dialogue/chapter2/jhanell_one_many_notes.json`
- `res://data/dialogue/chapter2/jhanell_retry.json`
- `res://data/dialogue/chapter2/jhanell_revelation.json`
- `res://data/dialogue/chapter2/jhanell_root_notes.json`
- `res://data/dialogue/chapter2/jhanell_sanctuary_notes.json`
- `res://data/dialogue/chapter2/jhanell_truth_context.json`
- `res://data/dialogue/chapter2/masks_lead.json`
- `res://data/dialogue/chapter2/masks_route_marker.json`
- `res://data/enemies/jhanell.tres`
- `res://data/puzzles/jhanell/memory.tres`
- `res://data/puzzles/jhanell/one_many.tres`
- `res://data/puzzles/jhanell/roots.tres`
- `res://docs/BATTLE_SOUL_LINKS.md`
- `res://scenes/art/environments/memory_garden_tiles.tscn`
- `res://scenes/art/environments/root_sanctuary_tiles.tscn`
- `res://scenes/art/environments/rootway_tiles.tscn`
- `res://scenes/art/environments/sanctuary_approach_tiles.tscn`
- `res://scenes/art/environments/soul_hall_tiles.tscn`
- `res://scenes/art/jhanell_visual.tscn`
- `res://scenes/world/chapter2/jhanell.tscn`
- `res://scenes/world/chapter2/memory_garden.tscn`
- `res://scenes/world/chapter2/root_sanctuary.tscn`
- `res://scenes/world/chapter2/rootway.tscn`
- `res://scenes/world/chapter2/sanctuary_approach.tscn`
- `res://scenes/world/chapter2/soul_hall.tscn`
- `res://scripts/battle/soul_links.gd`
- `res://scripts/battle/soul_links.gd.uid`
- `res://scripts/chapter2/jhanell_arc.gd`
- `res://scripts/chapter2/jhanell_arc.gd.uid`
- `res://scripts/chapter2/jhanell_interactable.gd`
- `res://scripts/chapter2/jhanell_interactable.gd.uid`
- `res://scripts/chapter2/jhanell_sequences.gd`
- `res://scripts/chapter2/jhanell_sequences.gd.uid`
- `res://scripts/chapter2/jhanell_visual.gd`
- `res://scripts/chapter2/jhanell_visual.gd.uid`
- `res://scripts/chapter2/sanctuary_presentation.gd`
- `res://scripts/chapter2/sanctuary_presentation.gd.uid`

Modified:

- `res://autoload/story_manager.gd`
- `res://data/dialogue/chapter2/jhanell_lead.json`
- `res://data/dialogue/chapter2/jhanell_route_marker.json`
- `res://docs/BOSS_FINAL_ATTACKS.md`
- `res://docs/CHAPTER_2_CONNECTIONS.md`
- `res://scenes/world/arrival_world.tscn`
- `res://scenes/world/chapter2/stillwater_court.tscn`
- `res://scripts/battle/battle_act_definition.gd`
- `res://scripts/battle/battle_arena.gd`
- `res://scripts/battle/battle_attack_patterns.gd`
- `res://scripts/battle/battle_controller.gd`
- `res://scripts/battle/battle_model.gd`
- `res://scripts/battle/battle_participant.gd`
- `res://scripts/battle/battle_view.gd`
- `res://scripts/battle/boss_final_sequence.gd`
- `res://scripts/battle/soul_state_transport.gd`
- `res://scripts/chapter1/pulse_puzzle_controller.gd`
- `res://scripts/chapter1/pulse_puzzle_definition.gd`
