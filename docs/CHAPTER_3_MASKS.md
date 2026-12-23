# Chapter 3: Masks - Step 23A

This document records Steps 23A (James), 23B (Stanly), and 23C (Renz). Current scope ends with Chapter 3 completion and the unlocked FRACTURES boundary. Earlier sections describe their individual milestones. Existing save, story, dialogue, choice, battle and networking managers remain in charge.

## Route and opening

Root Sanctuary's existing NextLead becomes a party exit after `chapter_2_complete`. Route: **OldQuarter -> FacelessPlaza -> OldArchive -> EchoGallery -> VeiledStage -> SealedRecord -> StanlyApproach**. Existing World/RoomSpawner, entry markers, persistent players, fades, session, and StoryManager remain in charge. Each room has west/east/default/north/south entries and four cinematic party markers. The civic-wing endpoint only provides Stanly's lead and a return exit.

JamesArc uses the current chapter checkpoint/battle lifecycle. On first arrival it sets chapter 3 and shows **CHAPTER 3 / MASKS** once using `chapter_3_title_seen`. The opening asks "Then who were we?" without supplying an identity. CutsceneDirector's existing black entry fade is reused.

## Visual direction and Memory Layer

Prior chapter completion-title callbacks now ignore later chapters, so loading a Chapter 3 campaign does not replay Chapter 1/2 completion overlays.

The old district uses detailed existing tile scenes and prop textures with warm aged-stone palettes, collapsed architecture, erased plaques, an archive shelf/mural vocabulary, and intact historical counterparts. No source environment art was overwritten. The paired Present/Memory groups retain nearest filtering and use restrained desaturation/translucency, not blur. Foot offsets derive from existing image heights; common solids remain identical between layers to avoid trapping players. Doors/exits lead to existing entry markers; the first old arch is accessible only after anchor discovery in Memory.

`memory_layer.gd` reacts to StoryManager changes; it has no frame loop. `memory_anchor.gd` is a normal validated Interactable. All players share `masks_memory_active`; clients cannot choose separate realities. Anchor discovery and the active layer are scalar campaign flags. A preserved resident silhouette is visible/interactable only in Memory. The present plaza has four newer markers around an empty foundation; Memory has the older central monument with no readable identity.

The archive supports a corrupted layer through `corrupted_key`. After the fourth chronological placement, a sixth image is inserted. The slight tint is incidental; physical hinges and the contact strip establish truth. Neither "memory" nor its palette is a trust certificate.

## Investigations

The reusable InvestigationDefinition resource holds prompts, answer options, evidence keys, progress/result/completion keys, and feedback dialogue. InvestigationInteractable checks evidence on the host, asks ChoiceManager for a majority vote (solo also works), validates the outcome and matching room generation, and commits scalar StoryManager progress. Existing vote/disconnect handling is reused. Wrong answers do not consume clues or reset completed placements. No generic scripting language or switch/frequency puzzle was introduced.

| Puzzle | Evidence | Reconstruction / answer |
| --- | --- | --- |
| Missing Statue | Inspect Present fragments and Memory slot marks | Place NORTH, EAST, WEST in original clockwise order. The archive opens; the central name stays unreadable. |
| Reconstruct the Night | Outward hinges, physical contact strip, preserved images | Arrival -> following footsteps -> discussion -> coil ignition -> alarm. After placement four, an inward-door image appears. Reject it using the physical hinges. |
| Real James | Inspect the third copy in both layers | Only James 3 casts the correct ground shadow, displaces a physical book, and has Memory footprints. Five copies are inspectable sequentially or by different players. Wrong selections make the chosen false copy disappear; authentic evidence stays available. |

Seven evidence flags gate deductions; callbacks never accept an answer based solely on appearance. The false-fragment insertion and exposed contradiction persist across save/load.

## James and art

James is a male, mischievous, observant fox monster and unofficial archive scavenger. He intentionally adds a false memory and copies before his proper introduction. A stage decoy greets the party; the actual James already has the book. He deliberately tests the party's willingness to check evidence rather than accept a comfortable answer. This is not a machine accident.

**Art clarification:** the user said the James sprite has not been placed in the project yet. `art/characters/monsters/james/james_sprite_frames.tres` therefore has an empty looping idle at 5 FPS. No PNG, replacement fox art, or speculative sheet dimensions were generated. Until frames are supplied, a labeled silhouette supplies a temporary visual. The real actor, battle/friendly presentation, and every illusion share that one resource. The folder README explains adding the user's PNGs. Existing user art for other bosses remains intact.

World James uses the existing ground-shadow and persistent-outcome components. False world copies have no physical shadow. Battle copies/presentation have no GroundShadow nodes. IllusionActor supplies optional non-color truth outlines, X marks, opacity, and a brief finale afterimage presentation using the same frame texture. Copies are not full enemies, physics actors, or network peers.

## Focus, anchors, and five attacks

