# Vital Soul

Current battle commands: **FIGHT / ACT / GAMBLE / MERCY**. Step 26 replaces the
old practice item with a host-authoritative three-reel Gamble. It costs one turn;
there is no inventory, shop, currency or consumable stock. See
[the current system report](docs/BATTLE_GAMBLE.md) and
[Step 26 file inventory](docs/STEP_26_FILES.md).

**Touch movement** — Open **Settings → Controls → Movement** from the main menu
or pause menu. Joystick is the default. Choose **Pad** to move up, down, left
or right in the world and during dodges. Slide between arrows to turn, or
release or return to the center to stop. Movement side, size and opacity
apply to both controls. The game saves the choice in your local profile.

Bright and dark frames mark damage to an enemy or Soul. Heavy attacks briefly
shake the arena when they go live. The controls stay still.

The foundation notes below preserve earlier development history and may describe
retired prototype behavior.

## Historical foundation notes


Godot 4.7, GDScript only, 2D pixel-art RPG foundation. Android first; iOS later.
F5 opens MainMenu. Step 10 adds the host-authoritative Dummy battle foundation, command turns and practice soul movement. Final attack patterns and the full story are not implemented.

## Play and lobby
1. Choose Play, enter a player name, then Host Game in one instance.
2. Choose Join Game in up to three other instances. For the same computer use 127.0.0.1, port 7000; on LAN use the host's IP and the same UDP port.
3. The Lobby lists names, Ready/Not ready, HOST, and a local (You) marker. The host is automatically ready.
4. Every client must choose Ready. Only the host sees Start Game, and the host can start only when all connected players have registered and are ready. A solo host can start immediately.
5. Start Game loads the existing test room for every peer. The host waits for all world-loaded acknowledgements before spawning Players.
6. Return to Menu disconnects cleanly. Leaving as host returns all clients to MainMenu. Connection errors and timeouts also return to MainMenu with a message.

The ENet session allows a host plus three clients. Full sessions reject a fifth participant.
Joins/rejoins in the lobby begin unready. A peer joining an already running game enters its current world directly, provided the four-player session has space. Existing players keep playing while the joiner loads.
The development connection timeout is eight seconds. No room codes, Internet matchmaking, or host migration is implemented.

Settings contains a functional Show touch controls on desktop option. It persists with the name/IP/port in user://settings.cfg.
Quit is shown on desktop and hidden on mobile/web. Closing a desktop window follows the same clean-disconnect path.
Menu and lobby buttons are at least 44-48 logical pixels high. Containers respond to viewport aspect changes and mobile safe-area padding; the roster scrolls if available height is reduced.
Touch gameplay controls stay hidden in MainMenu/Lobby, including in debug mode.

## Development commands
Run each command in a separate game process (replace godot with your executable):
```text
godot --path . -- --host --name=Host --port=7000
godot --path . -- --join=127.0.0.1 --name=Guest --port=7000
```
Both commands enter the lobby; they do not bypass Ready/Start.
Add --touch-controls after -- to enable mouse testing of the joystick/buttons in gameplay.
For the original offline movement room, use F6 on scenes/world/test_room.tscn or run with --offline-test.

## Architecture and authority
- NetworkManager is the autoload for ENet session lifecycle, the authoritative lobby roster, Ready requests, start permissions, scene-loading acknowledgements, and teardown.
- LobbyPlayer is a small RefCounted model with peer_id, display_name, slot, is_host, is_ready, and is_registered. The roster is Array[LobbyPlayer]; plain dictionaries appear only at RPC/spawn boundaries.
- The host assigns identity from the actual RPC sender. Clients submit their name once and can request changes only to their own ready state. Names are trimmed, limited to 20 characters, and stripped of control characters.
- Only the host publishes reliable roster snapshots or initiates game loading. Spawning waits until every connected player acknowledges their gameplay world; acknowledgements are deduplicated by peer ID.
- network_world.tscn owns the host-authoritative MultiplayerSpawner. Players use the lobby slot/name, and disconnected Players despawn automatically. Duplicate spawn requests are ignored.
- The Player body and StateSynchronizer belong to the host (peer 1). Each Player's NetworkInput node belongs to its assigned peer, so only that peer reads its local keyboard/gamepad/touch adapter.
- Client movement intent is sent at 30 Hz on an unreliable-ordered RPC. The host verifies ownership and finite values, caps vector magnitude, simulates collisions, and stops stale input after 0.3 seconds.
- StateSynchronizer sends only position, last_facing_direction and movement_state at 20 Hz. Clients render host state. Client visuals interpolate with a configurable 100 ms buffer; authoritative collision positions remain exact. No client prediction is implemented.
- Client-to-client relay is disabled; all lobby/input requests go to the host and all state comes from it.
- Main composes screens/worlds and connects navigation signals. Menu scripts do not implement ENet or movement logic.

