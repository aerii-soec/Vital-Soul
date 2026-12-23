# Chapter 4: FRACTURES - Steps 24A and 24B

Lance is the first Chapter 4 boss. Step 24B now continues through Yael, the Slumbering Void Sloth, to the Yhuan approach checkpoint. Yhuan's full arc and encounter are not implemented. Boss order remains Lance -> Yael -> Yhuan. Existing networking, dialogue, choices, saves, transitions and permanent enemy death systems are reused.

## Opening, world and art

After Chapter 3, the east gate of FracturesApproach opens FractureLine. The opening stages flickering conduits, vibration/dialogue, a regional shock and distant collapse warning, then displays CHAPTER 4 / FRACTURES once. It sets chapter4 started, returns to current-day presentation and does not reuse Memory Layer as a failure state. The current CutsceneDirector owns fades, quiet audio, input gates, shared actor motion and checkpoint lifetime. Loaded peers and a peer becoming ready during the title window receive the same title event.

Route: FractureLine -> FractureBridge -> EmergencyHub -> one of MainRepairRoad / ServiceConduit / OldScaffold -> StabilizerYard -> LanceCourt -> PulseAnalysis -> YaelApproach. There are ten new Room scenes, bringing the campaign registry to67. Each has the normal entries/four party markers. Existing detailed terrain/prop assets are reused, with cracked repair masonry, exposed conduits, braces, scaffold passages, emergency markings and repeated repair records. No source environment artwork or audio was generated/replaced.

Lance is a FRACTURED GARGOYLE WITH A LANCE. His dedicated editable art/characters/monsters/lance/lance_sprite_frames.tres now contains the user's supplied artwork; those PNGs, frame regions and animation choices are preserved. Its README describes editing the shared world/battle/friendly art source. World Lance has the current ground shadow; battle art does not.

His exhaustion is established before his encounter: repairs fail again, a warning reads DO NOT CROSS / I KNOW, workers explain his repeated efforts, and route evidence points to an external disturbance. He rescues trapped workers by gliding down, locking his lance into the brace and holding it with his stone body while they escape. He is protective, direct, impatient and frustrated that nothing stays repaired, rather than angry without cause. Persistent prior killed-boss outcomes add a restrained confrontation line.

## Exploration trials

The host's one-second FractureRegion timer maintains a saved scalar clock in designated Chapter4 rooms. A30-second cycle is STABLE0-12, UNSTABLE warning12-18, CRITICAL18-24, recovery24-30. Clients display the replicated shared state. The clock/tasks pause during dialogue, choices, cinematics, battle, loading and transition; engine pause also pauses the timer. This is present-day Pulse failure, not historical Memory.

1. Fracture Bridge: four segments and a two-anchor capacity. Each physical control toggles a segment; a third active anchor releases the lowest-numbered held one. Anchored segments remain present during critical pulses. Unheld gaps recover Souls/players to the reinforced landing through the existing host movement path, without instant death or inventing world HP. The host checks gaps each physics frame; no crossing between slow polling ticks. A cycle held by anchors plus reaching the far landing secures the route. Solo can plan, wait and cross during recovery; a party may divide anchoring.
2. Emergency Routing: the current majority ChoiceManager allocates one line to Main Road, Service Passage or Old Walkway. Actual route exits require the selected line. Main Road has fallen central masonry, Service Passage offset conduits, Old Walkway a narrow scaffold passage. Distinct clues explain local repairs versus incoming network faults. All reconnect at StabilizerYard; the console can reroute indefinitely and no choice permanently blocks progress.
3. Hold the Line: Foundation, Flow and Relay start70/100, service adds40 capped100. Every five active seconds one station loses5 (10 during a critical pulse). Keep all above zero for150 active seconds (2.5minutes). A zero pauses progress until repaired rather than resetting it. Solo distances/timing allow visiting all three; multiplayer can share duties. Partial progress and permanent success persist. After successful local repair, a larger external shock causes STABILIZATION LOST; dialogue explicitly distinguishes network failure from player failure. Lance's rescue follows in the court.

## Battle model and seven abilities

See DYNAMIC_ARENA_MORPHING.md for API, designed polygons, safe resizing, temporary exclusions, coordinate mapping, authority, reset and performance design. Every Lance ability reads current geometry. The existing host controller/timeline, seeded targeting, shared global tuning and Soul synchronizer remain in charge.