See `BATTLE_ILLUSIONS.md`. Action toggles each living participant's own Focus; movement becomes 50%. Near the closest available A anchor (28 logical pixels), Action disrupts the anchor instead. Truth and broken anchors are host-owned; Focus never changes whether a hazard is real. Stable + marks/normal outlines signify actual hazards or empowered projections; X/broken outlines indicate false ones. Focus does not grant invulnerability or pause the world.

| Attack | Mechanic | Hard variant |
| --- | --- | --- |
| FOX PACK | Several sprite copies and warning streams; only seeded real streams damage | Seven copies, denser cadence |
| FALSE MEMORY | Distorted resonance rings, diagnostic rectangles, and beat circles; decoys intermixed | More simultaneous convincing echoes |
| VANISHING ACT | Copies briefly vanish and reposition; real origins are warned before launch | Faster seeded transfers |
| MEMORY MAZE | Fake walls/openings mixed with real danger rectangles; generous refuge | More copies and tighter temporal overlap; optional anchors |
| COPYCAT | Copies imitate warned attacks with changing origins | Two empowered carriers possible, each marked under Focus; anchor disruption weakens the wave |

The existing seeded global boss selector chooses normal attacks without immediate repeats. The five normal and five aggressive definitions are separate authored resources. Below 65% the aggressive pool applies. Focus remains individual for 1-4 Souls while all peers reconstruct the same warning/copy truth. No illusion-transform RPCs are sent each frame.

## ACT and final gates

Laugh With Him is optional humor, not an automatic spare. Question Him -> Call the Bluff (requires the saved false-memory evidence) -> Name the Real One -> Get Serious arms the final test. Spare is explicit and remains unavailable until the final is survived. James has six ACT entries, so the UI pages them on mobile instead of pushing buttons beyond the viewport. Existing bosses with five or fewer entries retain their single-page ACT layout.

**Mask Off: 62 seconds**, using BossFinalSequence rather than another final-attack engine:

| Section | Duration | Content |
| --- | --- | --- |
| Fox Pack | 11 s | Two seeded 5.5 s combinations |
| False Memories | 11 s | Two seeded memory combinations |
| Maze of James | 11 s | Two maze/copy/vanish combinations; anchors |
| Random Illusion Mix | 12 s | Three 4 s legal combinations, no immediate repeats |
| All Five | 10 s | All five patterns share an authored refuge; controlled simplified overlap |
| Honest ending | 7 s | Earlier clips expire, all decoys and fake geometry disappear; only one James and fast direct warned lanes remain |

All combinations use FREE movement; overlapping maze walls share a continuous moving route instead of a fixed refuge; per-component seeds are authoritative. The honest ending disables anchors and contains no false warnings/copies. Existing final thresholds and burst-damage protection prevent skipping it without healing James. The peaceful route also has to survive it before choosing ACT -> Spare. Defend follows the existing one-hit final budget.

## Outcomes, save/load, and information limits

`james_boss_outcome` and `james_boss_complete` are committed through the current BattleController. A killed James remains absent with colliders disabled; copies collapse for either completed outcome. A spared James survives and points to the protected record. If killed, the archive is recovered without him. Neither route softlocks the record room.

The sealed original contradicts the voluntary-transfer public account and proves deliberate alteration. Two obscured authorizations and the central subject [V-] are shown without names. Stanly's private ledger becomes the next lead. No statement confirms the protagonists were Vital. Jherome/Nim identities, the original subject's full history, the cause/choice of the split, and the Great Pulse's purpose remain hidden.

SaveManager is unchanged. Its existing StoryManager snapshot captures all new typed scalar flags, evidence, puzzle progress, chapter title, James outcome, and Stanly unlock. Older saves receive defaults through StoryManager's existing merge. The World registry recognizes all seven rooms, and room state retains revision metadata. Temporary projections and runtime anchor/cue caches are not serialized. Late joins reconstruct story/layer/death state from the existing snapshots and battle state from the existing seed/attack packets. Host authority and clean scene/session cleanup remain unchanged.

## Static validation and manual review

Validation is limited to GDScript parsing, scene/resource loading, dialogue graph/evidence keys, puzzle answers, final-sequence metadata, serialized scene inheritance, replication paths, room destinations/entry markers, art links, and source review of authority/input/save contracts. No game scene was run, no battle timeline was simulated, no multiplayer suite or automated gameplay test was run, and no export/build/benchmark was produced.

Manual review is still required for rendered room/art quality, collision feel, Memory transitions, chronology/copy vote feedback, Focus/anchor touch ergonomics, real/fake readability, all mixtures and the honest ending, ACT paging, 1-4 player joins/disconnects, both outcomes, autosave/load/death persistence, cutscene/fade timing, and Android performance. The user's James sprite still needs to be added.