## Player, input and display
Player is a CharacterBody2D with AnimatedSprite2D, body collision, InteractionArea, and NameLabel.
movement_speed, display_name, and input_source_path are editable. Movement is eight-directional, capped at unit magnitude with analog speed preserved.
Facing persists at idle. Four-direction idle/walk art uses the dominant axis, with vertical winning ties.
Player uses floating top-down motion, disabled platform carrying, and no idle movement/recovery; bottom contact cannot turn another player into a moving floor.
Original placeholder frames provide all eight directional idle/walk animations. InteractionArea uses mask 2. In the network test room, Interact requests a nearby door, switch, or collectible; the host validates and applies the action.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| move_up/down/left/right | WASD and arrow keys | D-pad and left stick |
| interact | E or Enter | Bottom face button |
| cancel | Escape or X | Right face button |
| action | Space or Z | Left face button |
| pause | Escape or P | Start |

Each instance controls one local player. Typing in a menu field does not move a Player.
The reusable touch overlay has a bottom-left joystick, bottom-right Interact/Action buttons and top-right Pause button, with multiple-finger support.
Buttons use the existing actions; analog joystick state is combined independently to avoid clearing held keyboard/gamepad input on thumb release. Interact now controls synchronized world objects in the test room.
Hide, resize, focus loss, suspension or touch cancellation releases touch state. Action/Pause still emit input only; gameplay for them remains for later steps.

Display: 640x360 base, landscape, Compatibility renderer on desktop/mobile, nearest texture filtering, viewport stretch, expand aspect, integer scaling.
Expanded aspect can expose extra world area; integer scaling may leave borders. Android export has INTERNET permission enabled for ENet.

