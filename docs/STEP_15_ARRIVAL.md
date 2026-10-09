# Step 15 — THE ARRIVAL

Implementation report for the current Vital Soul project. Steps 11–14 were inspected from the actual files before any Arrival edits. Their attack, ACT, choice, campaign snapshot, backup and world APIs are reused.

## 1. Files created

New scripts and Godot-generated script UID sidecars:

- `scripts/arrival/arrival_director.gd`
- `scripts/arrival/arrival_director.gd.uid`
- `scripts/arrival/arrival_npc.gd`
- `scripts/arrival/arrival_npc.gd.uid`
- `scripts/arrival/echo_shard.gd`
- `scripts/arrival/echo_shard.gd.uid`
- `scripts/arrival/resonance_pedestal.gd`
- `scripts/arrival/resonance_pedestal.gd.uid`
- `scripts/arrival/arrival_gate.gd`
- `scripts/arrival/arrival_gate.gd.uid`
- `scripts/arrival/arrival_dummy.gd`
- `scripts/arrival/arrival_dummy.gd.uid`
- `scripts/arrival/arrival_overlay.gd`
- `scripts/arrival/arrival_overlay.gd.uid`

New scenes:

- `scenes/world/objects/arrival_inspectable.tscn`
- `scenes/npc/leynard.tscn`
- `scenes/world/objects/echo_shard.tscn`
- `scenes/world/objects/resonance_pedestal.tscn`
- `scenes/world/objects/arrival_gate.tscn`
- `scenes/npc/arrival_dummy.tscn`
- `scenes/world/arrival_wake.tscn`
- `scenes/world/arrival_hall.tscn`
- `scenes/world/arrival_sanctum.tscn`
- `scenes/ui/arrival_overlay.tscn`
- `scenes/world/arrival_world.tscn`

New content files are listed in section 5. This report is also new: `docs/STEP_15_ARRIVAL.md`.

## 2. Files modified

- `autoload/story_manager.gd` — Arrival defaults; recipient-specific Echo answer delivery. Host snapshots remain complete.
- `autoload/dialogue_manager.gd` — Refuse shared dialogue while an individual or party choice is active.
- `autoload/choice_manager.gd` — Read-only active-choice query and input-release protection; private spectators keep their touch input.
- `autoload/save_manager.gd` — Startup/loading guards and accessors, new-campaign metadata reset, optional persistent profile/story associations, restoration for returning clients.
- `autoload/network_manager.gd` — Register the existing local profile identifier as host-only save metadata; transport and story authority stay unchanged.
- `scripts/data/lobby_player.gd` — Host-only profile_id field; existing public roster wire format retained.
- `scripts/main.gd` — Normal gameplay uses ArrivalWorld; touch controls respect the Arrival startup/end lock. Developer entry points retained.
- `scripts/network/network_world.gd` — Reject interaction during campaign loading or the Arrival startup/end screen.
- `scripts/network/network_player_input.gd` — Enforce the Arrival startup/load/end lock in host movement simulation.
- `scripts/player/local_player_input.gd` — Respect the same Arrival lock for keyboard/gamepad/touch input.
- `scripts/world/room_transitions.gd` — Prevent transitions during choices/loading; keep transition generations ahead of save-restored room generations.
- `scripts/battle/battle_controller.gd` — Restore the missing ordinary-command RPC annotation; prevent combat from starting during choices.
- `scripts/battle/battle_model.gd` — Replace obsolete 'no attack patterns yet' introduction text; combat rules unchanged.
- `scripts/battle/battle_ui.gd` — Remove obsolete 'no hazards' text and allow Interact/Action to activate focused ACT buttons.
- `scripts/ui/choice_overlay.gd` — Adapt node paths, safe-area sizing, keyboard/action input, and release protection.
- `scripts/ui/network_panel.gd` — Disable Load during an existing modal choice/dialogue or an in-progress load.
- `scenes/ui/chocie_overlay.tscn` — Retain the manual scene's actual spelling/UID; repair full-screen layout and add safe-area scrolling.
- `scenes/ui/network_panel.tscn` — Increase existing save/menu controls to 44px height and 14px text.

