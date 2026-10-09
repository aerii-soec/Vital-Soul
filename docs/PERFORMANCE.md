# Mobile performance — Step 18

Target: 60 FPS, with 30 FPS acceptable on weaker devices. No frame-rate cap was changed. This is a static audit and targeted optimization, not a measured performance result. No automated tests, gameplay sessions, Android builds or benchmarks were run.

## Performance audit

Inspected process/physics callbacks, timers, await barriers, signals, RPC delivery modes, synchronizers/spawners, world and Soul input, battle publishing/determinism, relay forwarding/queues/heartbeats, room replacement, StoryManager, ChoiceManager, dialogue, autosave/profile writes, UI rebuilding, NPC/interactions, touch input, dynamic-node cleanup, texture imports, audio and resource loading.

### Callback audit

| Script | Callback | Result |
| --- | --- | --- |
| `autoload/network_manager.gd` | process | Disabled offline; active connections and pending relay setup retain polling/timeouts. |
| `scripts/player/player.gd` | physics | Disabled when the network input adapter drives movement; offline movement retained. |
| `scripts/network/network_player_input.gd` | physics | Host and owning client only; remote client adapters disabled. |
| `scripts/network/remote_player_smoothing.gd` | process | Retained on clients for visual interpolation; already disabled on host. |
| `scripts/interaction/player_interactor.gd` | physics | Local-player target selection only; host validation and Area2D overlap detection retained. |
| `scripts/battle/battle_controller.gd` | physics | Host active battle phases; clients DODGE input only; stopped IDLE/END. |
| `scripts/battle/battle_arena.gd` | process | Visible DODGE redraw only. Static layout redraws on resize/state changes. |
| `scripts/battle/soul_presentation.gd` | process | Visible interpolation until settled; new destinations wake processing. |
| `scripts/battle/battle_ui.gd` | process | Input-release gate only; countdown uses a 10 Hz Timer. |
| `scripts/dialogue/dialogue_box.gd` | process | Active controlling input-release gate only. |
| `scripts/ui/choice_overlay.gd` | process | Active eligible voter input-release gate only. |
| `scripts/arrival/arrival_overlay.gd` | process | Visible input-release gate only. |
| `scripts/ui/interaction_feedback.gd` | process | Only during temporary notice lifetime. |
| `scripts/world/room_transitions.gd` | process | Host transition timeout only; idle/clients disabled. |
| `scripts/network/relay_multiplayer_peer.gd` | virtual poll | Required transport polling retained; closed peers return immediately. |
| `backend/relay/relay_server.gd` | MainLoop process | Required standalone server socket/session servicing retained, unchanged. |

MainMenu's former pending-state frame polling now uses status signals. NetworkPanel's former frame polling now uses a visible-only 4 Hz Timer. Static NPCs, StoryManager, ChoiceManager and SaveManager have no continuous process callbacks to remove. Touch controls use input events rather than movement process loops; hidden joystick/debug-mouse input handlers are disabled.

## Changes made

### Created files

- `scripts/ui/performance_overlay.gd`
- `scripts/ui/performance_overlay.gd.uid` (Godot-generated script identity)
- `scenes/ui/performance_overlay.tscn`
- `docs/PERFORMANCE.md`

### Modified files in this step