Static inspection result: 137 GDScript files parsed, 161 scene/resource files loaded, 29 Chapter 3 dialogue graphs parsed, three evidence-backed investigations checked, and all seven boss final resources validated. The actual World registry contains 42 rooms; serialized checks cover seven Chapter 3 rooms, 13 route links, and 36 interactables with no path failures. Existing headless-editor certificate/settings-write and shutdown cleanup warnings are environmental and remain outside this content pass.

## Exact source inventory

Godot-generated script `.uid` files are accompanying import metadata. Existing `.godot` editor/cache files may also update during static inspection.

### Created

- `art/characters/monsters/james/README.md`
- `art/characters/monsters/james/james_sprite_frames.tres`
- `audio/music/battle/james/README.md`
- `data/battle/finals/james.tres`
- `data/dialogue/chapter3/after_alive.json`
- `data/dialogue/chapter3/after_dead.json`
- `data/dialogue/chapter3/anchor_notes.json`
- `data/dialogue/chapter3/battle_intro.json`
- `data/dialogue/chapter3/clock_evidence.json`
- `data/dialogue/chapter3/confrontation.json`
- `data/dialogue/chapter3/copies_solved.json`
- `data/dialogue/chapter3/copies_wrong.json`
- `data/dialogue/chapter3/copy_1.json`
- `data/dialogue/chapter3/copy_2.json`
- `data/dialogue/chapter3/copy_3.json`
- `data/dialogue/chapter3/copy_4.json`
- `data/dialogue/chapter3/copy_5.json`
- `data/dialogue/chapter3/erased_resident.json`
- `data/dialogue/chapter3/hinges.json`
- `data/dialogue/chapter3/introduction.json`
- `data/dialogue/chapter3/james_followup.json`
- `data/dialogue/chapter3/memory_fragments.json`
- `data/dialogue/chapter3/memory_interference.json`
- `data/dialogue/chapter3/memory_plaque.json`
- `data/dialogue/chapter3/night_solved.json`
- `data/dialogue/chapter3/night_wrong.json`
- `data/dialogue/chapter3/opening.json`
- `data/dialogue/chapter3/present_plaque.json`
- `data/dialogue/chapter3/real_record.json`
- `data/dialogue/chapter3/retry.json`
- `data/dialogue/chapter3/stanly_lead.json`
- `data/dialogue/chapter3/statue_solved.json`
- `data/dialogue/chapter3/statue_wrong.json`
- `data/enemies/james.tres`
- `data/investigations/copies.tres`
- `data/investigations/night.tres`
- `data/investigations/statue.tres`
- `docs/BATTLE_ILLUSIONS.md`
- `docs/CHAPTER_3_MASKS.md`
- `scenes/art/james_visual.tscn`
- `scenes/world/chapter3/echo_gallery.tscn`
- `scenes/world/chapter3/faceless_plaza.tscn`
- `scenes/world/chapter3/james.tscn`
- `scenes/world/chapter3/james_copy.tscn`
- `scenes/world/chapter3/old_archive.tscn`
- `scenes/world/chapter3/old_quarter.tscn`
- `scenes/world/chapter3/sealed_record.tscn`
- `scenes/world/chapter3/stanly_approach.tscn`
- `scenes/world/chapter3/veiled_stage.tscn`
- `scripts/art/illusion_actor.gd`
- `scripts/battle/battle_illusions.gd`
- `scripts/battle/illusion_view.gd`
- `scripts/chapter3/evidence.gd`
- `scripts/chapter3/james_arc.gd`
- `scripts/chapter3/james_copy.gd`
- `scripts/chapter3/james_interactable.gd`
- `scripts/chapter3/james_sequences.gd`
- `scripts/world/investigation_definition.gd`
- `scripts/world/investigation_interactable.gd`
- `scripts/world/memory_anchor.gd`
- `scripts/world/memory_layer.gd`

### Modified

- `scripts/chapter1/rjay_arc.gd`
- `scripts/chapter2/jhanell_arc.gd`
- `autoload/story_manager.gd`
- `scripts/battle/battle_participant.gd`
- `scripts/battle/soul_resonance.gd`
- `scripts/battle/battle_model.gd`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/boss_final_sequence.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/enemy_presentation.gd`
- `scenes/battle/battle_layout.tscn`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter2/root_sanctuary.tscn`

### Generated script UID metadata

- `scripts/art/illusion_actor.gd.uid`
- `scripts/battle/battle_illusions.gd.uid`
- `scripts/battle/illusion_view.gd.uid`
- `scripts/chapter3/evidence.gd.uid`
- `scripts/chapter3/james_arc.gd.uid`
- `scripts/chapter3/james_copy.gd.uid`
- `scripts/chapter3/james_interactable.gd.uid`
- `scripts/chapter3/james_sequences.gd.uid`
- `scripts/world/investigation_definition.gd.uid`
- `scripts/world/investigation_interactable.gd.uid`
- `scripts/world/memory_anchor.gd.uid`
- `scripts/world/memory_layer.gd.uid`


## Step 23B - Stanly and the Gilded Stage