Early (>70%HP): Fracture Thrust, Cracked Guard, Stone Impale. Mid (70-35%): add Shatter Drive and Winged Lunge. Low (<=35%): all seven with hard variants and BREAKING POINT queued. The35% threshold is allowed for the new arena-morph final theme while earlier boss validation rules stay unchanged. Existing seeded selection avoids immediate repeats and excludes Guard while active. Each pool references authored resources, not a second enemy-stat system.

- FRACTURE THRUST: fixed locked target/lane warning, then a fast physical lance dash/trail. Narrow horizontal/vertical corridors settle first. A direct thrust can apply4-second Fractured Guard; the next direct Lance thrust/lunge within it gains one capped extra damage and consumes it. No DoT/status framework or Armor stat was added.
- SHATTER DRIVE: expanding ground waves with a broad angular opening, actual diamond boundary transition, a brief0.6-second30% slow on hit, and a delayed hard wave. No long stun.
- CRACKED GUARD: a real stance lasting the next party's FIGHT actions. It halves direct FIGHT damage using a fractional damage bank, so the current1-damage attack alternates0/1 while guarded. ACT/support counterplay remains available; helping/honest confrontation can drop it. It expands the arena and creates one visible temporary stone exclusion with supporting spikes. Reflection is omitted: current damage handling has no appropriate direct command-phase reflection path.
- WINGED LUNGE: winged takeoff/position warning followed by a locked dive across the current wide/tall/shifted shape; existing round-robin living-Soul target locks avoid host-only targeting. Secondary wing pressure is bounded.
- RUPTURE SPIRAL: rotating lance sectors/multi-hit pressure with normal hit grace, then staged compression; hard variants add a delayed second arc. The arena returns afterward.
- MOLTEN FRACTURE: warned temporary burning branches in an expanded arena, with a central route remaining open. Contact damage follows ordinary hit grace; no stacking DoT or permanent filling.
- STONE IMPALE: locked targeted spikes plus delayed normalized offset/line spikes. Positions clamp inside the current shape and expire.

Mid/high Pressure uses authored compatible support mappings (Shatter->Thrust, Lunge->Impale, Molten->Lunge, Spiral->Shatter), rather than arbitrary ability combinations. Guard already supports spikes. Shared parameters retain user tuning precedence. Base speeds350/420, per-turn growth0.045 capped1.55; difficulty is intended very hard but has not been play-verified.

Pressure is battle-local0-100 with LOW/MEDIUM/HIGH/CRITICAL tiers. It changes morph speed, combinations and additional mid-pattern shape changes, not huge damage multipliers. Calm reduces growth. Action near either A Fracture Anchor removes18 Pressure, can widen one upcoming compression and removes one molten branch. Host validates proximity, membership, cooldown and consumption. The final corridor is never cancelled and active morphs are never rewritten.

## ACT, final and outcomes

ASK WHAT HAPPENED -> HELP HIM (actually transfers stabilizer load/removes Pressure and Guard) -> STAY CALM -> CALL HIM OUT (early angers him; late earns an honest admission) -> YOU CANNOT FIX EVERYTHING -> FINAL_BREAK -> survive BREAKING POINT -> explicit MERCY (the existing ACT resolution route). The point is accepting help, not abandoning responsibility. Spare leaves him exhausted, irritable and more willing to share work, not instantly cheerful.

BREAKING POINT lasts exactly78 seconds, with no healing. Its legal seeded clip pools use the current final builder:

| Phase | Duration | Geometry / ability emphasis |
| --- | --- | --- |
| Defensive spacing |12s| Horizontal/vertical corridors and warned thrusts |
| Breaking stone |12s| Large/diamond, Guard/Impale and Shatter/Impale |
| Aerial crossing |12s| Wide/shifted Lunge with Thrust/Impale |
| Molten rupture |12s| Expanded/small Molten/Spiral/Shatter |
| Random breaking mix |15s| Three seeded5-second compatible clips |
| Controlled stone climax |4s| Wide; Guard, Impale, Lunge, Shatter |
| Controlled molten climax |5s| Compression; Molten, Spiral, Thrust |
| Final Fracture Thrust |6s| Long corridor, safe opposite-side placement, longer1.8-second warning, strongest thrust, return to standard |