Only the stated compatibility/content changes were made in existing files; existing manual changes were preserved. Godot editor import also refreshed generated `.godot/` metadata/caches. Those files were already tracked/modified in this workspace and were not reset.

No project renderer, resolution, orientation, stretch, texture filtering, input mapping or autoload setting was changed. Existing ChoiceManager and SaveManager UID autoload paths were inspected and retained. ArrivalDirector is a World child, not another autoload.

## 3. Story flags added

Global:

| Key | Default |
| --- | --- |
| arrival_intro_seen | false |
| arrival_leynard_met | false |
| arrival_resonance_complete | false |
| arrival_party_decision | "" |
| arrival_dummy_done | false |
| arrival_dummy_outcome | "" |
| arrival_prophecy_seen | false |
| arrival_demo_complete | false |

`arrival_leynard_met` is a small extra pacing flag: finish Leynard's introduction before attuning the pedestal. All other keys match the requested flags.

Per-player:

| Key | Default |
| --- | --- |
| arrival_attuned | false |
| arrival_echo_choice | "" |

The existing StoryManager defaults are the schema. Its snapshot restoration drops unknown keys, which is why all Arrival keys are declared there. Global/individual choice results remain strings: Echo `hold` / `push`; party `enter` / `search`; successful battle `peaceful` / `victory`.

## 4. Rooms created

Exactly three main story rooms:

- ArrivalWake: waking stone, cracked tablet, warm broken pillar, still basin, private Echo Shard, passage to the hall. Default party spacing is 72 logical pixels.
- ArrivalHall: Leynard, Resonance Pedestal, Sealed Gate, arch and supplies inspections, return passage.
- ArrivalSanctum: existing Dummy encounter integration, Leynard, mural, worn floor, return passage.

`arrival_world.tscn` composes the existing network World with RoomDefinition resources and a story coordinator. It is not a fourth story room. Initial room is ArrivalWake. All three Arrival IDs and the existing TestRoom, Hall and Lookout remain registered. Existing developer worlds and command-line developer entry points remain available.

Rooms inherit the existing Room scene, bounds, camera, Y-sort structure, entries, registry and transaction behavior. Players remain in the existing persistent Players container across transitions. Room StateSynchronizers replicate every new interactable's revision; pedestal counts also replicate on change. Gate/Dummy/mural appearance follows replicated StoryManager flags.

## 5. Dialogue/content files created

All paths are under `data/dialogue/arrival/`:

- `opening.json`
- `wakestone.json`
- `tablet.json`
- `pillar.json`
- `basin.json`
- `hall_arch.json`
- `hall_supplies.json`
- `leynard_intro.json`
- `party_invitation.json`
- `party_response.json`
- `sanctum_leynard.json`
- `battle_intro.json`
- `mural_obscured.json`
- `sanctum_ruin.json`
- `prophecy.json`
- `choices.json`

Fifteen files use the existing dialogue graph format: `id`, `start`, `nodes`, line/branch/end nodes, `when`, `set`, and named `on_finish` events. `choices.json` contains authored Echo and party prompts/options passed into the existing ChoiceManager API; it is not a second dialogue engine.

The opening uses player_count conditions and sets intro_seen only on its end node. Leynard's conversations provide concise world hints and humor without revealing the protagonists' underlying identity.

## 6. Interactables created

- ArrivalInspectable / ArrivalNPC: reuses DialogueNPC and JSON graphs; roles select the appropriate graph based on StoryManager flags.
- Leynard: reusable placeholder monster/NPC scene, no battle.
- Echo Shard: Interactable plus ChoiceManager INDIVIDUAL mode.
- Resonance Pedestal: host-only identity-based attunement and synchronized count display.
- ArrivalGate: a small RoomExit subclass with StoryManager conditions.
- ArrivalDummy: BattleEncounter subclass adding only an authored pre-battle conversation and repeat-completion guard.
- Ancient Mural: ArrivalNPC role; obscured before Dummy completion, three figures and a Soul afterward.
- Optional tablets, stonework, basin, supplies and worn-floor inspections use the same authored-dialogue interactable.