Stanly is a stylish, charismatic, emotionally observant male theatre performer. He genuinely loves his craft, redirects uncomfortable questions gracefully, and can turn uncertainty into a convincing pose. His weakness is losing the boundary between control of his audience and his own identity. He is not an Emman/DJ variant or a narcissistic gag.

### Art and theatre presentation

The existing `art/characters/monsters/stanly/stanly.png` is preserved byte-for-byte (SHA256 `6fd67d9627590924e970f261a740ac9efafba8f39b2ce50ddf4cc03d821b9a32`). Its actual 140x140 dimensions and visible 2x2 arrangement define four 70x70 frames. The dedicated editable `stanly_sprite_frames.tres` plays looping idle at 5 FPS and is shared by the living world actor, battle/friendly presentation, entrance distraction and pooled illusion performers. The folder README explains adding PNGs and editing timing/frames. No replacement sprite, image editing, or audio generation was performed.

James's StanlyApproach now leads through The Gilded Stage: TheatreDistrict -> GrandFoyer -> DressingHall -> RehearsalHall -> MirrorGallery -> GrandTheatre -> PrivateBox -> RenzApproach. Eight rooms use current Room/RoomEntry/RoomExit/Story gates, bidirectional west/east connections, north/south/default markers and four party markers. The world registry now contains 50 rooms. Static collision footprints are kept off the central walkways and exit approaches. Living Stanly inherits the existing world ground shadow; battle projections have no world shadow.

New static crisp theatre architecture provides cracked marble seams, brass trim, fluted curtain motifs, proscenium, balcony-like private seating, mirrors, chandeliers, window/facade treatment and carved feather motifs. It layers existing detailed v3 facade/bench/notice/lamp textures with native pixel geometry, rather than reusing James's archive room composition or Emman's DJ equipment. All room visuals use existing texture/filter/foot-alignment conventions. Present is faded and quiet; shared Memory restores brighter trim, intact curtains and grouped occupied audiences. No blur, postprocess viewport, heavy light system or per-frame room rendering update was added. Actual rendered quality and collision feel still need manual inspection.

### Audience Memory and puzzles

AudienceEchoes renders bounded groups of seats, heads and applause gestures, not living NPCs. Three short gaze markers point at the main performer when investigating; the theatre's crowd changes with the shared Memory Layer and disappears after the boss outcome. The private recording remains independent of Stanly's magic/death.

1. GrandFoyer: inspect the edited Present poster claiming A and the Memory crowd gaze/central stage evidence supporting C. Existing InvestigationDefinition/ChoiceManager majority voting identifies C and records AUDIENCE FOCUS CONFIRMED / PUBLIC RECORD INCONSISTENT. Solo uses the same vote flow.
2. RehearsalHall: adjust snapped lamp direction, first mirror, upper reflector and curtain. Visible reflected segments use actual Geometry2D intersections/reflected directions. Solution: lamp right (1), descending first mirror (0), ascending upper reflector (1), fully open curtain (2). This reveals a feathered arch shadow/marker, opening MirrorGallery. Each component is independently reachable, host-validated by current room revision transactions, and its saved scalar state lets multiple players adjust different components. The engraving describes the geometry, not an unexplained combination of switches.
3. MirrorGallery: compare a cancelled Present program, worn dressing costume, occupied Memory seats/applause and two obscured private patrons. Place audience entry -> curtain rising -> performed show with two patrons in the existing majority evidence reconstruction. The names are withheld here. Completion opens the GrandTheatre.

### Introduction, battle and outcomes

Stanly knows the party followed James's record. A shared cinematic enters under the current black fade, restores Memory, opens the curtain and stages a distraction using the supplied sprite and grouped applause. The projection gives way to the real Stanly; he offers conversation before confrontation. His identity question challenges who gets to control attention, rather than explaining the protagonists' past. Current checkpoint/party/camera/dialogue/battle/save services remain authoritative.

`BATTLE_AUDIENCE_ATTENTION.md` documents the shared 0-100 meter, 2/s uncontested gain, -3/s occupied reversal, Action's -18 steal with a three-second per-player cooldown, warned retake risk, extra spotlight for larger parties, brief bounded Charmed Drift, personal Focus and lightweight attractive projections. Hits never increase Attention. The host owns all hit, tier, ownership and interaction results; native Soul snapshots distribute meter/owners/drift without per-frame RPCs. Attention is temporary battle state and is not written to StoryManager or campaign saves.

Exactly five normal attacks and five low-HP variants use existing seeded no-immediate-repeat selection: FEATHER FAN, SPOTLIGHT SWEEP, CHARM PARADE, CENTER STAGE, EYES ON ME. Attention adds cadence/layers/performers rather than multiplying damage. Low HP begins at 65%; the 30% or peaceful final-test threshold queues the existing protected final.