The all-seven climax is divided across controlled clips; it does not run seven full attacks simultaneously. Every morph serves an attack, with at least several seconds between shape changes. The existing protected-final lifecycle prevents peaceful or burst-damage FIGHT routes from skipping it. After survival Mercy is available for the peaceful route; FIGHT remains lethal. Killed Lance remains absent/disabled through the existing outcome presence handler on return, save/load or late join. Both outcomes open analysis.

## Pulse analysis and handoff

Exact core clue: REGIONAL FAILURE: ACTIVE. LOCAL ORIGIN: NOT FOUND. NETWORK FAILURE: MULTIPLE REGIONS. SIGNATURE QUERY: VITAL. RESPONSE: NONE.

This establishes widespread correlated Great Pulse failures and a Vital query. Alive Lance responds, ...It was not here. If dead, workers and the diagnostic still convey the clue, avoiding a story lock. The next identified signal is slow, weak and unresponsive, unlocking the Yael approach, which now connects to Stillfall Basin in Step 24B.

It does NOT say WAITING FOR VITAL, confirm the protagonists were Vital, reveal creation by Jherome, Nim helping the split, instability/separation causes, why the Great Pulse needs Vital, reunion costs or endings. Chapter4 is not marked complete.

## Persistence and validation

StoryManager adds typed chapter start/title, fracture clock/state, bridge anchors/cycle success, routing choice, station charges/150-second progress, Lance met/confrontation/outcome/complete, post-battle analysis and Yael-route flags. Current SaveManager snapshots/restores schema defaults and partial room state; no replacement save data/model was added. Temporary arena shapes/blocks, Pressure, Guard, status timers, molten zones and final phase stay battle-local and are not campaign-saved.

Static validation reports174 GDScripts,207 scenes/resources,106 Chapter3/4 dialogue graphs (24 new Lance graphs),67 registered rooms and ten valid designed arena presets. Lance has seven normal/seven hard resources and a validated78-second final. Serialized scene checks cover ten new rooms,21 directed links and42 interactables, including replication, entry, title, crisis actor, death binding and art paths. No parser/resource/schema failures were reported. The command environment emits existing certificate/user-log/editor-settings permission and headless editor shutdown warnings, separately from content validation.

No gameplay scene, attack/movement timeline simulation, automated gameplay test, multiplayer suite, build/export or benchmark was run. Manual verification remains required for the complete route; solo and1-4 player bridge timing/recovery; routing votes/disconnects;150-second station workload; crisis scene/readability; all presets/corners/block projection; real safe gaps in combinations; touch readability/minimum dimensions; Anchors and status expiry; guard reduction; final placement/78-second survival; death/Mercy/burst protection; save/load partial progress; late join/reset/menu teardown; art anchors and mobile performance. Static success is not a balance/performance claim.

## Exact file inventory

Created source/content files (generated Godot .uid/import/editor caches excluded):