All go through the current host-side actor/range/line-of-sight/revision/epoch validation. No new interaction transport or world loader was added.

## 7. Resonance puzzle for 1–4 players

The host derives each actor's story ID from its validated peer ID and sets arrival_attuned once. Counts come from world.loaded_peer_ids(), not an assumed four or a saved historic roster. Progress is shown as n/required; simultaneous repeated/stale interactions cannot count the same identity twice.

Story/roster/world-ready signals recalculate the count. Disconnects remove the departed participant from the requirement; a joining participant counts once world-loaded. A save load recomputes displayed counts from restored flags and the current party.

When every present participant has answered, arrival_resonance_complete becomes true and remains completed. Late arrivals after completion do not reseal the gate. Completion feedback reads: "Every present Soul resonates. The sealed gate answers."

The Sealed Gate also waits for the party decision, ensuring the vote is part of the slice. Both vote options unlock entry; Search adds no timer or forced padding.

## 8. Private Echo choice

Only the validated interacting peer is eligible for the current ChoiceManager INDIVIDUAL choice. Prompt/options live in choices.json. ChoiceManager writes that actor's arrival_echo_choice; a nonempty saved answer prevents repeating it for that actor. Another actor can receive their own interaction.

The existing manager permits one active choice at a time, so a second actor gets a brief retry notice while the shard is listening. Private disconnect cancellation follows the current ChoiceManager rules.

Nonrecipient clients receive no choice UI/result. Other clients' story snapshots omit the Echo answer key; the authoritative host retains full answers for campaign saves. Shared conversations, battles, transitions and loading cannot displace a pending private choice. Other players can still move; shared inspections/conversations wait for the choice to finish.

## 9. Majority vote

Finishing Leynard's post-puzzle invitation emits arrival_vote. The coordinator calls the existing start_majority API with the current loaded party and the global arrival_party_decision key.

Current ChoiceManager strict-majority, tie revote and disconnect rules are unchanged. A tie prompts another round. Late arrivals spectate an already-started choice rather than being silently added to its frozen electorate. The result launches the matching authored Leynard response. Enter and Search both allow sanctum progression.

## 10. Dummy completion and automatic prophecy

The authored battle introduction emits arrival_battle; the coordinator calls the existing Battle/Controller.begin() and records that encounter's battle ID.

Existing battle_finished(id, outcome) is the completion source. Only the matching Arrival encounter with peaceful/victory commits dummy_done and dummy_outcome together. Defeat/cancellation does not complete the story encounter; the party can retry.

The actual controller stays active in END until the host chooses Continue. The coordinator queues the reveal and resumes on state_changed(IDLE), then starts shared prophecy dialogue automatically. It does not poll for battle completion. Loading a save with a finished Dummy and an unfinished prophecy in the sanctum follows the same automatic reveal path.

Current attacks, deterministic seeds/timing, host hit detection, Soul identifiers, HP, command timeout, enemy state dictionaries, ACT requirements and combinations are reused. No new patterns/stats/enemy data were added. The existing displayed Spare option intentionally retains its current internal ID `ignore`. Peaceful and FIGHT victory both remain available.

## 11. Endings and slice boundary

The prophecy graph branches on the host's actual loaded player_count when the counting passage begins:

- 4: Leynard counts four, rejects the mismatch, and asks which person was not supposed to wake.
- 3: exactly three, but that certainty is unsettling.
- 2: someone is missing or the story is breaking.
- 1: humor about being early, late, or bad at being three people.