ACT progression: Watch Closely -> Steal the Spotlight -> Drop the Act -> Share the Stage -> survive STANDING OVATION -> explicit ACT > Spare. Compliment Him is optional, emotionally sincere, and adds 8 Attention; an early Drop the Act gets a graceful deflection. Reaching final_performance does not auto-spare. FIGHT cannot skip the final with burst damage and does not heal Stanly.

STANDING OVATION lasts 69s: 12s opening applause, 12s charm the house, 12s center stage, 15s random legal mixes, 15s all-five controlled climax, 3s curtain call. Its initial Attention is captured, but players continue stealing it. Each upcoming mini-pattern freezes the current tier; lowering it changes subsequent complexity and does not remove live hazards. Low/medium/high unlock one/two/three components in early clips; all tiers keep the all-five climax. Low climax Attention gradually turns crowd sections away. High Attention retains its performance before the audience naturally fades, without an unavoidable punishment.

Peaceful Stanly survives and speaks without an audience or illusion. Lethal Stanly uses existing EnemyWorldPresence to remain absent, disabled and without colliders; save/load/late joins derive that state from stanly_boss_outcome. Both outcomes open the private-box Memory. If alive, an optional restrained remark acknowledges the recovered names; killed Stanly has no later living presence.

### Private-box reveal and Renz boundary

The first clear names are presented as: `Metadata resolves the first name: JHEROME.` and `The second name: NIM.` Both match the recurring historical marks. Two occupied reservations and one empty, redacted third seat preserve the missing central subject. Partially lost speech includes only `...not stable... / ...after tonight...`. The earlier archive emblem remains connected to the missing reservation without confirming an identity.

Jherome's Creator role, Nim's relationship, creation/separation details, the central subject's identity, the protagonists as Vital, instability reasons, Great Pulse purpose and recombination consequences are all withheld. A restricted access note points to RENZ. RenzApproach is a gated route marker only; no Renz encounter, enemy, final, or full arc was created.

### Persistence and static validation

StoryManager adds typed boolean/integer/string defaults for route start, anchors, four perspective values, evidence/progress/answers, Stanly introduction/outcome/post-battle, private-box discovery, both name discoveries and Renz unlock. SaveManager already snapshots/restores these globals and room revisions; it was not replaced or version-bumped. Attention, spotlights, retakes, audience battle state and illusions remain unsaved temporary state. Previous saves receive defaults through the current restore merge.

Godot static inspection parsed 149 scripts, loaded 176 scene/resource files, parsed 53 Chapter 3 dialogue graphs, checked five investigation resources and validated all eight boss final resources with zero project failures. Stanly has five normal/five hard definitions, four supplied idle frames and a valid 69s final. Serialized path checks confirm all 50 registered rooms, eight new theatre rooms, 15 links within those rooms (plus the approach gate), 39 interactables, inherited paths, replication targets, story gates, cinematic actors, entry/party markers and outcome/art bindings. Existing certificate-store, editor-settings permission and shutdown cleanup warnings remain; pre-existing reopened scene warnings for Notes/Archive visuals are outside this pass.

No gameplay session, automated gameplay test, multiplayer suite, Android build/export or benchmark was run. Manual review must check rendered theatre detail, room scale/grounding/collisions/exits, all three puzzle clues and solo/party flows, cinematic entry/skip/disconnect behavior, S/Focus touch comfort, drift fairness, all tiers/normal/hard/final combinations, late joins, save/load and both outcomes, and Android frame rate. Difficulty/fairness/performance are not established by parser/resource inspection.

### Step 23B exact source inventory

Created 53 source files, modified 14 existing source files. Godot generated 12 companion script `.uid` files; editor/import caches may also update. The user PNG is unchanged.

Created:

- `art/characters/monsters/stanly/README.md`
- `art/characters/monsters/stanly/stanly_sprite_frames.tres`
- `data/battle/finals/stanly.tres`
- `data/dialogue/chapter3/stanly/after_alive.json`
- `data/dialogue/chapter3/stanly/after_dead.json`
- `data/dialogue/chapter3/stanly/audience_gaze.json`
- `data/dialogue/chapter3/stanly/battle_intro.json`
- `data/dialogue/chapter3/stanly/cancelled_program.json`
- `data/dialogue/chapter3/stanly/confrontation.json`
- `data/dialogue/chapter3/stanly/dressing_note.json`
- `data/dialogue/chapter3/stanly/followup.json`
- `data/dialogue/chapter3/stanly/gaze_solved.json`
- `data/dialogue/chapter3/stanly/gaze_wrong.json`
- `data/dialogue/chapter3/stanly/introduction.json`
- `data/dialogue/chapter3/stanly/known_names.json`
- `data/dialogue/chapter3/stanly/occupied_seats.json`
- `data/dialogue/chapter3/stanly/opening.json`
- `data/dialogue/chapter3/stanly/perspective_note.json`
- `data/dialogue/chapter3/stanly/perspective_solved.json`
- `data/dialogue/chapter3/stanly/poster.json`
- `data/dialogue/chapter3/stanly/private_box_clue.json`
- `data/dialogue/chapter3/stanly/private_record.json`
- `data/dialogue/chapter3/stanly/renz_boundary.json`
- `data/dialogue/chapter3/stanly/renz_lead.json`
- `data/dialogue/chapter3/stanly/retry.json`
- `data/dialogue/chapter3/stanly/show_solved.json`
- `data/dialogue/chapter3/stanly/show_wrong.json`
- `data/enemies/stanly.tres`
- `data/investigations/stanly_gaze.tres`
- `data/investigations/stanly_show.tres`
- `docs/BATTLE_AUDIENCE_ATTENTION.md`
- `scenes/art/stanly_visual.tscn`
- `scenes/world/chapter3/dressing_hall.tscn`
- `scenes/world/chapter3/grand_foyer.tscn`
- `scenes/world/chapter3/grand_theatre.tscn`
- `scenes/world/chapter3/mirror_gallery.tscn`
- `scenes/world/chapter3/private_box.tscn`
- `scenes/world/chapter3/rehearsal_hall.tscn`
- `scenes/world/chapter3/renz_approach.tscn`
- `scenes/world/chapter3/stanly.tscn`
- `scenes/world/chapter3/theatre_district.tscn`
- `scripts/art/perspective_visual.gd`
- `scripts/art/stanly_stage_actor.gd`
- `scripts/art/theatre_environment.gd`
- `scripts/art/theatre_projection.gd`
- `scripts/battle/audience_attention.gd`
- `scripts/battle/theatre_patterns.gd`
- `scripts/battle/theatre_view.gd`
- `scripts/chapter3/spotlight_perspective.gd`
- `scripts/chapter3/stanly_arc.gd`
- `scripts/chapter3/stanly_interactable.gd`
- `scripts/chapter3/stanly_sequences.gd`
- `scripts/world/audience_echoes.gd`

Modified:

- `autoload/story_manager.gd`
- `data/dialogue/chapter3/stanly_lead.json`
- `docs/CHAPTER_3_MASKS.md`
- `scenes/battle/battle_layout.tscn`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter3/stanly_approach.tscn`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_participant.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/boss_final_sequence.gd`
- `scripts/battle/soul_presentation.gd`


## Step 23C: Renz and the conclusion of MASKS

### World, trials and characterization

Route: RenzApproach -> IronhornRoad -> LeverageChamber -> ImpactCorridor -> ChampionMemorial -> RenzCourt -> TrialArchive -> FracturesApproach. Seven new reusable Room scenes bring the registered campaign to 57 rooms. They reuse the current room spawning, shared transitions, persistent party, entry markers, save snapshots and Memory Layer. Every room has four cinematic party markers and the standard entries. The Chapter 4 boundary has a return route and an inspectable lead only.

Ironhorn Bastion is a ceremonial proving ground: broad monumental stone, iron braces/rivets, gates, impact marks, trophies and a horned champion monument. Existing detailed v3 environment textures and props remain beneath/around static pixel geometry; no source PNGs or tile sheets were regenerated. Present shows weathered, damaged stone. Memory shows intact architecture, judges, applause and staged competitors, without crowd AI or extra physics. Common walkable geometry is shared between layers; only completed physical structures change collision.

Renz is a male Minotaur, visibly larger than the children, with grounded weight and a world-only shadow. His own supplied renz.png is preserved byte-for-byte: 140x140, four 70x70 idle frames, looping at 5 FPS. The dedicated editable SpriteFrames resource is shared by world, battle and friendly presentations. His arena body uses the same source, with a wind-up ring, stagger/rest stance and Momentum color changes rather than invented replacement art. The boss-folder README explains frame editing.

His repeated stance resets, damaged practice targets and rising training statistics establish disciplined competitiveness before emotional explanation. The retired keeper and champion story foreshadow that victory and worth have become entangled for him. Praise wears out quickly. Respect opens questioning; evidence makes admitting fear credible rather than instantly changing his personality.

1. Leverage trial: move snapped counterweight A onto its long arm (2), B onto its short arm (1), lower the ramp (1), withdraw the supporting pin (1), then release. The bridge physically fills the gap and its collider disables. Incorrect configurations do not open the gate. All operations are sequential and solo-safe; the party can operate separate components through the existing host interaction transaction.
2. Impact trial: cycle the snapped deflector to the upward route (1), release the ram and watch the existing synchronized cinematic effect redirect it into the reinforced target. Wrong routes stay closed. Success breaks the target/collider and unlocks the onward gate. No rigid-body simulation or frame-perfect input is involved.
3. Champion trial: gather four evidence items across Present/Memory (plaque, broken trophy, result, crowd), then reconstruct that the champion lost and remained honored. The current InvestigationDefinition and majority ChoiceManager handle the two deductions. Completion is saved and becomes Renz's ACT evidence. No second voting system was introduced.

### Battle and outcomes