- `art/characters/monsters/lance/README.md`
- `art/characters/monsters/lance/lance_sprite_frames.tres`
- `data/battle/finals/lance.tres`
- `data/dialogue/chapter4/lance/after_alive.json`
- `data/dialogue/chapter4/lance/after_dead.json`
- `data/dialogue/chapter4/lance/analysis.json`
- `data/dialogue/chapter4/lance/analysis_alive.json`
- `data/dialogue/chapter4/lance/analysis_dead.json`
- `data/dialogue/chapter4/lance/bridge_note.json`
- `data/dialogue/chapter4/lance/confrontation.json`
- `data/dialogue/chapter4/lance/followup.json`
- `data/dialogue/chapter4/lance/hold_note.json`
- `data/dialogue/chapter4/lance/introduction.json`
- `data/dialogue/chapter4/lance/killed_history.json`
- `data/dialogue/chapter4/lance/main_clue.json`
- `data/dialogue/chapter4/lance/opening.json`
- `data/dialogue/chapter4/lance/repaired_wall.json`
- `data/dialogue/chapter4/lance/rescue.json`
- `data/dialogue/chapter4/lance/retry.json`
- `data/dialogue/chapter4/lance/routing_note.json`
- `data/dialogue/chapter4/lance/service_clue.json`
- `data/dialogue/chapter4/lance/stabilization_lost.json`
- `data/dialogue/chapter4/lance/walkway_clue.json`
- `data/dialogue/chapter4/lance/warning_sign.json`
- `data/dialogue/chapter4/lance/worker.json`
- `data/dialogue/chapter4/lance/yael_boundary.json`
- `data/dialogue/chapter4/lance/yael_hook.json`
- `data/enemies/lance.tres`
- `docs/CHAPTER_4_FRACTURES.md`
- `docs/DYNAMIC_ARENA_MORPHING.md`
- `scenes/art/lance_visual.tscn`
- `scenes/world/chapter4/emergency_hub.tscn`
- `scenes/world/chapter4/fracture_bridge.tscn`
- `scenes/world/chapter4/fracture_control.tscn`
- `scenes/world/chapter4/fracture_exit.tscn`
- `scenes/world/chapter4/fracture_line.tscn`
- `scenes/world/chapter4/lance.tscn`
- `scenes/world/chapter4/lance_court.tscn`
- `scenes/world/chapter4/main_repair_road.tscn`
- `scenes/world/chapter4/old_scaffold.tscn`
- `scenes/world/chapter4/pulse_analysis.tscn`
- `scenes/world/chapter4/service_conduit.tscn`
- `scenes/world/chapter4/stabilizer_yard.tscn`
- `scenes/world/chapter4/yael_approach.tscn`
- `scripts/art/fracture_environment.gd`
- `scripts/art/lance_visual.gd`
- `scripts/battle/arena_morph.gd`
- `scripts/battle/fracture_patterns.gd`
- `scripts/battle/fracture_pressure.gd`
- `scripts/battle/lance_battle.gd`
- `scripts/chapter4/fracture_control.gd`
- `scripts/chapter4/fracture_exit.gd`
- `scripts/chapter4/fracture_region.gd`
- `scripts/chapter4/lance_arc.gd`
- `scripts/chapter4/lance_interactable.gd`
- `scripts/chapter4/lance_sequences.gd`

Modified existing source/content files:

- `autoload/story_manager.gd`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter3/fractures_approach.tscn`
- `data/dialogue/chapter3/renz/chapter4_boundary.json`
- `scenes/battle/battle_layout.tscn`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_model.gd`
- `scripts/battle/battle_participant.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/enemy_presentation.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/soul_presentation.gd`
- `scripts/battle/boss_final_sequence.gd`


## Follow-up environment art

The Chapter4 rooms now use dedicated slate/repair-road/scaffold/conduit tiles and native repair equipment sprites. See [CHAPTER_4_ART.md](CHAPTER_4_ART.md) for asset paths, previews, pixel budgets and validation scope. The Step24A inventory above remains the implementation milestone record.


## Hard boss retune

Lance now uses the shared Chapter4 hard profile,9/10 normal/hard waves, repeated support attacks and host-locked pursuit circles to discourage idle safe spots. BREAKING POINT stays78 seconds with denser clips. See [BOSS_DIFFICULTY.md](BOSS_DIFFICULTY.md) for current numbers, morph safety and the Chapter4-5 authoring standard. Player debug stats are preserved and must be considered during balance review.


## Step 24B - Yael, the Slumbering Void Sloth

Yael is **The Sleeping Calamity**: a reclining sloth monster, dark violet fur, lighter face/belly, claws, sleepy eyes and crescent/star motifs. There was no existing Yael art in the checkout. A replaceable low, soft sloth placeholder stays still while his powers operate independently. `art/characters/monsters/yael/yael_sprite_frames.tres` supplies the shared world/battle/friendly looping idle resource; its README explains adding PNGs with their actual frame dimensions. It has empty frames until the user supplies art. His world shadow follows the existing shadow system; battle art has no ground shadow.

### Region and route

YaelApproach -> StillfallBasin -> DeferredCauseway -> GravityGarden -> RestStation -> QuietGravity -> YaelHollow -> DormantNode -> YhuanApproach. Eight new rooms bring the registered campaign total to 75. Every room uses the Chapter 3 Masks exploration track, normal room entries, four party markers and existing room transitions. YhuanApproach is a recorded handoff checkpoint, not the start of his full arc.