## Validation
```text
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/lobby_ui_test.gd
godot --headless --path . --script res://tests/player_movement_test.gd
godot --headless --path . --script res://tests/player_collision_test.gd
godot --headless --path . --script res://tests/touch_controls_test.gd
```
Windows multi-instance integration suite:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/run_multiplayer_tests.ps1 -GodotPath "D:\godot\Godot_v4.7.2-stable_win64_console.exe"
```
The execution-policy override applies only to the test process. The runner starts hidden local Godot instances on a random loopback UDP port and closes only its own test instances.
It checks lobby names/UI, host indicators, Ready toggles, start rejection, disconnect/rejoin, the four-player limit, loading handshakes, player authority, keyboard/touch ownership, facing/idle/position replication, stale/spoofed input, despawns, host shutdown, and session restart.
The UI test checks Settings persistence using an isolated temporary preferences file, landscape/safe-area layout, solo hosting/start, names and menu teardown.
Test logs/state snapshots are retained in the temporary directory printed by the runner. Physical Android/LAN hardware and adverse network conditions remain untested.

## Files created in Step 4
- scripts/data/lobby_player.gd: structured player model and wire conversion.
- scripts/menus/main_menu.gd and scenes/menus/main_menu.tscn: Play, Host/Join, Settings and supported Quit.
- scripts/menus/lobby.gd and scenes/menus/lobby.tscn: roster, readiness, host-only Start and menu return.
- scripts/ui/lobby_player_row.gd and scenes/ui/lobby_player_row.tscn: reusable player display row.
- scripts/ui/mobile_safe_area.gd: shared responsive safe-area padding.
- tests/lobby_ui_test.gd: menu, Settings, responsive layout and solo-start checks.

## Existing files modified in Step 4
- autoload/network_manager.gd: authoritative typed roster, registration/readiness RPCs, start/load handshake and cleanup.
- scripts/main.gd and scenes/main.tscn: MainMenu/Lobby/gameplay navigation and clean Quit.
- scripts/network/network_world.gd: spawn the named roster after every world loads.
- scripts/ui/network_panel.gd and scenes/ui/network_panel.tscn: former development connection panel becomes a gameplay Return to Menu control.
- scripts/ui/touch_controls.gd: enable gameplay controls only during gameplay.
- tests/multiplayer_peer_test.gd and tests/run_multiplayer_tests.ps1: lobby-first multi-instance checks and gameplay regressions.
- tests/touch_controls_test.gd: explicitly opens the offline room instead of assuming F5 starts gameplay.
- README.md: current usage, architecture and file list.

Godot generates .gd.uid metadata for new scripts and updates its .godot/ cache during validation. No new autoloads or display/input settings were needed in Step 4.

## Step 5: World and Room synchronization
Start a session through the lobby. The room contains a closed door in a partition, a switch to its left, a collectible above the spawns, and a sign toward the upper left.
Move close to an object with the forward InteractionArea overlapping its hitbox. A small Interact prompt appears above your Player. Press E/Enter, the bottom gamepad face button, or mobile Interact. Facing matters for objects behind you.
Door and switch interactions toggle the linked door/switch together. The door cannot close while a player's body occupies its opening.
Interact with the collectible to collect it once. It disappears, but its collected flag remains in the room so late joiners also see it as collected.
State resets when the host starts a new session. There is no inventory award, save system, story progression, or room-transition system yet.

### Reusable structure
- world.tscn is the reusable World composition: Rooms, Players, RoomSpawner, and the player MultiplayerSpawner. The exported room_scene and initial_room_id choose its initial room.
- network_world.tscn configures that World with sync_test_room.tscn. Main's existing NetworkWorld path stays stable for RPCs.
- room.tscn is the reusable Room foundation: geometry/collision, Objects, four SpawnPoints, Camera2D, and a room StateSynchronizer.
- sync_test_room.tscn derives from Room and adds the three interactable scenes and their replication configuration.
- test_room.tscn derives from the same Room and preserves the original offline movement test (F6 / --offline-test).
- RoomController registers generic Interactable components recursively and coordinates synchronous transactions. World networking checks the RPC sender, loaded-player identity, host InteractionArea overlap, distance, line of sight, cooldown and state revision before dispatching an interaction.
- DoorInteractable, SwitchInteractable and PickupInteractable provide placeholder visuals and an active flag. The old WorldInteractable class name is a generic legacy alias; no kind-based dispatch remains.

### Replication and late joins
Room StateSynchronizer replicates the three active flags and their state revisions using reliable on-change replication, including current values in spawn state.
Player StateSynchronizer still owns position, facing and movement state at 20 Hz. There are no per-frame position/object-state RPCs; movement intent remains bounded at 30 Hz and interactions send one reliable request per press.
The host alone owns Room, objects, Player bodies and both spawners.
Room/player synchronizers begin with public visibility disabled. The host reveals them only to peers whose World/spawner paths are loaded.
Late joiners register their name, load World, then acknowledge readiness. The host reveals the existing Room/Players with current spawn properties and creates the joining Player once.
A late join does not restart existing Players or reset object state. Unresponsive loading peers time out; duplicate acknowledgements and spawn requests are ignored.

RemoteSmoothing buffers host position snapshots and interpolates sprite/name-label offsets each render frame. It never writes to replicated body positions or changes host collision decisions.
It snaps large teleports (over 96 pixels) instead of streaking across the room, and holds the last snapshot when the buffer runs out rather than predicting past obstacles.
The 100 ms interpolation delay is editable on network_player.tscn's RemoteSmoothing node. This prototype still has normal client input latency and no prediction/reconciliation.

### Step 5 files created
- scenes/world/world.tscn and scenes/world/room.tscn: reusable World/Room structure.
- scenes/world/sync_test_room.tscn: synchronized test room and on-change state configuration.
- scenes/world/objects/door.tscn, switch.tscn, collectible.tscn: reusable placeholder object scenes.
- scripts/world/room.gd: spawn points, nearest-object lookup and authoritative interaction rules.
- scripts/world/world_interactable.gd: object state, collision and presentation.
- scripts/network/remote_player_smoothing.gd: client visual snapshot interpolation.

### Step 5 existing files modified
- autoload/network_manager.gd: in-progress joins, per-peer loaded acknowledgement, loading timeout and visibility lifecycle signals.
- scripts/network/network_world.gd: room spawning, loaded-peer visibility, late-player spawning and validated interaction requests.
- scenes/world/network_world.tscn: configures the reusable World with the synchronized room.
- scenes/world/test_room.tscn: inherits the shared Room and retains offline Player spawning.
- scenes/player/network_player.tscn: adds RemoteSmoothing and gated synchronizer visibility.
- scripts/network/network_player_input.gd: local Interact intent; replica visuals now belong to RemoteSmoothing.
- scripts/player/local_player_input.gd: shared Interact-action polling with GUI focus exclusion.
- tests/multiplayer_peer_test.gd and tests/run_multiplayer_tests.ps1: concurrent movement/interpolation, state convergence, distance rejection, one-time pickup, occupied-door rules, door collision/passage, and late-join state checks.
- README.md: updated usage, architecture and file list.

The ENet integration suite passed all world-state/late-join checks alongside lobby, movement ownership, session capacity and teardown checks, with no Godot errors.
Godot generates .gd.uid metadata for new scripts and updates its .godot/ cache. Project settings were unchanged in Step 5.

## Step 6: Generic interaction system
Player's Interactor reads its InteractionArea overlaps. InteractionHitbox components resolve their owning Interactable through a configurable NodePath, so object names and nesting do not affect discovery.
Selection considers eligibility, priority, facing alignment and distance, uses stable IDs for ties, and keeps the current target within a small hysteresis margin to prevent flicker.
The local Player alone displays an indicator and reads Interact input. Disabled, hidden, collected, occluded, removed, or out-of-range targets are cleared. Removing an object unregisters its ID from the room.

Sign, switch, door and pickup are reusable test scenes. The sign displays simple local text with a Close button / Cancel action. It blocks only the reader's local controls; other peers continue playing.
Door/switch links are configured with linked_state_paths in the room scene, not with specific object names in controller code.
Standalone offline Room scenes use the same generic interaction handlers. Multiplayer mutations always go through the host.

### Extending an interactable
Use Interactable as the interface-style base. Assign a unique nonempty interaction_id within its room and add an Area2D with the InteractionHitbox script, collision layer 2, and interactable_path pointing to the component.
Override can_interact(), get_prompt(), affects_world_state(), execute_local() or execute_authoritative() as appropriate.
- NPCs/signs can provide local read-only text or UI with execute_local() and affects_world_state() returning false.
- Doors, switches and other toggled objects can extend StatefulInteractable and configure optional linked_state_paths.
- Pickups extend PickupInteractable for one-time collection; custom objects can define their own authoritative handler.
- Presentation and collision child names are contracts of individual prefab subclasses; targeting and transaction code do not branch on scene names or object kinds.

Authoritative handlers receive an InteractionContext containing the host's actor and player list and return an InteractionResult. They must remain synchronous: validate first, then commit without awaits.
Add only the important mutable properties and revision metadata to that room's StateSynchronizer configuration. Do not replicate interaction targets, UI, Node references, or entire objects.

### Conflict prevention
Each world-changing request includes the state revision observed by the caller.
The host independently checks its Player InteractionArea, range, line of sight, target ID, loaded-player identity and cooldown. Client-supplied identities and positions are never accepted.
RoomController rejects a request whose revision is stale. A successful handler increments the revision of every linked transaction participant in the same call.
Thus concurrent requests for one switch, or for a door and its linked switch, commit one result for the observed revision instead of toggling twice or leaving linked states inconsistent.
Pickup collection remains idempotent. State and revision changes replicate together, and late joiners receive the current revisions with object state.
Rejected world actions give private lightweight feedback to their requester; sign text is local read-only UI and does not broadcast dialogue.

### Step 6 created files
- scripts/interaction/interactable.gd: generic interface-style base.
- scripts/interaction/interaction_hitbox.gd: configurable Area2D-to-component adapter.
- scripts/interaction/player_interactor.gd: detection, target scoring, indicator and local input dispatch.
- scripts/interaction/interaction_context.gd and interaction_result.gd: typed handler context/result.
- scripts/interaction/stateful_interactable.gd: atomic linked-state handler.
- scripts/interaction/door_interactable.gd, switch_interactable.gd, pickup_interactable.gd and sign_interactable.gd: reusable implementations.
- scenes/world/objects/sign.tscn: test sign.
- scripts/ui/interaction_feedback.gd and scenes/ui/interaction_feedback.tscn: local sign panel and request feedback.
- tests/interaction_test.gd: Area2D detection, priority, indicator lifecycle, renamed/nested objects, removal, occlusion and generic offline transactions.

### Step 6 modified files
- scenes/player/player.tscn: Interactor and small InteractionIndicator.
- scripts/player/local_player_input.gd: suppress input while local sign feedback is open.
- scripts/network/network_player_input.gd: movement transport only; interaction input lives in Interactor.
- scripts/network/remote_player_smoothing.gd: smooth the local prompt with avatar presentation.
- scripts/network/network_world.gd: generic versioned interaction requests, host reach checks and private result notices.
- scripts/world/room.gd: typed registry and generic revision-checked transaction dispatch.
- scripts/world/world_interactable.gd: replaces the former kind-based implementation with a generic legacy class alias.
- scenes/world/objects/door.tscn, switch.tscn and collectible.tscn: generic subclass/hitbox components.
- scenes/world/sync_test_room.tscn: sign, configured links and revision replication.
- scripts/main.gd and scenes/main.tscn: shared local feedback UI and navigation cleanup.
- tests/multiplayer_peer_test.gd and tests/run_multiplayer_tests.ps1: sign ownership, indicators, facing-aware pickup and same/mixed-object conflict checks.
- README.md: current interaction architecture and file list.

Run the new focused test with:
```text
godot --headless --path . --script res://tests/interaction_test.gd
```
The complete ENet suite now also checks that two clients using the same observed revision produce exactly one transition for both same-object and door/switch conflicts, with identical state/revisions on all peers.
No full NPC dialogue/story system, inventory awards, matchmaking, or new project settings were added in this step. Physical mobile-device testing remains outstanding.

## Step 7: data-driven dialogue

Approach the Guide near the top-center of either test room and press Interact. The short sample supports speaker/text lines, choices, party-size branches, story variables, repeat greetings and completion events. [Dialogue authoring and authority documentation](data/dialogue/README.md) describes the schema, API, scope rules and tests.

Shared dialogue is host-controlled and visible to the whole loaded party. Its initiator controls Continue/choices; the host takes over if the initiator disconnects. Reliable versioned requests prevent duplicate/stale transitions. Late joiners receive the current conversation and story variables. World movement/interactions are blocked by the host throughout a shared conversation.

Private dialogue uses a separate local session/variable store. Toggle `shared_dialogue` on an NPC to select its scope. Completion events from shared sessions fire on the host only. Story variables currently last for the session, with no save-game persistence.

DialogueBox provides wrapped 18-pixel body text, tap-to-continue, 44-pixel minimum touch buttons, scrollable content, keyboard/gamepad focus and mobile safe-area padding. Gameplay touch controls are hidden while reading, and held actions must be released before gameplay resumes. No full story, combat or matchmaking was added.

### Step 7 created files

- `autoload/dialogue_manager.gd`: shared/private sessions, authoritative story state, versioned RPCs, late-join state, input locks and completion signals.
- `scripts/dialogue/dialogue_definition.gd`: JSON validation, typed beat/choice models and condition evaluation.
- `scripts/dialogue/dialogue_session.gd`: graph progression, filtered choices and variable writes.
- `scripts/dialogue/dialogue_npc.gd`: generic interaction-to-dialogue adapter with configurable data/scope.
- `scripts/dialogue/dialogue_box.gd` and `scenes/dialogue/dialogue_box.tscn`: reusable mobile dialogue view/input.
- `data/dialogue/guide.json`: small branching sample, including three/four-player conditions.
- `data/dialogue/README.md`: authoring, callbacks, multiplayer behavior and verification instructions.
- `scenes/npc/guide.tscn`: placeholder NPC reused in both test rooms.
- `tests/dialogue_test.gd`: graph, NPC/UI, aspect-ratio, input, scope and completion checks.
- `tests/run_dialogue_multiplayer_tests.ps1`: real four-instance ENet dialogue integration checks.
- Godot-generated `.gd.uid` sidecars accompany new scripts.

### Step 7 modified files

- `project.godot`: registers DialogueManager after NetworkManager.
- `export_presets.cfg`: includes `*.json` in the Android resource export.
- `scripts/main.gd` and `scenes/main.tscn`: compose DialogueBox, clear sessions on navigation, and disable gameplay touch controls during dialogue.
- `scripts/player/local_player_input.gd`: dialogue-aware local input blocking.
- `scripts/network/network_player_input.gd`: host-enforced movement blocking.
- `scripts/network/network_world.gd`: reject world interactions while shared dialogue is active.
- `scripts/interaction/player_interactor.gd`: suppress repeated local interactions while dialogue/input locks are active.
- `scenes/world/test_room.tscn` and `scenes/world/sync_test_room.tscn`: add Guide instances; synchronize its interaction revision in the network room.
- `tests/multiplayer_peer_test.gd`: dialogue commands/state for the integration runner.
- `README.md`: Step 7 usage, architecture and complete file list.

Dialogue graph/UI tests, the four-instance dialogue suite and existing movement/touch/interaction/multiplayer regressions pass. A temporary Android resource pack includes `guide.json`, and the dialogue tests also pass from that pack. These are desktop checks; physical Android/iOS testing remains outstanding.

## Step 8: campaign state and flags

`StoryManager` is the sole owner of shared campaign variables. It supports booleans, integers and strings, separates global party variables from per-player variables, validates batched writes, checks dialogue-style conditions and emits detailed change signals. Clients receive reliable snapshots on changes and joins; there is no client RPC for arbitrary story writes. `DialogueManager.story_variables` is now a compatibility snapshot getter, and its old setter delegates to StoryManager.

Use host-issued `LobbyPlayer.player_id` for per-player state. ENet `peer_id`, display name and player slot are not campaign keys. A separate private resume credential restores the same player ID on reconnect to the running host, even after a different player occupies the old slot. Disconnected players' flags remain in host campaign state. Identities/credentials and campaign state currently live in memory; new hosting sessions start a new campaign, and process restart/save-game persistence is outside this step.

Approach the Guard at `(160, 220)` in either test room. Its JSON dialogue demonstrates initiator-scoped flags, global basement/chapter/string writes and a global-condition-gated key choice. The existing Guide sample still works. No physical basement/story chapter was built; these are state examples.

See [StoryManager API, identity rules and examples](data/story/README.md) and [dialogue authoring](data/dialogue/README.md).

### Step 8 created files

- `autoload/story_manager.gd` and its `.uid`: centralized state, signals, conditions, validated writes and authoritative replication.
- `data/story/README.md`: API examples and campaign/identity lifetime.
- `data/dialogue/guard.json`: short scoped-story dialogue example.
- `scenes/npc/guard.tscn`: configurable NPC using the existing generic dialogue adapter.
- `tests/story_test.gd` and its `.uid`: type/scope/signals, defensive snapshots, atomic validation, conditions and dialogue integration tests.

### Step 8 modified files

- `project.godot`: autoload order is NetworkManager, StoryManager, DialogueManager.
- `autoload/network_manager.gd`: campaign identity assignment, private reconnect credentials and peer-to-story-ID lookup.
- `scripts/data/lobby_player.gd`: structured `player_id` in roster records/wire format.
- `autoload/dialogue_manager.gd`: shared dialogue reads/commits StoryManager state; dialogue resets leave campaign ownership with StoryManager; initiating campaign identity is retained when the dialogue driver changes.
- `scripts/dialogue/dialogue_definition.gd`: global/player condition namespaces and integer-normalized writes; unqualified legacy writes and `story.*` conditions still work.
- `scripts/dialogue/dialogue_session.gd`: collects pending story writes while advancing the graph.
- `scripts/main.gd`: reset campaign state when returning to the menu.
- `scenes/world/test_room.tscn` and `scenes/world/sync_test_room.tscn`: Guard instances and synchronized Guard interaction revision.
- `tests/story_test.gd`, `tests/dialogue_test.gd`, `tests/multiplayer_peer_test.gd` and `tests/run_dialogue_multiplayer_tests.ps1`: state API, shared dialogue, stable reconnect identity, slot reuse and client-write rejection checks.
- `data/dialogue/README.md` and `README.md`: updated state ownership and current usage.

```text
godot --headless --path . --script res://tests/story_test.gd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\run_dialogue_multiplayer_tests.ps1
```

## Step 9: room transitions

Three connected test rooms now form Test Room ↔ Hall ↔ Lookout. Use Interact at the north/south exits. Host Game can run solo or with a party of up to four. For the offline tour, run `godot --path . -- --room-transitions-test` (add `--touch-controls` for desktop touch debugging). See [room setup, authority and tests](data/rooms/README.md).

World retains Player nodes and the multiplayer session while its host-owned RoomSpawner replaces rooms. Named `default`, `north_entry` and `south_entry` markers provide spaced party arrivals. The transition coordinator waits for matching fade/load acknowledgements, freezes gameplay on the host, enrolls late joiners and removes disconnected peers from barriers. Room generations reject old interaction requests. StoryManager/campaign IDs remain unchanged, and visited rooms retain interactable state for the World lifetime.

### Step 9 created files

- `scripts/world/room_definition.gd`: approved room catalog Resource.
- `scripts/world/room_entry.gd`: named Marker2D arrivals, facing and slot spacing.
- `scripts/world/room_exit.gd` and `scenes/world/objects/room_exit.tscn`: generic exit interaction and destination configuration.
- `scripts/world/room_transitions.gd`: persistent host-controlled transition barriers, fades, late joins, timeouts and input locks.
- `scripts/ui/room_fade.gd` and `scenes/ui/room_fade.tscn`: reusable full viewport fade UI.
- `scenes/world/hall.tscn` and `scenes/world/lookout.tscn`: two small rooms connected to the existing test room.
- `scenes/world/offline_world.tscn`: offline tour using the same room catalog/coordinator.
- `data/rooms/README.md`: room authoring, networking protocol and usage.
- `tests/room_transition_test.gd` and `tests/run_room_transition_tests.ps1`: focused offline and real ENet checks.
- Godot-generated `.gd.uid` sidecars accompany new scripts.

### Step 9 modified files

- `scripts/world/room.gd` and `scenes/world/room.tscn`: named entries, room generations and interactable state capture/restore.
- `scripts/network/network_world.gd` and `scenes/world/world.tscn`: persistent transitions, catalog lookup, room spawning/replacement, avatar arrival handling and generation-checked interaction RPCs.
- `scenes/world/network_world.tscn`: exported Hall/Lookout catalog.
- `scenes/world/sync_test_room.tscn`: north exit to Hall and updated test-room hint.
- `scripts/player/player.gd`: initialize facing from supplied spawn direction.
- `scripts/player/local_player_input.gd` and `scripts/network/network_player_input.gd`: local/host movement locks during transitions.
- `scripts/network/remote_player_smoothing.gd`: clear interpolation on room teleports.
- `scripts/main.gd`: offline room-tour launch and shared modal/touch visibility handling.
- `tests/multiplayer_peer_test.gd`: transition commands, instance IDs and room-aware snapshots.
- `README.md`: current step, usage and file list.

No autoloads or project settings were changed in Step 9. Room-tour/ENet tests and existing gameplay regressions pass with no Godot errors. Physical Android/iOS testing remains outstanding.

## Step 10: battle foundation

Interact with Dummy at `(100, 150)` in Test Room to start a shared practice battle for the loaded party. The host runs START → command selection → action resolution → enemy attack → dodge → evaluation → next turn/end. FIGHT, ACT, ITEM and DEFEND have simple prototype behavior; the dodge arena intentionally has no bullets or final attack patterns. The offline shortcut is `godot --path . -- --battle-test --touch-controls`.

Battle logic uses typed models and an authoritative controller, with separate enemy/arena/soul/UI presentation. World avatars, campaign state and the multiplayer session remain intact. Clients request only their own command/dodge intent; the host controls health, actions, phases, victory/defeat and battle closure. Disconnects remove pending actors; late joiners spectate until the next encounter. See [battle rules, scene structure, authority and tests](data/battle/README.md).

### Step 10 created files

- `scripts/battle/battle_model.gd` and `battle_participant.gd`: pure rules and minimal typed participant state.
- `scripts/battle/enemy_definition.gd` and `data/enemies/dummy.tres`: small Dummy data Resource.
- `scripts/battle/battle_controller.gd`: host timing, validated requests, damage/result authority and lifecycle.
- `scripts/battle/soul_state_transport.gd`: dedicated position-only synchronizer root.
- `scripts/battle/battle_view.gd`, `battle_ui.gd`, `battle_arena.gd`, `enemy_presentation.gd` and `soul_presentation.gd`: separate presentation/input, safe-area UI and visual interpolation.
- `scenes/battle/battle.tscn`, `battle_layout.tscn` and `soul.tscn`: reusable Battle/EnemyPresentation/BattleArena/Players/Souls/BattleUI composition.
- `scripts/battle/battle_encounter.gd` and `scenes/npc/dummy_encounter.tscn`: generic validated world interaction for Dummy.
- `tests/battle_test.gd` and `tests/run_battle_tests.ps1`: focused model/UI and four-peer ENet checks.
- `data/battle/README.md`: usage, prototype rules, extension hooks and authority model.
- Godot-generated `.gd.uid` sidecars accompany new scripts.

### Step 10 modified files

- `scenes/world/world.tscn`: persistent Battle instance.
- `scripts/network/network_world.gd`: Battle reference and overworld interaction lock.
- `scripts/world/room_transitions.gd`: block room changes during an active battle.
- `scripts/player/local_player_input.gd` and `scripts/network/network_player_input.gd`: local and host-enforced overworld input locks.
- `autoload/dialogue_manager.gd`: prevent dialogue overlapping active battles.
- `scripts/main.gd`: battle-aware gameplay touch visibility and offline battle demo shortcut.
- `scenes/world/sync_test_room.tscn`: Dummy encounter instance and interaction revision replication.
- `tests/multiplayer_peer_test.gd`: battle commands, state/position snapshots and completion observations.
- `README.md`: current step, usage and complete file list.

No project settings or autoload registrations were added in Step 10. Battle/model/UI/ENet tests, Compatibility rendering checks and existing gameplay/room/multiplayer regressions pass. Physical mobile testing remains outstanding. No later step, final attack patterns or complicated RPG stats were implemented.


## Authorship and notices

Vital Soul is created and developed by Aerii. © 2026 Aerii. All rights reserved.
This covers Aerii-owned original material only. See COPYRIGHT.txt,
LICENSE_VITAL_SOUL.txt, AUTHORS.md and THIRD_PARTY_NOTICES.md.
Main menu > Credits / About provides build identification and engine licenses.
