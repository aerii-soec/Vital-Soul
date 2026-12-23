# Chapter 1 - First Beat

Step 21B is implemented in the section below. The Step 21A sections describe Part A only; their former future-town boundary is superseded by Part B.

## Step 21A: scope and purpose

The Arrival is now the prologue of Chapter 1. Part A moves the party from ancient mystery into ordinary monster life in Veyra. The region is Lowbeat Reach, the ancient site is Pulsewake Ruins, the road is Hearthbeat Road and the settlement is Hearthbeat. Leynard remains a friendly local guide. No boss confrontation, random encounters, later boss arc or Chapter 2 content is introduced.

The 10-20 minute exploration/reading target is an authoring goal, not a measured runtime result. The three compact rooms contain optional inspections and conversations; players who skip them can finish faster. Pacing requires manual play once authorized.

## Flow and entry markers

ArrivalSanctum <-> PulsewakeExterior <-> HearthbeatRoad <-> HearthbeatGate

| Room ID | Scene | Named entries |
| --- | --- | --- |
| ArrivalSanctum | scenes/world/arrival_sanctum.tscn | Existing default/north_entry/south_entry, new exterior_entry |
| PulsewakeExterior | scenes/world/chapter1/pulsewake_exterior.tscn | default, ruins_entry, road_entry; inherited north_entry/south_entry retained |
| HearthbeatRoad | scenes/world/chapter1/hearthbeat_road.tscn | default, ruins_side, town_side; inherited entries retained |
| HearthbeatGate | scenes/world/chapter1/hearthbeat_gate.tscn | default, road_entry, future_entry; inherited entries retained |

The new rooms are registered in the existing arrival_world room_definitions. Existing RoomController, RoomExit, RoomEntry, RoomSpawner, transition generations, fades and persistent Players container do the work. Forward and return exits all reference valid markers. There is no exit to a nonexistent town scene; the inner-street inspection establishes the future route at the gate.

## Arrival continuation

The existing prophecy JSON and all prologue conversations are preserved. Its arrival_demo_complete flag unlocks a daylight passage in the Sanctum to the exterior. chapter_exit.gd is a small RoomExit specialization that checks the required flag before using the existing host transition transaction.

ArrivalDirector no longer treats completion as a normal permanent input lock. The former END OF VERTICAL SLICE overlay is retained only for debug builds launched explicitly with --arrival-slice-end. That flag intentionally restores the old checkpoint ending; do not use it when reviewing normal Chapter 1 progression.

## Story state

New global boolean defaults in StoryManager:

- chapter_1_started: marks entry into the post-Arrival region.
- chapter_1_title_seen: consumes the title presentation once per campaign.
- first_beat_ruins_exited: records the first exit from the ruins.
- first_beat_leynard_route_started: written by the completed exterior guide conversation.
- first_beat_pulse_lamp_seen: records an accepted roadside lamp event.
- first_beat_hearthbeat_arrived: records an accepted gate introduction.

The existing chapter integer is set to 1 on first chapter-region entry. Unused future boss/completion flags were not added.

New per-player string default:

- first_beat_first_impression: empty, nothing, voice or private.

Existing snapshot defaults supply new fields to older saves; no save-version change or separate save system is needed. Global/per-player snapshots and current_room/current_entry use existing SaveManager/world capture and restoration. Client histories continue to use stable campaign player IDs and the current saved profile association logic.

## Chapter title

ChapterDirector listens to existing world transition, story, dialogue, choice, load and world-ready signals. After host-authorized entry into one of the new rooms, it commits chapter start/exit flags and chapter_1_title_seen. It explicitly delivers the title event to currently loaded peers.

scenes/ui/chapter_title.tscn uses the shared retro theme and MobileSafeArea. CHAPTER 1 / FIRST BEAT fades in, holds for two seconds, then fades away. Every Control ignores mouse/touch; no modal input lock or focus grab is added. Saved seen state and explicit presentation RPCs prevent snapshot restoration and later joining from replaying the title. Existing startup campaign selection must finish before chapter events are scheduled.

## Pulsewake Exterior

A green outdoor palette contrasts with the ruins. A bent road passes a mossy terrace, ruined piers, repaired conduit, timber brace, trees, a traveler shelter and distant roofs. Terrain now uses the shared Veyra TileSet and saved TileMapLayers. Sprite props replace flat drawings beside unchanged StaticBody2D footprints; original terrain polygons remain hidden authoring masks. See ENVIRONMENT_POLISH.md.

Optional shared data-driven inspections:

- Old Pulse conduit: a faltering rhythm and a recent copper repair.
- Maintained waystone: names Pulsewake/Hearthbeat and shows that travelers are cared for.
- Station notice: faults, a toolbox, a potluck and a understated handwritten joke.
- Traveler shelter: kettle, blanket, kindling and a local habit of helping strangers.
- Timber brace: an ancient place with a current caretaker.

Leynard uses his existing SpriteFrames/world visual hook, discusses local roads and food, and responds naturally to 1/2/3/4 party members. All count branches converge on the same route. He trusts the people before him while remaining unsettled by the inscription.

## Hearthbeat Road and private question

A winding maintained trail crosses terrain banks, trees, a water channel, an old coupling, a road bench and shared orchard. Delivery markings and distant roofs imply regular travel. There are no filler battles.

The road Leynard interaction offers the optional memory question through ChoiceManager.start_individual for the validated interacting actor. Three authored options live in first_impression.json. An existing private ChoiceOverlay presents them only to that player. A selected answer is saved under that campaign player's ID. An answered player gets a short generic follow-up instead of being asked again. Choosing silence is a valid stored answer; cancelling by disconnect leaves it unanswered.

StoryManager applies its existing per-recipient privacy filtering to the new answer as well as arrival_echo_choice. Other clients do not receive another player's answer, including on late join. Host save data retains answers. No answer is used in shared dialogue or broadcast as a global flag. Host authority and privacy from other clients are distinct: the host necessarily holds authoritative campaign data.

## Damaged Pulse lamp

Only the host watches proximity, on a 0.25-second Timer active solely on HearthbeatRoad while the lamp has not been seen. When any currently loaded player approaches within 85 units, and startup/transition/load/dialogue/choice/battle locks permit, the existing shared DialogueManager starts pulse_lamp.json with that player as driver.

After the start is accepted, the host commits first_beat_pulse_lamp_seen and sends one transient visual event to loaded peers. The lamp flashes for about one second, then returns to its default dark state. There are no per-frame RPCs or new networking transports. The story briefly describes resonance; Leynard notices and suggests quietly asking the station. It does not explain the cause.

No hardcoded four-player barrier exists. Disconnects use the existing loaded roster and dialogue driver handoff. Late joiners receive current story/shared-dialogue state through existing managers; a flash that already ended stays dark. Event flags are consumed on accepted start, so cancellation does not repeat a major introduction. Saving remains blocked during active shared dialogue/choices by the existing SaveManager policy.

## Hearthbeat Gate

A maintained street, timber/stone workshop and house fronts, old brass infrastructure, warm lamps, stall, parcels and new paving establish a worn, welcoming settlement. Three lightweight ambient monster residents use the existing world-art hook with shared apron/worker/courier pixel-art variants:

- Nessa: soup, directions, a slow fire replacing an unreliable warmer, and Leynard's roof repair.
- Orrin: road maintenance, rain, a malfunctioning Pulse tamper and fresh paving.
- Tavi: deliveries, a stopped lift and choosing to call stairs exercise.

A local board mixes market/supper notices with station interruptions. Leynard's one-time welcome is friendly. The inner street suggests more Hearthbeat without beginning the next arc. No forced Emman/Rjay reference was added.

## Preserved systems and content pipeline

Player movement, speed, collision controller, Y-sort, interpolation, mobile controls, input gates, battle/ACT/hazards, choices, save format and direct/Internet network transports remain unchanged. Each new room inherits the current Room scene. Small scenery collision footprints leave routes/entry spaces open; final reachability and 4-player collision comfort are manual checks.