The quiet basin uses native-size stone/wood textures in cool violet/blue-grey, still water ribbons, suspended rubble with grounded shadows and lift markers, drooping shoots, dim lamps and abandoned benches. Cosmic accents appear around the hollow/node, not in an outer-space backdrop. Existing artwork is reused rather than replaced. Low-motion ambience redraws on story-clock changes, with no continuous heavy shader or physics simulation. Yael's STABLE / UNSTABLE / CRITICAL state describes response delay and dormancy, not Lance's violent cracks.

### Pulse Delay and puzzles

`DormancyRegion` advances one host-owned active-second clock. Every delayed request records a due tick, so clients, save/load and late joins share the same result. Dialogue, choices, cinematics, battles, loading, transitions and tree pause stop the clock. Mechanism requests use the existing validated interaction path; pending duplicate requests are rejected rather than restarting the delay. Visible DELAY countdowns and accepted-interaction messages explain the three-second response.

1. **Deferred Causeway:** four independent numbered controls queue their matching bridge sections. Multiple requests may be pending together. Sections dock after three active seconds; all four docked secures the exit permanently. The moving visual sections/outlined anchors communicate the result. This is a top-down route-assembly puzzle with a gated onward exit, not precision platforming or arbitrary rigid-body collision.
2. **Gravity Garden:** DOWN / LEFT / UP / RIGHT select four designed snapped arrangements. After the delay, the matching fragment docks at its predefined anchor and remains secured. Docking all four opens the route. No arbitrary physics or transform replication is added.
3. **Let It Rest:** A / B / C drive a 12-pulse buffer. Active components gain 12 fatigue per active second; inactive components recover 8. Repeated waking adds 22 fatigue, switching adds 8, and sleeping components at 80+ cannot be reawakened until recovered. WAKE / TIRED / SLEEPING / RESTORED labels and fatigue bars explain the states. Use each component, rotate usage, and let each recover to zero; a full buffer plus all three restoration records completes the puzzle. Fatigue progression pauses outside RestStation. Solo needs no simultaneous button hold; multiplayer shares the same host-owned components.

### Introduction and story

The party crosses the quiet infrastructure, then finds Yael already asleep beside the node. There is a pause, unanswered greeting and a low-energy conversation. He did not know his resonance was unconsciously stabilizing the basin. He is observant and dry, not foolish. The VITAL-associated node response mildly interests him; the party's refusal to leave prompts him to move space around them without getting up. Cutscenes reuse the existing black entry fade and checkpoint system. Retrying, battle cancellation, return to menu and teardown retain null/tree guards; battle completion releases his checkpoint before reconciliation.

### Awakening and ACT route

BattleYael keeps Awakening in the existing battle-local enemy-state dictionary: 0-24 HALF ASLEEP, 25-49 DROWSY, 50-74 STIRRING, 75-99 AWAKE, 100 CALAMITY. FIGHT adds 24 per living attacker plus a damage-fraction contribution capped at 16 per hit; prior boss kills add a small starting bonus capped at 20. Successful dodging/time passing add nothing. STAY QUIET suppresses that cycle's FIGHT gain to 20%. Values clamp to 0-100. Reaching 100 also queues the protected final. Battle-local values are never written into campaign saves.

- OFFER PILLOW: -20 Awakening, unique peaceful progress.
- TELL BEDTIME STORY: -15, unique peaceful progress and a dry critique.
- STAY QUIET: -6, unique peaceful progress and one-cycle suppression.
- OFFER SNACKS: -23, unique peaceful progress; no inventory requirement.
- LET HIM SLEEP: requires at least three distinct peaceful actions and Awakening <=30. Sets FINAL_DREAM; the failing Pulse node forces the wake-up, rather than the party attacking him to trigger it.
- SPARE: only after FINAL_DREAM and surviving Reality Collapse. Existing final-before-spare rules remain authoritative. A party that previously attacked can still calm him after the final and resolve peacefully.

### Six signature attacks