- `autoload/network_manager.gd`
- `autoload/save_manager.gd`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/soul_presentation.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/player/player.gd`
- `scripts/interaction/player_interactor.gd`
- `scripts/network/network_player_input.gd`
- `scripts/network/relay_multiplayer_peer.gd`
- `scripts/world/room_transitions.gd`
- `scripts/dialogue/dialogue_box.gd`
- `scripts/ui/choice_overlay.gd`
- `scripts/arrival/arrival_overlay.gd`
- `scripts/ui/interaction_feedback.gd`
- `scripts/art/world_art_visual.gd`
- `scripts/ui/network_panel.gd`
- `scripts/menus/main_menu.gd`
- `scripts/ui/virtual_joystick.gd`
- `scripts/ui/touch_controls.gd`
- `scenes/menus/main_menu.tscn`
- `scenes/main.tscn`

Godot editor import also updates generated `.godot` metadata. The repository contains earlier/manual changes; a diff against HEAD is not a Step 18 manifest. No project renderer, resolution, filtering, physics rate, frame cap, game rules or backend configuration was changed here.

## Battle hazards

The existing BattleAttackPatterns library now contains an attack-owned Timeline cache. It generates seeded origins once, in the original RNG order, and reuses hazard dictionaries and the active array. Host simulation and visual rendering have separate cache instances. Positive-speed/interval patterns consider a bounded spawn/expiry index range, including boundary neighbors; original age, position and expiry inequalities still decide membership. Unusual nonpositive parameters retain the full-index fallback.

Positions remain functions of seed, index, parameters and absolute attack elapsed time. The host evaluates geometry once per physics tick and reuses it in the existing hit sweeps. Sweep placement/order, cooldown handling, Soul collision radius, damage, warnings and pattern difficulty remain unchanged. The original stateless builder remains available for compatibility. No projectile geometry RPCs or projectile Nodes were introduced.

Arena redraw runs continuously only for visible DODGE phases. Screen transformation is computed once per draw. Original projectile lifetime/offscreen exclusion remains; expanding-ring warning/damage geometry is preserved. Soul movement is drawn by its own controls and does not require redrawing a static command-phase arena. The overlay reads the last rendered hazard count without reconstructing an attack.

Object pooling was unnecessary: hazards already use mathematical drawing, and the current slice has no high-volume temporary effect Nodes. Cached data records avoid repeated allocations without adding a Node pool.

## Networking and multiplayer risks

| Traffic | Existing delivery/rate | Step 18 |
| --- | --- | --- |
| Lobby/ready, commands/ACTs, battle phase/HP/results, story/choices, room transitions/save-relevant state | Reliable event/state traffic | Reliability and host validation retained. |
| World directional input | Unreliable ordered, 30 Hz while moving | Three zero-input retry samples, then silence until movement changes. |
| Soul directional input | Unreliable ordered, 20 Hz while moving | Same bounded zero-input retry behavior. |
| Player position/facing/movement state | Native synchronizer, 0.05-second interval | Retained. |
| Soul positions/attack elapsed | Native synchronizer, 0.05-second interval | Retained. |
| Room revision/state | On-change synchronization | Retained. |

The existing 300 ms missing-input timeout remains the host safety fallback. Suppression avoids indefinite idle-zero traffic; lossy stop delivery and restart timing still require manual network testing. World and Soul authority stay with the host. Client visual interpolation remains enabled. Position streams were already rate-limited and were not switched to a different replication scheme.

Relay packet consumption now advances a queue head instead of shifting the array for every packet. Drained queues clear; partially consumed queues compact periodically; disconnect filters unread packets. Packet formats, bounds, routing, session ownership and backend are unchanged. No duplicate relay/session objects or per-frame heartbeat sends were added.

The existing WebSocket heartbeat remains 10 seconds and application ping 15 seconds. Session close/failure stops the active transport and NetworkManager polling. WebSocket/TCP carries even nominally unreliable gameplay packets reliably: loss can delay subsequent movement/state through head-of-line blocking. Queue bounds prevent unlimited buffering but do not prove latency suitability. Four-player DODGE responsiveness, disconnects and Internet deployment remain unverified. No meaningful RTT metric exists, so the overlay does not display ping.

## Save system

The existing one-shot 1-second autosave debounce is retained: rapid story/interaction/world requests reset one timer and coalesce into one save. Unsafe battle/dialogue/choice/transition/load states defer saving using the existing 1-second retry. Host-owned snapshots, versions, backups, safe writes and corrupt-save handling are unchanged.

Successful manual saves cancel a pending redundant autosave. World exit unbinds the saved world and stops its timer. Unchanged sanitized profile names/settings skip duplicate disk writes. A default-off local developer overlay setting was added without changing campaign/profile format versions.

## UI, NPCs and memory/resources

Dialogue/choice UI skips identical presentations and hidden input gates stop processing. Countdown text updates at 10 Hz and only changes the Label when needed. Network developer controls refresh at 4 Hz while visible. MainMenu connection state is signal-driven. Removed ACT controls leave their container before deferred freeing, avoiding queued duplicates/focus candidates.

Static NPCs remain event-driven. Interaction selection still uses local Area2D overlaps; no whole-room scans were introduced. Optional world-art animations pause while invisible. Touch controls retain their layout, button sizes, reset behavior and modal input locks.

ArrivalWake/Hall/Sanctum and developer rooms were inspected. The room architecture removes and frees replaced rooms, retaining saved dictionaries rather than inactive room trees. Persistent players/spawners remain across transitions; limits remain four players and one active room. Existing player/Soul/control cleanup remains; disconnected Souls also release their cached position entries. Timers are reused rather than recreated on every event/session.

Only small placeholder textures are currently present: the 48×96 player atlas and 56×56 touch button SVGs. Nearest filtering and disabled mipmaps already suit these assets. No art was destructively resized. Future pixel-art imports should avoid oversized atlases and unnecessary mipmaps; review actual compressed/resident memory on target hardware.

There are currently no audio assets/players requiring a streaming subsystem. Future long music should use appropriate streamed resources; short effects can use small samples. Common small player/Soul/UI resources are already reused; rooms load as needed. No full-game/chapter/music preload was added. Dialogue data loads at conversation start, not per frame; the small current data does not justify a new cache subsystem.

## Things intentionally not changed

StoryManager publishes on actual changes, not movement frames. ChoiceManager's voting/disconnect handling is event-driven. Their reliable semantics and private data filtering remain. ACT requirements/outcomes, story/dialogue content, puzzle logic, campaign progress, save semantics and player limit are untouched. No new backend, attack engine, pooling framework, audio system or gameplay feature was added.

## Developer overlay

Disabled by default and restricted to debug builds. Enable **Main Menu → Settings → Show performance overlay (development)**, or pass `-- --performance-overlay` after Godot's launch arguments. The persisted profile setting can disable it again; a command-line override lasts for that launch. Release builds keep it hidden.

Its Timer samples four times per second: FPS, derived frame interval (`1000 / FPS`), engine CPU process time, player count, current room, offline/direct/relay mode, battle active, cached arena hazards and total SceneTree nodes. Derived interval is not a GPU timing measurement. Hazard count reflects the last draw. Controls ignore pointer input and expose no addresses, room codes, tokens or private profile data.

Node count uses [SceneTree.get_node_count](https://docs.godotengine.org/en/stable/classes/class_scenetree.html#class-scenetree-method-get-node-count), not recursive enumeration. Visible-only developer refresh uses [CanvasLayer.visibility_changed](https://docs.godotengine.org/en/stable/classes/class_canvaslayer.html#class-canvaslayer-signal-visibility-changed).

## Mobile risks and recommended device testing

No measured FPS improvement is claimed. Remaining likely risks include four-player host CPU/hit sweeps, translucent expanding-ring overdraw, relay TCP stalls, synchronous save/load/room resource work, future texture/audio growth and thermal throttling. Static review cannot establish real-device memory or frame-time behavior.

Later, manually test weak, mid-range and modern Android devices with 1, 2 and 4 players; cover both device-host and client roles, direct LAN and real Internet relay. Prioritize four-player DODGE phases, comparing deterministic patterns/damage/outcomes across peers. Observe sustained frame times, thermal behavior and memory rather than only short FPS readings.

Also check movement stop/restart under latency/loss (including all zero retries lost and the timeout), interpolation, touch/modal release, dialogue/vote focus, private choices, late join, disconnect/host close, repeated sessions, room transitions, roster/spawn uniqueness, autosave coalescing/unsafe deferral, backups/load recovery and profile persistence. Compare node/memory counts over repeated transitions/battles/sessions for retained objects. Verify the overlay is off by default and absent in release exports. These are recommendations, not executed tests.

## Validation scope

Static code/resource inspection and Godot 4.7.2 headless editor import/parser validation are allowed and used. This does not validate gameplay equivalence, network delivery or mobile performance. Step 19 is outside this change.