The final end node sets prophecy_seen and demo_complete together. After shared dialogue closes, every client presents the simple VITAL SOUL / THE ARRIVAL / END OF VERTICAL SLICE overlay. Movement/interactions stop at this boundary. Return to Menu uses existing navigation and clean network shutdown; the host saves completed flags when saving is available.

No Chapter 2, Leynard boss, account system or final art was added. Playtime is a 10–15 minute design target, not a measured result; there are no mandatory waiting timers added for pacing.

## 12. Adaptations to the current architecture

- Reused actual autoload UIDs, JSON node/event format, RoomDefinition catalog, RoomExit, persistent player container, interaction transactions and StateSynchronizer pattern.
- Kept the manually named `chocie_overlay.tscn`; repaired its 40×40 layout using the existing safe-area component, scrolling and 52px choice buttons.
- Added the missing @rpc annotation to ordinary battle commands, which otherwise prevented client FIGHT/ITEM/DEFEND calls from reaching the current host controller.
- Shared dialogue/battle/room transition startup now checks pending ChoiceManager state, including private choices addressed to a client. Release gates prevent a choice's confirm press from becoming an immediate world interaction.
- Kept SaveManager's version-1 JSON, backup/corrupt-save reader and existing host remap. Added an optional `campaign.player_profiles` mapping of existing local profile IDs to host-issued story IDs. It preserves individual history for returning registered clients, including clients joining after load. This is save association metadata, not an account or authority system.
- Old version-1 saves without that mapping remain loadable. Historic nonhost identities in such older saves cannot be safely associated with a fresh client profile; they are retained instead of guessed from names/slots.
- Multiple desktop instances sharing the same profile are not allowed to share individual flags. Use distinct `--profile-slot=1`, `--profile-slot=2`, etc. for persistent development histories. Physical devices already have separate local profiles.
- The initial New/Load overlay prevents the opening or autosave from overwriting a save before the host chooses how to start. Load failures keep the prompt available with the existing SaveManager error.
- The existing Save/Load/menu controls remain present, with comfortable minimum heights. Existing touch movement, battle joystick and keyboard/gamepad input mappings were retained.

## 13. Editor setup and manual verification

No manual node wiring, resource assignment, room registration, autoload setup or project-setting change is required.

To start: run Main, choose Play → Host Game, have any clients Join and mark Ready, then the host starts the session. With only the host, the same lobby supports solo play. Choose Begin new arrival or Load campaign on the startup overlay.

For multiple desktop instances sharing user://, pass a different `--profile-slot=N` after Godot's `--` separator to each process. Keep that slot stable when loading/reconnecting. Existing `--host`, `--join=127.0.0.1`, `--name=` and `--touch-controls` development arguments can be combined with it.

Verification performed here: Godot 4.7.2 headless editor import/parser inspection; JSON parsing and static dialogue-link inspection; review of scene paths, replication properties, signal names and flag writes. A new type-inference parser error was corrected. Final import output contained no parser/resource errors. No game sessions, automated gameplay runs or automated tests were executed.

Manual verification still required:

1. Complete the slice with 1, 2, 3 and 4 instances; check movement, both battle outcomes and the corresponding ending.
2. Inspect Echo with each actor, keep an answer private, retry after another actor finishes, disconnect an eligible actor, and save/reload individual history.
3. Have each active actor attune once; try duplicates, disconnect before completion, join before completion, and join after completion.
4. Exercise a majority tie/revote and a disconnect during the vote.
5. Save/load after the intro, partial resonance, vote, and completed battle; confirm the room and flags restore without duplicate players or replaying completed events.
6. Load a completed slice; confirm the ending appears rather than replaying the intro/battle.
7. Try the existing corrupt-save/backup workflow on a copied save, not the only campaign save.
8. Check narrow/wide landscape screens, safe areas, scrolling choices, mobile battle input and held-input release behavior.
9. Measure real reading/exploration/battle time and adjust authored dialogue or encounter pacing only after that feedback.