Renz uses the existing host-authoritative BattleController, seeded timeline, authenticated inputs, Soul frame transport, final-sequence builder and persistent outcome handler. See BATTLE_MOMENTUM.md for data/API/tuning details.

The normal pool is exactly IRON RUSH, GROUNDBREAKER, RELENTLESS COMBO, HORN LOCK and BREAKING LINE, with a corresponding five-pattern harder pool. Existing seeded random selection avoids consecutive repeats. Authored base speeds are 270/310 with per-turn growth 0.025 capped at 1.18; all parameters still pass through the global tuning hook once. Aggressive variants activate at 70% HP. The final HP threshold is 30%, adapted to the existing global final validator's accepted range instead of replacing the shared boss rules. Difficulty is intended to be very hard, but not certified by static checks.

- IRON RUSH locks a living player's position at wind-up and follows that fixed line, with body contact damage and marked reinforced impacts.
- GROUNDBREAKER sends expanding shockwaves with explicit broad openings and displacement; hard variants add delayed waves/cracks.
- RELENTLESS COMBO seeds the rush/sweep ordering, then links sweep, slam and another rush while prior hazards may remain.
- HORN LOCK sweeps opposing horn sectors, then follows with a locked rush.
- BREAKING LINE runs ordered fixed-lane rushes; supporting final clips use narrow warned numbered lanes without duplicating Renz's physical body.

Momentum is host-owned, clamped 0-100. Uninterrupted completed rushes add 7; reinforced collisions subtract 22 and stagger 0.7 seconds. Obstacles can break. Player hits never build Momentum. Its tier gives a bounded speed bonus and freezes when each new component starts, avoiding mid-charge path/speed rewrites. Action toggles Brace independently per Soul: 55% movement speed and 20% shockwave displacement, with ordinary hurtbox, damage and hit grace unchanged. Focus and Brace multiply. Phase changes/death clear Brace.

ACT route: Challenge -> Respect -> Question -> Mention Champion (requires trial evidence) -> Call Him Enough -> FINAL_TEST -> survive LAST STAND -> Spare. Questioning before respect raises pressure. A collision/stagger provides an optional Respect response. Call Him Strong is an optional praise loop, not the solution. Call Him Enough explicitly separates real strength from worth and exposes his hesitation about stopping. Existing command paging handles seven ACTs on mobile.

LAST STAND is exclusively the final attack and lasts exactly 72 seconds: 12 seconds rush variants, 12 shockwave/rush variants, 12 combo variants, 15 seeded mixed combinations, 15 all-five controlled climax, 6 strongest final Iron Rush. Current legal clip pools/randomizer prevent immediate repeats. Supporting components suppress extra full-body charges, use broad shockwave openings, narrower lines and staggered warnings. The final rush has a 1.8-second authored wind-up and base speed 380; baiting it into the reinforced target breaks it and drains Momentum. Ordinary dodging also completes the trial and drains Momentum. No route requires a perfect parry or healing. The shared protected-final lifecycle prevents peaceful or burst-damage FIGHT routes from skipping it.

After survival, Spare leaves Renz alive and changes his follow-up. FIGHT can kill him; the existing outcome flag and EnemyWorldPresence permanently hide/disable him after reload, return or late join. Both branches open the Trial Archive. The keeper has a separate dead-Renz conversation. Temporary Momentum/Brace/arena debris are not campaign flags; puzzle state, evidence, outcome and completion are StoryManager defaults included in current SaveManager snapshots.

### Archive and completion

The shared archive cinematic uses the current black fade/quiet camera/dialogue pipeline. It first shows the exact record **SUBJECT: VITAL.**, pauses, then explicitly establishes Vital as a real individual with responses and preferences. Authorized observers **JHEROME** and **NIM** have personal records associated with him. The party asks whether they were Vital and answers that they do not know.

It does not confirm that the protagonists are Vital, that Jherome created him, romance, the cause of separation/instability, reunion requirements for the Great Pulse, or ending decisions. Those remain future narrative work.

The host sets chapter_3_complete, records the Vital discoveries, displays **CHAPTER 3 COMPLETE / MASKS**, and unlocks chapter_4_unlocked. The completion event reaches loaded peers and a peer becoming ready during the title window. The FRACTURES approach is only a boundary/hook; no Chapter 4 encounters or storyline starts. Reserved future order: Lance -> Yael -> Yhuan.

### Step 23C file inventory

Created source files (Godot-generated .uid/import/editor caches excluded):