chapter_inspectable.tscn reuses DialogueNPC plus InteractionHitbox for all environment text. chapter_resident.tscn uses the existing world_art_visual; chapter_leynard.tscn points to the user's existing Leynard frames and exports the same placeholder appearance metadata. Room revision fields use native MultiplayerSynchronizer configuration. Story and world event decisions stay host-owned.

Location captions use the current hidden RoomTitle metadata/HUD. Return exits are above the bottom-left joystick area; important objects are placed away from bottom-right action buttons. No mobile/UI redesign. Optional room music/ambience stay unassigned safely through the existing AudioManager. Future audio needs: exterior wind/birds, road water/lamp flutter, settlement chatter/stall ambience. No audio generated.

## Information revealed / withheld

Revealed: Veyra has local jobs, homes, travelers and shared meals; Hearthbeat is nearby; Leynard knows and helps the region; Great Pulse equipment supports ordinary lighting/machinery but is unreliable; old equipment reacts unusually to the protagonists; the prophecy count may not match the active party.

Withheld: the protagonists' deeper identity/connection, the truth about Vital, Jherome/Nim and the ultimate Great Pulse dilemma. No major archive clue is shown.

## Step 21B handoff

The party rests at Hearthbeat's west gate with friendly Leynard. Ruins and roadside reactions give him quiet concern, not hostility. future_entry and the inner-street landmark provide the seam for the town expansion. Full town, station investigation and escalation belong to Step 21B; no boss arena or confrontation is implemented here.

## Static validation and manual work

Godot 4.7.2 editor-context parser/resource inspection: 93 scripts and 67 resources, zero final failures. Literal resource existence and Chapter 1 JSON graph/story-key checks found no missing links. Scene composition checked 89 literal $ node references with no missing nodes. Forward/return exit room IDs/entry markers and room-local interaction IDs were inspected. No automated tests, gameplay sessions, multiplayer suites, builds, exports or benchmarks were run.

The environment again reported certificate-store access, global editor-settings write denial and editor shutdown RID/ObjectDB warnings; these are separate from parser results and not a claim about runtime memory behavior.

Manual verification still needed: 1/2/3/4-player entire route, old completed Arrival saves, saves/restores in all new rooms, title once-only behavior, private answer isolation/profile restoration, cancelled/disconnected choices, lamp driver disconnect/late join, repeated transition cleanup, 4-player spawn/collision spacing, phone interaction reach/touch obscuration, actual custom sprite size/alignment, title/dialogue safe areas and 10-20 minute pacing. No gameplay PASS is claimed.

## Exact implementation manifest

Files created (script UID sidecars generated by Godot are included):

- scripts/chapter1/chapter_director.gd
- scripts/chapter1/chapter_director.gd.uid
- scripts/chapter1/chapter_exit.gd
- scripts/chapter1/chapter_exit.gd.uid
- scripts/chapter1/chapter_guide.gd
- scripts/chapter1/chapter_guide.gd.uid
- scripts/chapter1/chapter_title.gd
- scripts/chapter1/chapter_title.gd.uid
- scripts/chapter1/pulse_lamp_visual.gd
- scripts/chapter1/pulse_lamp_visual.gd.uid
- scenes/world/chapter1/chapter_inspectable.tscn
- scenes/world/chapter1/chapter_leynard.tscn
- scenes/world/chapter1/chapter_resident.tscn
- scenes/world/chapter1/hearthbeat_gate.tscn
- scenes/world/chapter1/hearthbeat_road.tscn
- scenes/world/chapter1/pulsewake_exterior.tscn
- data/dialogue/chapter1/canal.json
- data/dialogue/chapter1/conduit.json
- data/dialogue/chapter1/courier.json
- data/dialogue/chapter1/first_impression.json
- data/dialogue/chapter1/food_stall.json
- data/dialogue/chapter1/future_path.json
- data/dialogue/chapter1/gate_arrival.json
- data/dialogue/chapter1/gate_guide.json
- data/dialogue/chapter1/lamp_inspect.json
- data/dialogue/chapter1/leynard_exterior.json
- data/dialogue/chapter1/notice.json
- data/dialogue/chapter1/orchard.json
- data/dialogue/chapter1/pulse_lamp.json
- data/dialogue/chapter1/repairs.json
- data/dialogue/chapter1/road_guide.json
- data/dialogue/chapter1/road_marker.json
- data/dialogue/chapter1/town_notice.json
- data/dialogue/chapter1/travelers.json
- data/dialogue/chapter1/waystone.json
- data/dialogue/chapter1/worker.json
- scenes/ui/chapter_title.tscn
- docs/CHAPTER_1_FIRST_BEAT.md

Existing files modified in Step 21A:

- autoload/story_manager.gd
- scripts/arrival/arrival_director.gd
- scenes/world/arrival_world.tscn
- scenes/world/arrival_sanctum.tscn

Earlier stability/UI changes and custom art/audio were preserved. Godot validation may also refresh generated .godot caches. No new autoload or manual editor wiring is required.

## Step 21B: Hearthbeat and Leynard

This Step 21B section records the original Leynard milestone. Step 21C now extends it through Wilson and the Rjay lead, documented below. Rjay?s full arc, Chapter 2, major recognition and origin reveals remain outside the current scope.

Flow: **West Gate <-> Square <-> Market <-> Regulator Yard -> pre-battle cinematic -> Leynard battle -> post-battle cinematic -> Find Wilson**. The existing InnerStreet interaction at (556,159) becomes a RoomExit into the Square; its old inspection child structure, interaction ID and replication path are retained. All established room IDs, exits and coordinates remain valid.

| Room ID | Scene | New entries |
| --- | --- | --- |
| HearthbeatSquare | scenes/world/chapter1/hearthbeat_square.tscn | default, gate_entry, market_entry |
| HearthbeatMarket | scenes/world/chapter1/hearthbeat_market.tscn | default, square_entry, regulator_entry |
| HearthbeatRegulator | scenes/world/chapter1/hearthbeat_regulator.tscn | default, market_entry |

The existing room_definitions/RoomSpawner/RoomEntry/party-transition machinery registers these three scenes. Each room uses the existing room bounds, 1x v3 native prop/resident exports, 16px v2 tiles, nearest filtering and the retro UI. Square has a fountain/meeting point, benches, houses, lamps, notice board, Iona, Orrin and Leynard. Market has two stalls, Pella, Mara, Rook, delivery crates and a shared table. Regulator Yard has a service house, ancient housing/control glow, two lamps, maintenance notice, three reacting residents and Leynard. Three native TileMap art scenes contain 1018 cells each; the existing six art scenes were not rebaked. No environment textures or custom character art were redrawn/resized in this step.

Adults retain 54/58/62px bodies and inherited one-pixel idle animation. The player remains a 39-43px child body in 64x64 frames. World Leynard retains his current custom SpriteFrames (including the existing two-frame idle), 2x world scale and large identity. Battle uses that same resource at native 1x with an integer -8px vertical offset to fit the existing 48px enemy presentation; no enlarged UI footer or overflowing controls are introduced.

### Ordinary town life

Square/Market shared introductions occur once when accepted; optional residents and inspections establish routines, repairs and Leynard's habit of helping before being asked. The shared-table dialogue offers accept, ask ingredients or politely refuse. Accept sets only leynard_food_shared; no inventory, hunger, stat buff or major route branch is added. Food refers to an ordinary moment of connection, never body-based humiliation.

### Regulator confrontation cinematic

LeynardArc polls proximity at 0.25 seconds only on the host, and also accepts the existing host-validated regulator interaction. One loaded player approaching within 78px is enough; no four-player barrier is required. The host attempts a safe campaign save before immediately reserving sequence/input/checkpoint ownership.

The reusable CutsceneDirector runs the short dictionaries in leynard_sequences.gd:

1. Duck ambience, stage existing players and frame the regulator with a small integer camera shift.
2. Let the hum/glow rise, flash both lamps and pause before speech. Null Pulse audio remains safe.
3. Leynard moves to CheckDevice and examines the housing; residents voice brief alarm.
4. Mara, Pella and Rook step to safe markers. The camera returns to its standard 1x composition.
5. Leynard connects ruins/lamp/regulator events and admits responsibility/fear rather than malice. A four-player line is conditional; all other counts remain supported.
6. Existing ChoiceManager majority vote offers innocence, shared fear, asking for help or demanding passage. Existing tie/revote/disconnect handling remains in charge.
7. His reply acknowledges the party did not intend the reaction. He moves into Challenge, pauses, gives a quiet apology, then the existing fade leads into the existing battle controller.

Movement and interaction are blocked throughout on both client controls and host simulation. A room epoch/serial/event cursor protects against stale or repeated events. Critical dialogue cannot be cancelled as a skip. See [CUTSCENES.md](CUTSCENES.md) for APIs, input/menu behavior and late-join snapshots.

| Marker | Position | Purpose |
| --- | --- | --- |
| CheckDevice | 344,165 | Leynard inspects the regulator |
| Challenge | 320,185 | Leynard stands between party and device/service road |
| Rest | 301,185 | tired/yielded post-battle position |
| MaraSafe | 488,224 | worker retreats |
| PellaSafe | 194,229 | vendor retreats |
| RookSafe | 560,226 | delivery worker retreats |
| Party0..Party3 | x 261/297/333/369, y 228 | up to four existing players, facing up |

Markers and actors remain within the unchanged room bounds. Final staging leaves character bodies above the regular dialogue box at 640x360. Missing custom directional/walk poses use existing idle art and simple movement/flip; no custom Leynard artwork is generated. Named positions are presentation staging, not new saved player identities or spawn duplication.

### Leynard battle

`data/enemies/leynard.tres` uses existing BattleEnemyDefinition, BattleActDefinition and BattleActCombinationDefinition. BattleAttackDefinition is a small data resource feeding the existing BattleAttackPatterns.Timeline, not another attack system. Enemy initial health is now 16 + 6 per extra starting player; 3 player HP and the existing item/DEFEND rules stay unchanged. Leynard grants 0.9 seconds of hit grace. These early-boss values remain authoring defaults, not runtime-tested balance.

| ACT | Effect |
| --- | --- |
| Ask Why | asked=true; worried; later response admits the fear beneath his guard |
| Share Food | meaningful=true; conflicted; references the earlier meal when shared_food is true, otherwise offers another ordinary afternoon |
| Remind Him | meaningful=true; conflicted; peaceful Dummy memory rewards restraint; victory makes him cautious without blocking resolution |
| Trust | requires asked and meaningful; trusted=true, reconsidering, spareable |
| Spare | requires trusted; friendly/peaceful; Leynard steps aside |

Solo route: Ask Why -> Share Food OR Remind Him -> Trust -> Spare. The optional earlier food choice and peaceful Dummy result are not prerequisites. Optional same-turn combinations are Ask Why + Trust, Share Food + Remind Him, and two Trust actions. Combinations grant reconsidering/spareable state, then an explicit Spare completes peace; none is required in solo play.

FIGHT now permits lethal defeat: zero HP produces killed after the one-time final phase and restrained fade. Peaceful ACT/Spare leaves Leynard alive. Legacy victory saves retain their original living completion; see the boss upgrade notes below.

| Attack | Warning / motion | Phase length |
| --- | --- | --- |
| Plate Drop | 9 separated-column drops; 0.5s interval; 0.9s warning; 76px/s base speed | 6.5s |
| Rolling Servings | 6 alternating trays; 0.75s interval; 0.95s warning; 94px/s base speed | 7.5s |
| Table Rush | 3 rotating-lane passes; 2.5s interval; 1.2s warning; 98px/s base speed | 9.5s |

Seed and spawn lanes are generated once by the existing Timeline. Host and renderer reconstruct from identical pattern ID, seed and params; host elapsed time comes through the current SoulState transport. Host circle/rectangle overlap owns hits; warning records are non-damaging. Only existing Soul positions/timing are synchronized, never every hazard position. Table/tray rendering is clipped to the arena. Legacy Dummy falling/horizontal/expanding behavior stays on its original code paths. Presentation text, enemy resource path and optional integer sprite placement now work with enemy definitions other than Dummy. Audio uses existing AudioManager with two nullable pulse_hum/pulse_warning slots; no audio is generated.

### Post-battle and Wilson handoff

The existing host Continue button dismisses battle END. Its checkpoint guard remains active so this does not release exploration before the shorter post-cinematic. Living Leynard moves to Rest and catches his breath. Killed Leynard is absent; Mara acknowledges his death and provides the Wilson lead. The glow settles. On the living route, Mara confirms the regulator/feed and market are safe, and Leynard names Wilson as the technical lead. On the killed route, Mara supplies that lead. The final dialogue directs the party to find Wilson, then atomically commits post_battle_seen and wilson_route_unlocked, restores control and requests the existing autosave.

The east service-road sign now becomes the gated RoomExit to Pulseworks Lane in Step 21C. Its existing ID, art child and replication path are retained.

### Shared story schema and replay safety

New global booleans: hearthbeat_square_seen, hearthbeat_market_seen, leynard_food_shared, hearthbeat_regulator_event_seen, leynard_confrontation_seen, leynard_boss_complete, leynard_post_battle_seen, wilson_route_unlocked. New strings: leynard_confrontation_response and leynard_boss_outcome (peaceful/killed, with legacy victory preserved). Existing first_beat_leynard_route_started is reused. There are no new per-player flags or save schemas.

SaveManager forbids campaign save/load while the sequence/checkpoint guard is active, including the battle-to-post handoff. The existing autosave retries after the safe end. No exact mid-cinematic playhead is stored. The attempted pre-incident save uses current filesystem error reporting; it is not guaranteed if writing the save fails. Save/load before the incident can trigger it normally. After the boss/post flags commit, load does not replay incident, confrontation or boss. Regulator room presentation reconstructs settled NPC poses and glow from the flags. An externally supplied completed-boss/incomplete-post snapshot resumes only the post-cinematic. Defeat/cancel does not set completion; approaching/interacting again gives a short retry staging instead of replaying the full confrontation.

Late peers use existing authoritative story snapshots, room spawning and saved room state. The director adds current cinematic lock/pose/tween/camera/effect snapshots; current shared dialogue remains with DialogueManager. Party-vote newcomers spectate without joining the electorate, and private choices remain hidden. Joining an already active battle retains the existing spectator policy. Non-host disconnects do not create a sequence-wide wait barrier; host loss uses existing teardown. New director callbacks and ArrivalDirector teardown callbacks guard detached nodes before touching MultiplayerAPI. No host migration or network backend change is made.

### Pacing and validation

20-30 minutes total, 1-3 minutes pre-battle and 1-2 minutes post-battle remain **authoring targets**, not measured results. Reading, optional inspections and command deliberation affect duration; skipping flavor or choosing commands quickly can finish sooner. No padding timers were added to force those targets.

Static checks inspect GDScript parsing, scene/resource loads, SpriteFrames, TileSets, positive collision dimensions, the three native art scenes, dialogue graph links/writes, ACT/combination references, attack parameter resources, story schema, actor/marker paths and destination entries. Final counts are recorded in the completion report. No gameplay session, automated test, multiplayer process suite, Android build, export or benchmark was run.

Manual review still needed: walk the complete forward/backward room route; inspect new art density and 640x360 staging; try all four character slots and 1-4 participants; verify joystick/keyboard input and prompts stay blocked in cinematics but dialogue/votes/dodge stay usable; check pause/Back/return to menu; disconnect a voter/actor participant; join during movement/dialogue/vote/battle/post; complete peaceful and FIGHT routes, defeat/retry, and load before/after the boss. Verify touch controls return, no players duplicate, completed scenes do not replay, attack warnings/hits/i-frames agree and tuning/pacing remain easy.

Step 21C now implements Wilson?s workshop, technical arc and boss below; Rjay?s full arc, later integration and Chapter 2 remain deferred.

### Exact authored file inventory for Step 21B

Created:

- `scripts/battle/battle_attack_definition.gd`
- `scripts/cutscenes/cutscene_director.gd`
- `scripts/chapter1/leynard_arc.gd`
- `scripts/chapter1/leynard_sequences.gd`
- `scripts/chapter1/pulse_regulator_visual.gd`
- `scripts/chapter1/hearthbeat_room.gd`
- `scripts/chapter1/regulator_interactable.gd`
- `data/enemies/leynard.tres`
- `scenes/world/chapter1/hearthbeat_square.tscn`
- `scenes/world/chapter1/hearthbeat_market.tscn`
- `scenes/world/chapter1/hearthbeat_regulator.tscn`
- `scenes/art/environments/hearthbeat_square_tiles.tscn`
- `scenes/art/environments/hearthbeat_market_tiles.tscn`
- `scenes/art/environments/hearthbeat_regulator_tiles.tscn`
- `data/dialogue/chapter1/square_arrival.json`
- `data/dialogue/chapter1/market_arrival.json`
- `data/dialogue/chapter1/square_resident.json`
- `data/dialogue/chapter1/square_worker.json`
- `data/dialogue/chapter1/square_board.json`
- `data/dialogue/chapter1/square_guide.json`
- `data/dialogue/chapter1/market_vendor.json`
- `data/dialogue/chapter1/market_delivery.json`
- `data/dialogue/chapter1/market_worker.json`
- `data/dialogue/chapter1/market_sign.json`
- `data/dialogue/chapter1/shared_food.json`
- `data/dialogue/chapter1/regulator_notice.json`
- `data/dialogue/chapter1/regulator_keeper.json`
- `data/dialogue/chapter1/regulator_reaction.json`
- `data/dialogue/chapter1/leynard_pattern.json`
- `data/dialogue/chapter1/leynard_decision.json`
- `data/dialogue/chapter1/leynard_apology.json`
- `data/dialogue/chapter1/leynard_retry.json`
- `data/dialogue/chapter1/leynard_after_battle.json`
- `data/dialogue/chapter1/wilson_lead.json`
- `data/dialogue/chapter1/wilson_workshop_sign.json`
- `data/dialogue/chapter1/regulator_followup.json`
- `data/dialogue/chapter1/town_leynard.json`
- `docs/CUTSCENES.md`

Modified:

- `autoload/audio_manager.gd`
- `autoload/choice_manager.gd`
- `autoload/dialogue_manager.gd`
- `autoload/save_manager.gd`
- `autoload/story_manager.gd`
- `scripts/audio/audio_library.gd`
- `scripts/arrival/arrival_director.gd`
- `scripts/battle/battle_act_definition.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_model.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/enemy_definition.gd`
- `scripts/battle/enemy_presentation.gd`
- `scripts/main.gd`
- `scripts/network/network_player_input.gd`
- `scripts/network/network_world.gd`
- `scripts/player/local_player_input.gd`
- `scripts/ui/mobile_runtime.gd`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter1/hearthbeat_gate.tscn`
- `tools/art/bake_environment_tiles.gd`
- `data/dialogue/chapter1/future_path.json`
- `docs/CHAPTER_1_FIRST_BEAT.md`

Godot generated companion UID files for the seven new scripts and refreshed local editor/import caches. Those are metadata, not additional gameplay systems. The pre-existing custom Leynard idle resource is reused and not authored by this pass.

Final static inspection (Godot 4.7.2 editor context): **92 GDScript files, 177 scene/resource files, 107 SpriteFrames resources, 7241 valid native TileMap cells, 69 positive collision shapes**. Chapter dialogue parser: **42 graph files / 212 beats**, excluding the existing first-impression choice-format file; Leynard resources: **5 ACTs / 3 combinations / 3 attacks**, with no invalid references or schema writes. Serialized composition inspection: **416 composed nodes, 7 forward/backward exit links, 12 unique room registrations, 567 existing literal resource paths**, with no missing actor/marker/parent/replication/entry paths. Native art scenes were instantiated off-tree only; gameplay actors/worlds were not instantiated for verification. The editor reported environment/settings-write and shutdown cleanup warnings; no project parser/resource failures remain.

### Boss hazard size and gradual speed tuning

BattleEnemyDefinition now exposes Attack Tuning defaults shared by Leynard and newly authored boss resources: attack_size_multiplier=1.35, attack_speed_growth_per_turn=0.03, attack_speed_multiplier_cap=1.35. Size is enlarged once; speed grows linearly relative to each pattern's base speed: turn 1 = 100%, turn 2 = 103%, turn 5 = 112%, reaching the 135% cap on turn 13. A new battle restarts the turn multiplier.

Leynard's effective sizes are plate radius 8.1 (previously 6), trays 27x10.8 (previously 20x8), and tables 108x37.8 (previously 80x28). His base pattern speeds remain 64/80/72; the shared host helper applies the turn multiplier before sending the normal attack packet. These values drive both authoritative collision and client rendering. Landing-column and lane warnings use the enlarged dimensions; warning time, spawn intervals/counts, phase duration, damage and i-frames are unchanged. Table Rush still leaves two lane centers clear. The developmental Dummy explicitly opts out with size 1 and growth 0. Future bosses can override all three fields in their enemy resource; no future boss content was created.

This follow-up modifies enemy_definition.gd, battle_controller.gd, battle_attack_patterns.gd, data/enemies/dummy.tres and this document. Static parser/resource checks only; gameplay difficulty needs manual review.


## Leynard boss upgrade: difficulty and permanent outcomes

This pass supersedes the original nonlethal FIGHT design above. Custom Leynard PNG/SpriteFrames and his assigned battle BGM are unchanged.

- HP: 16 solo, +6 per extra participant (22/28/34). Player damage remains 1 per hit, 3 HP, with 0.9s hit grace and existing DEFEND/bandage. Difficulty comes from staggered hazards rather than higher damage or long repetitions. Mobile fairness still requires manual play tuning.
- Phase 1: above 60% HP. Plate Drop has 9 drops, Rolling Servings 6 alternating trays, Table Rush 3 opposing passes across rotating lanes. Duration 6.5/7.5/9.5s. Drops rotate among separated columns; serving lanes rotate at y=20/56/92 rather than random repeats.
- Phase 2: at/below 60%. 12 drops, 9 trays, 4 table passes, modest speed increases; 7/8.5/10s. Size multiplier 1.35, per-turn speed growth 2.5%, capped at 1.2. Lane heights leave escape corridors. Warnings remain 0.85?1.2s and are non-damaging.
- At/below 25%, Last Serving queues once after the whole action batch. Battle-only pending/triggered flags reset on initialize; they are never campaign variables. The host gives a 1.8s introduction before DODGE. If the triggering batch already reached zero HP, lethal completion is deferred until this attack ends, without restoring HP. Party defeat still takes precedence. A completed peaceful resolution skips it.
- Last Serving lasts 18s: plates at 0s, trays at 3.5s, two warned table passes at 8.5s, final plate burst at 13.5s. At 3?4 participants only one extra plate per plate section is added; no per-player hazard multiplication. Parameters, seed and synchronized elapsed time drive existing Timeline instances for both rendering and host hit detection. No projectile-position RPCs.
- FIGHT zero HP on a lethal definition yields killed; peaceful ACT/Spare still yields peaceful. Battle adds a 1.8s DEATH phase with quiet reaction and sprite fade, then the existing END/Continue. No new KILL button. Spare guidance is explicit once spareable.
- Host Controller commits configured outcome_story_key and completion_story_key through StoryManager before battle_finished. Leynard uses leynard_boss_outcome / leynard_boss_complete. Existing ArrivalDirector commits Dummy's corresponding keys and now accepts killed. No new campaign schema or manager.
- EnemyWorldPresence children on both Leynard base scenes and Arrival Dummy reconstruct absence from killed. They hide the root, disable interactions, remove collision layers/masks and disable all descendant collision shapes. Nodes remain present solely to preserve stable network/cutscene paths; no living prompt or invisible blocker remains. The component responds to the existing story snapshot signal on every peer, including room entry, save restore, campaign reset and late join. Snapshot values are restored rather than cached in NPCs.
- Killed Leynard skips post-battle actor movement/facing. Mara acknowledges the loss, supplies Wilson's location, sends word, and unlocks the same service route. Regulator/sign followups contain no dead speaker. Pella, Rook, Mara and a square worker have distinct death reactions. Peaceful/legacy victory retain the living handoff and Leynard NPCs.
- Save compatibility is conservative: an older victory is NOT interpreted as killed, because the original encounter explicitly left Leynard alive. It stays completed and alive without rewriting save versions. Existing saves lacking outcome keys get existing StoryManager defaults. New killed values are ordinary strings in the existing versioned campaign snapshot and remain shared across transitions/load/late join.

### Future enemy/boss configuration

Use BattleEnemyDefinition.lethal_fight=true for lethal FIGHT outcomes; leave false for nonlethal victory. Register a string outcome key and boolean completion key in StoryManager.GLOBAL_DEFAULTS, then assign the resource's outcome_story_key / completion_story_key. Add an EnemyWorldPresence child to each living Interactable scene with the same outcome_story_key. Its default removed_outcomes=[killed] allows peaceful and nonlethal victory to remain. BattleEncounter.enemy_definition optionally selects that resource; scripted encounters can assign Controller.enemy before begin as Leynard already does. Controller refuses a new encounter with a persisted killed result. Future stories branch on the outcome key and provide an alternate handoff when a living guide is unavailable. No future named boss fights were added.

Optional aggressive_attacks / aggressive_threshold and final_attack / final_attack_threshold allow future bosses to reuse HP phases and one-time final handling. Composite Last Serving uses existing Timeline primitives; other bosses can supply existing patterns without copying a battle engine.

### Files in this pass

Created:
- scripts/battle/enemy_world_presence.gd (Godot generated matching .uid)
- data/dialogue/arrival/dummy_spared.json

Modified:
- scripts/battle/enemy_definition.gd
- scripts/battle/battle_model.gd
- scripts/battle/battle_controller.gd
- scripts/battle/battle_attack_definition.gd
- scripts/battle/battle_attack_patterns.gd
- scripts/battle/battle_encounter.gd
- scripts/battle/enemy_presentation.gd
- scripts/battle/battle_view.gd
- scripts/battle/battle_ui.gd
- scripts/arrival/arrival_director.gd
- scripts/arrival/arrival_dummy.gd
- scripts/chapter1/leynard_arc.gd
- scripts/chapter1/leynard_sequences.gd
- scripts/chapter1/hearthbeat_room.gd
- data/enemies/leynard.tres
- data/enemies/dummy.tres
- scenes/npc/leynard.tscn
- scenes/npc/arrival_dummy.tscn
- scenes/world/chapter1/chapter_leynard.tscn
- data/dialogue/chapter1/leynard_after_battle.json
- data/dialogue/chapter1/wilson_lead.json
- data/dialogue/chapter1/regulator_followup.json
- data/dialogue/chapter1/wilson_workshop_sign.json
- data/dialogue/chapter1/market_vendor.json
- data/dialogue/chapter1/market_delivery.json
- data/dialogue/chapter1/regulator_keeper.json
- data/dialogue/chapter1/square_worker.json
- docs/CHAPTER_1_FIRST_BEAT.md

Static-only validation: parser/resource inspection, dialogue graph/schema checks, resource phase/attack metadata, saved outcome compatibility and serialized presence/cutscene references. No battle model simulation, gameplay sessions, automated gameplay tests, multiplayer suites, Android builds or exports. Manual checks still needed: solo and 4-player touch dodge fairness, phase thresholds and burst-crossing zero, peaceful Spare, party defeat during the final phase, death fade, both Wilson handoffs, killed actor absence after backtracking/reload and late join, and legacy living victory saves. That boss-upgrade milestone stopped before Step 21C; the subsequent Step 21C implementation is documented below.


Final static results for this pass: 93 scripts and 177 scenes/resources loaded with zero project parser/resource failures; 107 SpriteFrames resources, 7241 native TileMap cells and 69 collision shapes remained valid. Chapter dialogue inspection covered 42 graphs / 228 beats, plus the new Dummy followup graph. Leynard metadata validated 3 normal + 3 aggressive + 1 final attack, 5 ACTs, 3 ACT combinations and existing story schema keys. All 8 placed Leynard actors inherit one of the two presence-enabled base scenes. Literal resource references resolved. Save compatibility was inspected through StoryManager snapshot restoration and SaveManager outcome/autosave hooks; save/load gameplay was not executed. The restricted editor environment still reports editor-settings write/certificate/shutdown warnings; these are separate from project validation results.


## Step 21C ? Wilson route, Pulse infrastructure and boss

Flow: HearthbeatRegulator <-> PulseworksLane <-> MaintenanceJunction <-> WilsonWorkshop <-> WilsonBasement. Four rooms are registered in the existing ArrivalWorld (16 total registrations). Players/session/story remain in the persistent world; RoomTransitions retains the party and named entries. Every major pre-confrontation area has a puzzle. The Hearthbeat service sign is now a real gate requiring the existing wilson_route_unlocked flag, which is supplied by living Leynard or Mara on the killed route. Leynard is never revived.

### Puzzles and exploration

1. Pulseworks Lane: three relay directions route a source through visible conduit bends. OFF disconnects, SOUTH/EAST follow marked branches. A=EAST, B=SOUTH, C=EAST powers the exit. Colored lines show connected segments; harmless wrong routes remain idle. Optional notes describe the diagram. Completion gives ROUTE ACCEPTED / RESONANCE OFFSET DETECTED without an identity reveal.
2. Maintenance Junction: four labeled indicators send reference sequences of 3/4/5 signals. A C B; D A C B; B D A C B. Replay uses readable 0.75s lights and 0.35s gaps. Input waits until replay completes. Wrong input replays the current round, retaining earlier rounds. Optional manual records the sequences: this is calibration, not a pressure-memory contest.
3. Wilson Workshop: Frequency, Amplitude and Phase dials wrap 0?4; gauges show 2F+P / 2A / 2P+F against 6/4/6. Bars and target marks update immediately. Reset is safe; optional notes supply a recovery solution. Completion reports variable source count, multiple signatures and an unexpected relationship. Lower access also requires Wilson?s completed introduction/scan, so meeting him cannot be accidentally skipped.

PulsePuzzleDefinition/Controller/Control use normal world interaction validation and existing StoryManager/save snapshots. Host serializes writes; clients display resulting state. No simultaneous holding, participant-count requirement, player-owned lock or consumable exists. One player can operate every panel. Disconnect cannot strand a puzzle. Completed flags latch access across backtracking/load; incomplete settings and accepted signal rounds persist. Replay/Reset recover local panels without restarting the campaign. See docs/PULSE_PUZZLES.md for component wiring and recovery details.

The new native TileMap scenes reuse the current polished 16px tileset/surfaces. Existing maps/PNGs, player scale, camera, renderer, touch UI and y-sort architecture are preserved. Workshop props are arranged as organized crates/repair bench/controls; the basement has separate backups, conduits and scattered parts. Optional tool-rack, calibration, backup and diagnostic notes establish Wilson?s methodical personality. Wilson currently uses an existing adult worker texture through his own replaceable SpriteFrames resource in art/characters/monsters/wilson; no final character art or audio was generated.

### Wilson introduction and containment

The workshop meeting begins after calibration via proximity or Interact. CutsceneDirector stages the active party, Wilson asks for one voice at a time, and an independent scan reports ACTIVE SOURCES 1?4 through existing player_count conditions. PATTERN UNSTABLE / RELATION OVERLAPPING / CLASSIFICATION UNKNOWN / CALIBRATION ERROR with a valid reference makes him curious, confused and then anxious. A killed-Leynard introduction acknowledges Mara?s report without reviving Leynard or mocking Wilson.

The basement recheck uses an independent reference supply. Wilson attempts limited containment; the terminal rejects his shutdown model. A synchronized world-space field and terminal warning effects use the existing cutscene effect steps. He asks the party to dodge the warning channels while he stabilizes the loop. The confrontation, battle handoff and post-result sequence use the existing CutsceneDirector checkpoint guard, world input locks, fades and autosave retry. Defeat/cancel does not mark completion; a short retry exists and transient field effects are cleared. Party staging is outside the auto-trigger radius to avoid a repeat fight immediately after Continue.

### ACT and outcomes

Solo peaceful sequence: Explain, Wait and Ask Device (any order across turns), then Reassure, then Spare. Explain is an idempotent boolean admission rather than spam progress. Wait provides space; Ask Device lets Wilson discover a contradiction in his own model. Reassure requires explained/device/waited, makes him spareable; Spare requires calm and makes him friendly. Existing ACT UI explicitly points to Spare. Multiplayer can share these tasks; no combination is mandatory. Four authored combinations: Wait+Device; Reassure+Wait; Device+Explain; three simultaneous Explains. Overlapping voices change the mood/text to overwhelmed but erase no progress and permanently punish nobody.

Enemy definition: 20 HP solo, +6 per extra participant; existing 3-HP Souls, damage=1, item and DEFEND rules retained. Wilson hit grace is 1.0s. FIGHT uses the generic lethal_fight property and commits wilson_boss_outcome=killed / wilson_boss_complete=true. ACT/Spare yields peaceful. Generic DEATH presentation handles a quiet reaction/fade; no new KILL command or outcome manager.

Both workshop and basement Wilson instances inherit EnemyWorldPresence with wilson_boss_outcome. Killed removes living visuals, interactions, collision layers/masks and shapes while retaining inert node paths for replication/cinematic safety. StoryManager?s host snapshot owns the shared result; existing SaveManager captures it and restores it before rooms. Late joiners derive the same absence from that snapshot. No per-player death state or new save version. Older saves receive new flag defaults; existing Leynard victory values still mean his historical living completion.

### Four normal attacks, random choice and HP phases

Exactly four normal choices exist, with four matching stronger variants:

| Pattern | Normal | At/below 60% HP |
| --- | --- | --- |
| Scanline | 3 warned horizontal/vertical scanning beams with readable gaps, 11s | 4 sweeps, 12s; modest traversal increase |
| Calibration Grid | 3x3 cells, 4 marked cells, 4 waves, 10.5s | 5 marked cells, 5 waves, 12s |
| Loose Components | 12 warned modules falling and bouncing once on deterministic trajectories, 10.5s | 16 modules, modest speed increase, 12s |
| Diagnostic Sweep | 4 host-locked target pulses, 10s | 5 pulses, 12s |

EnemyDefinition.randomize_attacks selects one normal pattern on the host using the existing battle/turn seed, excluding previous_attack_id when alternatives exist. It does not use an authored repeating order or client RNG. previous_attack_id resets at battle begin and is compared by pattern ID across the HP variant switch. Final attacks interrupt selection without overwriting the last normal pattern.

Existing BattleAttackPatterns.Timeline reconstructs all hazards from seed, parameters and synchronized elapsed time. Warnings are non-damaging. Scan gaps are 76px horizontal / 42px vertical; grid cells remain large and retain a central refuge. Modules use an analytic one-bounce trajectory, not physics bodies. Target locks use a rotating roster of living BattleParticipants/Soul peer identities, skipping fallen/disconnected members. One reliable attack snapshot per lock records that Soul?s current position; the warning remains fixed before the pulse lands. Arena updates changed target parameters for the same attack ID without resetting elapsed time. No projectile positions are networked. Counts do not multiply with party size.

### Full System Diagnostic

At/below 25% HP, the existing pending/triggered battle-only flags queue Wilson?s final once after the action batch. Peaceful completion can skip it. Burst damage to zero cannot bypass the queued phase; HP is not restored, and party defeat still wins. Wilson announces that his model is failing before running the combined system.

The final lasts 22s: scanlines at 0s; grid at 5s; component failure at 8s; targeted markers at 14/15.8/17.6s; a final gapped sweep at 19.5s. Grid/module overlap is bounded; targeting and the closing sweep have separate damage windows. Each warning remains readable and pulses retain escape space. This reuses the generic one-time phase/death architecture already used by Leynard; no Wilson-specific skip-protection implementation or per-frame hazard RPCs exists.

### Discovery and Rjay handoff

After peaceful resolution Wilson interprets partial readings, apologizes and points toward the Legacy Resonance Observatory. After killed resolution there is silence and no living Wilson dialogue; the retained emergency terminal supplies the same partial analysis and service map. Both branches commit wilson_post_battle_seen and rjay_route_unlocked and request autosave only after a safe cinematic finish. A completed boss/incomplete-post save resumes only the post sequence, not the fight. Spared Wilson remains available for followup conversation.

Revealed: signatures overlap, their readings are non-independent, origin trace is incomplete, an older relay responded, and a recent observatory access record names Rjay. Withheld: identity recognition, original unified being, split cause, creator/helper identities, the Great Pulse requirement and final merge dilemma. No central identity name is displayed. The observatory map is an inspectable story hook, not a transition into a nonexistent room. Step 21D supplies that route/site and Rjay?s full arc; Chapter 2 is not started.

### Validation and pacing limits

Only static parser/resource/data and serialized scene-reference checks were performed. No gameplay sessions, battle simulations, automated tests, multiplayer suites, Android builds, exports or benchmarks. The 30?45 minute pacing target and medium-boss/touch fairness are authoring goals, not measured results. Reference notes intentionally help stuck players rather than pad time. Manual checks remain: both Leynard outcomes into this route; solo and 1?4 simultaneous puzzle operation; replay/reset and disconnect during signals; partial/completed puzzle saves and late join; introduction count variants; all four randomized attacks and HP variants; target locks across all living Souls; one-time final including a lethal burst; ACT completion solo/co-op; both Wilson outcomes; persistent absence across load/backtracking/late join; and both Rjay map handoffs. Do not proceed to Step 21D automatically.

### Files created in Step 21C

- art/characters/monsters/wilson/README.md
- art/characters/monsters/wilson/wilson_sprite_frames.tres
- data/dialogue/chapter1/maintenance_junction_notes.json
- data/dialogue/chapter1/pulseworks_lane_notes.json
- data/dialogue/chapter1/rjay_route_hook.json
- data/dialogue/chapter1/wilson_after_battle.json
- data/dialogue/chapter1/wilson_basement_notes.json
- data/dialogue/chapter1/wilson_battle_intro.json
- data/dialogue/chapter1/wilson_containment.json
- data/dialogue/chapter1/wilson_discovery.json
- data/dialogue/chapter1/wilson_followup.json
- data/dialogue/chapter1/wilson_introduction.json
- data/dialogue/chapter1/wilson_preparation.json
- data/dialogue/chapter1/wilson_recheck.json
- data/dialogue/chapter1/wilson_retry.json
- data/dialogue/chapter1/wilson_route_arrival.json
- data/dialogue/chapter1/wilson_scan.json
- data/dialogue/chapter1/wilson_terminal.json
- data/dialogue/chapter1/wilson_workshop_notes.json
- data/enemies/wilson.tres
- data/puzzles/wilson/calibration.tres
- data/puzzles/wilson/routing.tres
- data/puzzles/wilson/signal.tres
- docs/PULSE_PUZZLES.md
- scenes/art/environments/maintenance_junction_tiles.tscn
- scenes/art/environments/pulseworks_lane_tiles.tscn
- scenes/art/environments/wilson_basement_tiles.tscn
- scenes/art/environments/wilson_workshop_tiles.tscn
- scenes/world/chapter1/maintenance_junction.tscn
- scenes/world/chapter1/pulse_puzzle_control.tscn
- scenes/world/chapter1/pulseworks_lane.tscn
- scenes/world/chapter1/wilson.tscn
- scenes/world/chapter1/wilson_basement.tscn
- scenes/world/chapter1/wilson_workshop.tscn
- scripts/chapter1/pulse_puzzle_control.gd
- scripts/chapter1/pulse_puzzle_controller.gd
- scripts/chapter1/pulse_puzzle_definition.gd
- scripts/chapter1/route_exit.gd
- scripts/chapter1/wilson_arc.gd
- scripts/chapter1/wilson_interactable.gd
- scripts/chapter1/wilson_sequences.gd

Godot also generated matching .gd.uid metadata for the seven new scripts. Editor/import caches are generated artifacts, not authored content.

### Files modified in Step 21C

- autoload/story_manager.gd
- docs/CHAPTER_1_FIRST_BEAT.md
- scenes/world/arrival_world.tscn
- scenes/world/chapter1/hearthbeat_regulator.tscn
- scripts/battle/battle_arena.gd
- scripts/battle/battle_attack_definition.gd
- scripts/battle/battle_attack_patterns.gd
- scripts/battle/battle_controller.gd
- scripts/battle/enemy_definition.gd
- scripts/chapter1/pulse_regulator_visual.gd


Final Step 21C static results: **100 scripts / 192 scene-resource files / 108 SpriteFrames / 70 positive collision shapes**, zero project parser/resource failures. Dialogue validation: **59 chapter graphs / 330 beats**; Wilson **5 ACTs / 4 combinations / 4 normal attacks / 4 variants / 1 final (22s)**; all three puzzle resources and existing/new StoryManager keys valid. The four new native floor scenes contain **2989 valid tile cells** in addition to the previously validated 7241. Serialized composition checked **16 registered rooms, 9 exit links and 37 interactables** around this route with no missing destination entries, duplicate interaction IDs or replication paths. Both Wilson instances inherit the saved death condition; cinematic markers/effect paths and host RNG/target/final guards are present. No prohibited identity reveals were found in Wilson dialogue. Restricted-editor certificate/settings-write/shutdown warnings remain separate from the project validation results. No gameplay, save/load execution, multiplayer processes, automated tests, Android builds, exports or benchmarks were run.


## Revised Step 21D ? Rjay and the Legacy Soul Relay

The Wilson observatory map becomes a real gated exit requiring rjay_route_unlocked. Route: WilsonBasement <-> RelayApproach <-> ConduitGallery <-> SyncCourt <-> LegacySoulRelay. Four new registered rooms bring the world to 20 registrations. The new room/actor/resources have independent identities; inherited scene/resource UIDs and a copied actor-script override were removed so they cannot resolve to Wilson scenes. Current Wilson/Leynard assets, manually tuned enemy resources, saves and local networking are retained.

### Three pre-Rjay puzzles

- Relay Approach: current calibration component, target 6/4/6, coupled Frequency/Phase and independent Amplitude. Notes introduce containment references changing battle-space rules rather than people?s bodies.
- Conduit Gallery: current three-relay routing component; source follows EAST/SOUTH/EAST through visible conduit bends. Notes introduce the single-axis battle rail and warned packet intervals.
- Sync Court: current three-round signal component (3/4/5 inputs). A/B/C/D represent Free/Rail/Phase/Orbit. Replay, current-round failure recovery and safe local reset are retained. Notes explain filled/hollow phase hazards and orbit input.

All are solo-completable and shared for 1?4 players, with host-validated interactions and saved scalar keys. New rjay_frequency_matched / rjay_rail_routed / rjay_relay_synchronized gates latch completion; partial dial/round progress uses existing StoryManager and SaveManager behavior. No held-player requirement, consumption, disconnect lock or puzzle duplication. Existing polished native floors/props are reused; new Rjay frames temporarily reference the current adult courier through an independent replaceable resource. No audio or raster art was generated. Current scene music references remain optional existing assets.

### Encounter and personality

Rjay recognizes that the party solved the safety references. He is capable, protective, nervous and trying to display confidence; the Relay?s unresolved archive channel is a danger to the town. His explanation distinguishes containment references from physical transformations. If Wilson was killed, the emergency log provides the connection and Rjay acknowledges the loss. Both routes reach the same encounter without reviving Wilson.

RjayArc and rjay_sequences use existing CutsceneDirector, shared dialogue, party staging, input/checkpoint guards and battle END/Continue. The Relay field lights up, Rjay moves to the controls, and the shared battle starts. Defeat/cancel clears transient field effects and allows a short retry. Staging remains outside automatic encounter range. No alternate cutscene framework or player spawning path.

### Reusable Resonance States

BattleSoulResonance extends only battle movement: Free is existing 8-way motion; Rail filters the joystick/keyboard axis along a visible track; Phase uses Action to toggle each individual Soul?s vulnerability; Orbit interprets left/right as angular travel and up/down as ring selection. Normal tint/number identity stays intact, with distinct white state outlines, symbols, track/ring geometry and labels. Arena announces changes 0.8s ahead and previews new geometry without hiding the current track early; a brief border pulse marks the change. Host projects valid spaced positions and grants 0.5s transition safety. See docs/BATTLE_RESONANCE_STATES.md for input, RPC ownership and cleanup details.

Phase?s 144x44 Action button is visible only for a local living Phase Soul. Action keyboard/gamepad input is handled before focused native buttons, respects menu/pause gates and held-input release, and is validated against peer/battle/turn/current mode/cooldown on the host. One player?s toggle never changes another?s. Orbit members retain separate angular/radius state; there are no shared mutable anchor nodes. Modes reset on phase boundaries, death, disconnect and teardown. No temporary Soul mode is stored in campaign flags; rjay_phase is only a puzzle dial.

### Five random attacks and hard variants

Rjay?s resource has exactly five normal attacks and five same-ID variants. The existing seeded host selector avoids immediate repetition. First two turns select only Rings/Rail/Phase, guaranteeing exposure to at least one changed-state mechanic before opening the full pool. Normal phases are 12/13s; hard variants 14s begin at 65% HP.

| Attack | State and behavior | Hard variant |
| --- | --- | --- |
| Resonance Rings | Free; offset expanding gapped rings, delayed waves | Additional delayed ring |
| Relay Rail | Rail; marked packet intervals leave safe travel space along the track | Additional packets and one warned horizontal-to-vertical change |
| Phase Break | Phase; filled SOLID / hollow-striped PHASE barriers, Action selects the safe signature | Slightly faster barriers plus same-phase secondary block; no conflicting mandatory states |
| Orbital Interference | Orbit; one warned unsafe ring plus a warned rotating arc | Faster ring changes and extra short outer arc, with safe angles/rings remaining |
| Echo Cross | Free, then a Phase shift; cross pulses return at the same point after two seconds | Additional echo wave; seeded small position variations |

All use existing BattleAttackPatterns.Timeline and authoritative collision checks, including gapped ring/arc angle geometry and phase compatibility. Member positions/timing use current SoulState transport. Mode changes and Phase presses send bounded state events; no projectile or per-frame mode RPCs. Hazard counts are independent of party size. Rjay has 24 HP +6 per extra player, damage 1, hit grace 1.05s; DEFEND absorbs one hit for this resource rather than making a 36s final phase invulnerable. Other enemies retain their default unlimited DEFEND. HARD is an authoring target requiring manual balance checks, not a verified difficulty measurement.

### ACT route and mandatory final test

Ask Relay establishes technical context; Call Out requires that context and challenges the performance; Calm Him gives room to correct a decision; Be Honest requires all three and sets final_test. None immediately spares. Three optional multiplayer combinations preserve solo resolution and cannot bypass the final. Mood progresses showing_off/defensive/flustered/uncertain/final_test/spareable.

The existing one-time final architecture now accepts an optional final_test_state and after_final_state. Rjay queues at HP <=30% OR final_test=true. Burst damage to zero cannot skip it and HP is not restored. require_final_before_spare blocks early resolution even if a combination requests it. After the final completes with a living party, final_survived/spareable is applied when the ACT condition is satisfied. The party still explicitly chooses Spare. If an HP-triggered final was already survived, later ACT progress uses that completion without repeating it. Party defeat during the final grants no survival progress.

### Resonance Override

A short existing enemy-attack pause announces RESONANCE LIMIT / OVERRIDE REQUEST; Rjay confirms the risk, presentation pulses, and optional existing warning sound plays. Final duration: **36s**.

- Free opening: gapped rings, 0?6s.
- Rail shift at 6.9s: packets after the shift warning/safety.
- Phase shift at 12.9s: alternating compatible barriers.
- Orbit shift at 18.9s: three-ring warnings and short moving arcs.
- Free shift at 26.9s: final ten seconds of simplified Rings/Echo; not every attack at once.

Each earlier hazard segment ends before the next state?s segment, and new damaging waves follow transition safety. Same shared mode applies to all Souls, while Phase toggles remain individual. No chaotic mixed-player modes. The final ends once; a surviving peaceful party gets the explicit Spare opportunity, while zero-HP lethal completion proceeds through the existing restrained death fade.

### Persistent outcomes and archive climax

Host Controller commits rjay_boss_complete and rjay_boss_outcome=peaceful/killed through existing StoryManager metadata. Killed Rjay?s living actor is hidden and all interaction/collision is disabled by EnemyWorldPresence. Saved shared state preserves absence through backtracking/load/late join. Spared Rjay remains and helps steady the feed. No resurrection or separate mortality manager.

After either outcome the Relay retains a valid reference and opens its old archive. A living Rjay can comment; the killed branch uses terminal records only. Archive sequence: RESONANCE PATTERN ACCEPTED; ARCHIVE SIGNATURE FOUND; **VITAL** displayed as a single shared dialogue word and large world-space terminal label; held for 3s after that dialogue closes; IDENTITY RECORD ? ERROR / CONNECTION LOST. ArchiveDisplay is presentation-only and uses existing cutscene effect/snapshot messages, including late join.

Completion flags are committed after the failed archive record: rjay_post_battle_seen, first_beat_vital_clue_seen, first_beat_pulse_restored, chapter_1_complete. Existing title UI displays CHAPTER 1 COMPLETE / FIRST BEAT. Save is blocked until the cinematic finishes, then existing autosave runs. Completed encounters do not replay; a completed-boss/incomplete-post checkpoint resumes only the archive/post sequence. The chapter integer stays 1. No Chapter 2 transition, Emman encounter, original-unified-being explanation, creation/split cause or final merge dilemma is introduced. The word is a clue without confirmed identity or origin.

### Static validation and manual work

Only parser/resource, metadata/schema, input reference and serialized scene checks are permitted/performed. No gameplay sessions, automated tests, battle simulations, multiplayer suites, builds/exports or benchmarks. Remaining manual work: each mode on keyboard/gamepad/mobile; Phase ownership and latency; Orbit ring changes and party spacing; shift safety and rail orientation; first-two-turn teaching and no-repeat selection; all five variants; both final triggers and lethal-burst protection; down/disconnect/abort cleanup; explicit Spare; every puzzle reset/partial/completed save/late join; both Wilson outcomes into the route; both Rjay outcomes into the VITAL hold/failure/title; killed Rjay absence and chapter flags after save/load. Stop after Chapter 1; Chapter 2 remains deferred.

### Files created in Step 21D

- art/characters/monsters/rjay/README.md
- art/characters/monsters/rjay/rjay_sprite_frames.tres
- data/dialogue/chapter1/chapter_1_end_followup.json
- data/dialogue/chapter1/conduit_gallery_notes.json
- data/dialogue/chapter1/first_beat_archive_failure.json
- data/dialogue/chapter1/first_beat_archive_start.json
- data/dialogue/chapter1/first_beat_archive_word.json
- data/dialogue/chapter1/legacy_soul_relay_notes.json
- data/dialogue/chapter1/relay_approach_notes.json
- data/dialogue/chapter1/rjay_after_battle.json
- data/dialogue/chapter1/rjay_battle_intro.json
- data/dialogue/chapter1/rjay_confrontation.json
- data/dialogue/chapter1/rjay_followup.json
- data/dialogue/chapter1/rjay_introduction.json
- data/dialogue/chapter1/rjay_retry.json
- data/dialogue/chapter1/rjay_route_arrival.json
- data/dialogue/chapter1/rjay_terminal.json
- data/dialogue/chapter1/sync_court_notes.json
- data/enemies/rjay.tres
- data/puzzles/rjay/frequency.tres
- data/puzzles/rjay/rail.tres
- data/puzzles/rjay/sync.tres
- docs/BATTLE_RESONANCE_STATES.md
- scenes/art/environments/conduit_gallery_tiles.tscn
- scenes/art/environments/legacy_soul_relay_tiles.tscn
- scenes/art/environments/relay_approach_tiles.tscn
- scenes/art/environments/sync_court_tiles.tscn
- scenes/world/chapter1/conduit_gallery.tscn
- scenes/world/chapter1/legacy_soul_relay.tscn
- scenes/world/chapter1/relay_approach.tscn
- scenes/world/chapter1/rjay.tscn
- scenes/world/chapter1/sync_court.tscn
- scripts/battle/soul_resonance.gd
- scripts/chapter1/archive_visual.gd
- scripts/chapter1/rjay_arc.gd
- scripts/chapter1/rjay_interactable.gd
- scripts/chapter1/rjay_sequences.gd

Godot generates matching .gd.uid metadata for the five new scripts. Generated editor/import caches are not authored content.

### Files modified in Step 21D

- autoload/story_manager.gd
- docs/CHAPTER_1_FIRST_BEAT.md
- docs/PULSE_PUZZLES.md
- scenes/battle/battle_layout.tscn
- scenes/world/arrival_world.tscn
- scenes/world/chapter1/wilson_basement.tscn
- scripts/battle/battle_arena.gd
- scripts/battle/battle_attack_definition.gd
- scripts/battle/battle_attack_patterns.gd
- scripts/battle/battle_controller.gd
- scripts/battle/battle_model.gd
- scripts/battle/battle_participant.gd
- scripts/battle/battle_ui.gd
- scripts/battle/battle_view.gd
- scripts/battle/enemy_definition.gd
- scripts/battle/enemy_presentation.gd
- scripts/battle/soul_presentation.gd
- scripts/chapter1/chapter_title.gd


Final Step 21D static results: **105 scripts / 206 scene-resource files / 109 SpriteFrames / 70 positive collision shapes**, zero project parser/resource failures. Data validation covered **75 chapter dialogue graphs / 402 beats**, Rjay **5 ACTs / 3 combinations / 5 normal attacks / 5 variants / 1 final (36s)**, the three Rjay puzzle resources, four-mode enum, existing input settings, final-test conditions and new story keys. Native new floor resources contain **2989 valid cells**. Serialized inspection covered **20 registered rooms, 9 relevant exit links, 28 new interactables and 309 composed new-room nodes** with no missing entries/replication paths, incorrect actor script, invalid gate key or missing death/cinematic binding. Reveal-language checks passed. Input mapping inspection reads ProjectSettings input/* rather than the editor's runtime InputMap. Generated-editor certificate/settings-write/shutdown warnings are separate from project results. No gameplay session, simulation, automated test, multiplayer process suite, Android build, export or benchmark was performed. The HARD balance/readability target requires the manual checks listed above.


## GLOBAL BOSS FINAL ATTACK STANDARD ? current upgrade

This section supersedes the historical 18s Leynard, 22s Wilson, and 36s Rjay descriptions above. Current finals are **45s / 49s / 54s**, respectively. Each uses BossFinalSequence with a boss-owned pool, seeded anti-repeat stage selection, authored compatible overlaps and an all-mechanics ending. Final duration is derived from the clips; the final countdown is hidden. Normal HP/art/music/save/world systems are preserved.

All three bosses now queue the climax at low HP (25% / 25% / 30%) or their final ACT stage (trusted / calm / final_test). Survival comes before explicit Spare; lethal bursts are deferred without healing. Final-only DEFEND protection is one hit. Existing persistent boss death is unchanged. Leynard finishes with plates/servings/table, Wilson with all four diagnostic mechanics, and Rjay with a controlled four-mode sequence covering all five attacks.

See [BOSS_FINAL_ATTACKS.md](BOSS_FINAL_ATTACKS.md) for the reusable contract, authored safe routes, deterministic transport, cleanup and future boss authoring. No future bosses or Chapter 2 were implemented. Static validation only; fairness/performance and 1-4 player/mobile gameplay remain manual checks.