| Fixed name | Behavior |
| --- | --- |
| LAZY ORBIT | Seeded moons orbit varying anchors, change radius and reverse; higher tiers add offset moons. |
| GRAVITY NAP | A miniature black hole pulls all living Souls while stars spiral inward; outer resistance band preserves control. |
| CAN'T BE BOTHERED | Stars travel into numbered portal entries and emerge from their matching exits. Dashed links and unique numbers distinguish pairs without color reliance. Higher Awakening adds a second pair. |
| SNOOZE BUTTON | Clock warning precedes 70% Soul movement, alternating with normal speed. Hazard, network, menu and dialogue timing stay unchanged. |
| DREAM DRIZZLE | Quiet pillow-marked bubbles are harmless; star-marked bubbles burst into four real stars. Seeded trajectories/layers are separate from James's illusion logic. |
| ACCIDENTAL APOCALYPSE | Large warned meteor impact zones release expanding waves with broad openings; high Awakening adds delayed opposite impacts. |

All six include warned host-locked position markers to discourage permanent safe corners. Early pool: Orbit / Drizzle / Can't Be Bothered. Add Gravity Nap at 25, Snooze at 50 and Apocalypse at 75. Existing host-seeded nonrepeating selection chooses from the eligible resource pool. Editable normal/hard resources, turn growth and the Chapter 4 difficulty profile remain in the tuning pipeline. High Awakening increases overlapping layers and speed, not damage. This intended very-hard difficulty has not been gameplay-verified.

### WAKE UP ? REALITY COLLAPSE

**Exactly 78 seconds**, both routes, no heal or early Mercy bypass. Existing BossFinalSequence chooses only authored compatible clips. Previous analytic hazards are captured at the last normal dodge phase, restored as a frozen dream at final entry, then resume briefly under the first gravity direction. Because command phases intentionally clear active hazards, this reuses a compact snapshot instead of letting live projectiles persist through menus. The portrait opens its eyes while remaining physically still.

| Phase | Duration | Emphasis |
| --- | ---: | --- |
| FROZEN DREAM | 8s | Brief frozen/silent opening, moons/bubbles, first rotation and gravity shift. |
| GRAVITY FAILURE | 10s | Expanded rotated arena, center/offset pull, inward stars and moons. |
| RIFT NETWORK | 10s | Numbered portal mappings with offset bubble/orbit pressure. |
| TIME COLLAPSE | 10s | Warned 70%/normal Soul time with dreams/orbits. |
| ACCIDENTAL APOCALYPSE | 10s | Warned meteors and compatible dream/portal support. |
| RANDOM REALITY FAILURE | 15s | Three host-seeded five-second approved combinations. |
| REALITY COLLAPSE climax | 15s | Five seconds orbit/portal/time, five seconds black-hole/dream/meteor convergence, five seconds isolated shockwave. |

Low Awakening keeps one portal pair, one dream layer, fewer echoes, slower transitions and a wider shockwave opening. High Awakening adds portal pairs, dream layers, meteor echoes, faster rotations, extra warned gravity changes and narrower (still authored) shockwave gaps. Three deliberately reduced climax components replace arbitrary full-pattern stacking. The massive hole converges debris toward the center; its outer resistance lane and capped pull retain joystick control. The final clip clears previous mixtures, compresses in silence with a visible safe-direction ray, then emits one expanding shockwave. Existing pulse-warning audio is reused; no audio is generated. Following the continuous-BGM fix, the music remains audible through the frozen opening and compression; visual cues and the warning sound remain. Afterward Yael folds down, Awakening resets and he complains about the effort.

### Arena rotation, gravity, portals and time

See [YAEL_BATTLE_SYSTEMS.md](YAEL_BATTLE_SYSTEMS.md). BattleArenaMorph remains the one shared polygon system. Authored 0/90/180/270-degree targets interpolate rotation without collapsing opposite vertices through the center. Rotated shapes fit the existing mobile envelope; HUD, controls and portrait remain upright. A warning precedes each morph; a short 0.3s rotation-entry grace and existing projection grace protect Souls during safe resizing. No boundary deals damage.

Fields, seeds, target locks, portal mappings and Awakening travel in the existing reliable attack packet. Both host and renderer sample the same analytic geometry against the existing attack clock. Only host Soul movement/hit detection changes health/position. Gravity adds capped drift and stays below 40% of effective focused/slowed movement, never replacing input or teleporting Souls. Time slow changes only the model's movement multiplier. All non-dodge phases reset geometry, movement scale and gravity control limits; no temporary battle fields enter StoryManager/SaveManager.