- `art/characters/monsters/renz/README.md`
- `art/characters/monsters/renz/renz_sprite_frames.tres`
- `scenes/art/renz_visual.tscn`
- `scenes/world/chapter3/renz.tscn`
- `data/enemies/renz.tres`
- `data/battle/finals/renz.tres`
- `data/investigations/renz_champion.tres`
- `docs/BATTLE_MOMENTUM.md`
- `scripts/art/renz_actor.gd`
- `scripts/art/iron_trial_environment.gd`
- `scripts/art/trial_ram_visual.gd`
- `scripts/battle/battle_momentum.gd`
- `scripts/battle/momentum_patterns.gd`
- `scripts/battle/momentum_view.gd`
- `scripts/chapter3/renz_arc.gd`
- `scripts/chapter3/renz_sequences.gd`
- `scripts/chapter3/renz_interactable.gd`
- `scripts/chapter3/renz_keeper.gd`
- `scripts/chapter3/trial_component.gd`
- `scripts/world/trial_structure.gd`
- `scripts/world/trial_echoes.gd`
- `scenes/world/chapter3/ironhorn_road.tscn`
- `scenes/world/chapter3/leverage_chamber.tscn`
- `scenes/world/chapter3/impact_corridor.tscn`
- `scenes/world/chapter3/champion_memorial.tscn`
- `scenes/world/chapter3/renz_court.tscn`
- `scenes/world/chapter3/trial_archive.tscn`
- `scenes/world/chapter3/fractures_approach.tscn`
- `data/dialogue/chapter3/renz/after_alive.json`
- `data/dialogue/chapter3/renz/after_dead.json`
- `data/dialogue/chapter3/renz/archive_heading.json`
- `data/dialogue/chapter3/renz/battle_intro.json`
- `data/dialogue/chapter3/renz/broken_trophy.json`
- `data/dialogue/chapter3/renz/caretaker.json`
- `data/dialogue/chapter3/renz/caretaker_dead.json`
- `data/dialogue/chapter3/renz/champion_crowd.json`
- `data/dialogue/chapter3/renz/champion_plaque.json`
- `data/dialogue/chapter3/renz/champion_result.json`
- `data/dialogue/chapter3/renz/champion_solved.json`
- `data/dialogue/chapter3/renz/champion_wrong.json`
- `data/dialogue/chapter3/renz/chapter4_boundary.json`
- `data/dialogue/chapter3/renz/confrontation.json`
- `data/dialogue/chapter3/renz/erasure.json`
- `data/dialogue/chapter3/renz/followup.json`
- `data/dialogue/chapter3/renz/fractures_hook.json`
- `data/dialogue/chapter3/renz/hoofprints.json`
- `data/dialogue/chapter3/renz/impact_note.json`
- `data/dialogue/chapter3/renz/impact_solved.json`
- `data/dialogue/chapter3/renz/impact_wrong.json`
- `data/dialogue/chapter3/renz/introduction.json`
- `data/dialogue/chapter3/renz/leverage_note.json`
- `data/dialogue/chapter3/renz/leverage_solved.json`
- `data/dialogue/chapter3/renz/opening.json`
- `data/dialogue/chapter3/renz/retry.json`
- `data/dialogue/chapter3/renz/training_statistics.json`
- `data/dialogue/chapter3/renz/vital_individual.json`
- `data/dialogue/chapter3/renz/vital_name.json`

Modified existing source files:

- `autoload/story_manager.gd`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter3/renz_approach.tscn`
- `data/dialogue/chapter3/stanly/renz_boundary.json`
- `scenes/battle/battle_layout.tscn`
- `docs/CHAPTER_3_MASKS.md`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_participant.gd`
- `scripts/battle/battle_model.gd`
- `scripts/battle/soul_resonance.gd`
- `scripts/battle/soul_presentation.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/boss_final_sequence.gd`

### Validation and remaining manual checks

Static Godot 4.7.2 inspection: 162 GDScripts, 189 scenes/resources, 82 Chapter 3 dialogue graphs (including all 29 Renz graphs), six investigation schemas, all nine boss finals and the 57-room registry loaded; zero reported parser/resource/schema failures. Renz has five normal and five hard attacks, four supplied idle frames and a valid 72-second final. Serialized scene inspection found seven new rooms, 13 directed exit links and 39 new interactables, with no missing resource, parent, replication, collider, required-flag or entry paths. Original renz.png SHA256 remains 654c9ae93f935169735bc9835394089c9c8b693c2c1811bb51c26d0897d03c08.

The headless editor also emits existing certificate-store/editor-settings permission, inherited vanished override and shutdown RID/ObjectDB warnings. Those are not a clean gameplay run and are not counted as parser validation successes. No gameplay scene was started, no attack timelines executed, no automated gameplay tests, exports, builds, benchmarks or multiplayer sessions were run.

Manual verification still needed: rendered art/foot anchors/tile seams and phone legibility; all three trials solo and with 2-4 players; synchronized component snapping, Memory changes and votes; saved partial puzzle reconstruction; every normal/hard pattern and target fairness for 1-4 Souls; actual safe paths in random and all-five overlaps; obstacle baiting, break/stagger and final redirection versus plain dodging; Brace/Focus touch and keyboard use and damage; full 72-second timer/survival difficulty; peaceful and debug burst-damage lethal routes; loss/retry, disconnect/late join during battle/title/cinematics; permanent death and archive gates across saves/room returns; mobile performance. These are pending rather than claimed passing.