### Outcomes, clue and handoff

Killed Yael is persistently absent through the existing EnemyWorldPresence system: visual, interaction, collision layers/shapes and future living dialogue. Spared Yael sleeps and sets `yael_portal_help_available` as a future hook, without a companion system. Either outcome opens DormantNode. Its exact record is:

> RECOVERY ROUTINE: SUSPENDED.
> REQUIRED SIGNATURE: VITAL. CONDITION: UNMET. NETWORK RESPONSE: DORMANT.

This establishes that a recovery condition associated with Vital is missing. Alive Yael observes only that a condition is missing. The next trace reports ceased retries and Pulse activity approaching zero, setting `yhuan_route_unlocked`. The party still does not know that they were Vital, who created Vital, why Vital became unstable/disappeared, Nim's role in the split, why the Pulse requires Vital or what reunification means. The explicit conclusion that the Great Pulse is waiting for Vital is withheld for Yhuan.

The typed story schema persists route start, puzzle state/pending delays, met/confrontation, completion/outcome, post-battle/node access, analysis/signature clue, portal-help hook and Yhuan unlock. Existing snapshots, backups, restore-default merging and host-owned shared replication handle them without a new save format or manager.

### Validation and file inventory

Static parser/resource/scene/dialogue/final schemas and source references only. At implementation: 184 scripts, 75 registered rooms, eight Yael rooms with 15 links/35 interactables, 11 protected boss finals, 40 Chapter 4 graphs, 40 authored preset/rotation geometry checks and zero schema/reference failures. Godot's sandbox environment still reports the existing Windows root certificate-store warning; it is not a GDScript/parser error. No gameplay, attack-timeline simulation, multiplayer suite, export/build or benchmark was run. Manual verification is still needed for puzzle clarity, save/load pending responses, four-player/late-join/disconnect flows, both outcomes, final overlap routes, rotation boundaries, mobile touch sizes and performance. Existing debug player HP/damage edits are preserved and should be restored deliberately before balance judgment.

See [STEP_24B_FILES.md](STEP_24B_FILES.md) for the exact created/modified source files.


Yael hardening follow-up: denser sustained normal/hard waves, higher speeds, paired inward spirals, top/bottom six-star dreams, angled portal exits and a denser 78-second final are described in [YAEL_BATTLE_SYSTEMS.md](YAEL_BATTLE_SYSTEMS.md#harder-yael-retune). This supersedes the original four-star dream presentation and earlier numeric tuning above.


## Step 24C - Lastlight / Yhuan / Chapter 4 climax

Yael's discovery now leads through seven Lastlight rooms and three evidence-based puzzles to Yhuan, the Broken Marionette. The supplied five-frame artwork is preserved. Deterministic stopped recovery ends in DROPOUT and a manual bypass; puzzles reconnect one failed clock linkage, reconstruct gradual abandonment, and restore a visually readable incomplete music cylinder.

The existing host-owned battle architecture now supports String Tension, Action-based knots, partial hand restraints, puppet-controlled arena changes, six signature attacks and a protected **THE FINAL PERFORMANCE (90 seconds)**. Peaceful resolution requires explicit MERCY after surviving it; lethal resolution persists through the existing world-presence/save system. Optional collapsed outcomes and an extra post-collapse attack were omitted to keep the existing outcome contract.

Either route reaches the exact terminal revelation: **RECOVERY WILL NOT CONTINUE UNTIL VITAL RETURNS**. The party concludes that the Great Pulse is waiting for Vital. Chapter 4 completes with FRACTURES title, and Chapter 5 is unlocked toward Jherome's oldest records. Chapter 5 does not start, and protagonist/Vital identity and splitting/creation/ending revelations remain withheld.

See [YHUAN_BATTLE_SYSTEMS.md](YHUAN_BATTLE_SYSTEMS.md) for mechanics, phase timing, mobile/authority/save details, authored limitations and manual verification; [STEP_24C_FILES.md](STEP_24C_FILES.md) lists exact files. Static checks cover parser/resources/dialogue/schema/room references; no gameplay or multiplayer tests or exports were run. Current deliberate player values (25 HP, FIGHT damage 2) remain untouched.
