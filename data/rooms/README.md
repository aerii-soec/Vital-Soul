# Room transitions (Step 9)

The three tiny connected rooms are **Test Room ↔ Hall ↔ Lookout**. Use Interact at the outlined north/south exits. Test Room's north exit leads to Hall; Hall connects south to Test Room and north to Lookout; Lookout connects south to Hall. Enter through MainMenu/Host Game (solo or up to four players).

For the offline three-room test, run Main with:

```text
godot --path . -- --room-transitions-test
```

Add `--touch-controls` after `--` for desktop touch debugging. The original `--offline-test` remains the separate legacy movement/interaction room. The room tour uses `scenes/world/offline_world.tscn` and the same World/exit/transition code, with a local Player instead of ENet player spawning.

## Reusable structure

`scenes/world/room.tscn` supplies floor/walls, camera, Objects, StateSynchronizer and named `Entries/default`, `Entries/north_entry`, `Entries/south_entry` markers. Markers use `RoomEntry`, with editable facing and party spacing. Four slots receive separate positions around the selected marker, facing away from the exit. Legacy SpawnPoints are retained for compatibility.

World keeps persistent **Players**, replaces **Rooms**, and uses separate MultiplayerSpawners for each. A `RoomDefinition` resource maps an approved room ID to a PackedScene in World's `room_definitions` array. The initial room uses `room_scene`/`initial_room_id`. To add a room, inherit the Room scene and add it to the catalog. No client-supplied resource path is loaded.

Place reusable `scenes/world/objects/room_exit.tscn` instances under Objects. Configure a unique `interaction_id`, `destination_room`, and `destination_entry`. The normal generic interaction system selects the exit and the host validates the actor's identity, overlap, range, line of sight, revision and current room generation before executing it. One valid exit moves the whole party; players do not split across major rooms.

## Transition protocol

The persistent World/Transitions node coordinates these host-owned phases:

1. Lock gameplay, release touch controls and fade everyone to black. Wait for each loaded peer's matching fade acknowledgement.
2. Cache the departing room's interactable active/revision state, despawn it, and spawn the approved destination with a unique generation/name. Reposition existing Player nodes at named slot arrivals. Wait until clients have the room and avatar nodes installed.
3. Clear remote visual interpolation buffers, fade everyone back in, and wait for matching fade acknowledgements before releasing gameplay. Held actions must be released before local gameplay resumes.

Players are never respawned simply because a room changes. Names, peer/input authority, roster slots, campaign player IDs, StoryManager state and the ENet session remain intact. The controller does not change the SceneTree's main scene or reset autoloads. Reliable RPCs carry transition events/arrival positions; normal movement still uses MultiplayerSynchronizer. Simultaneous exits and stale requests from a previous room generation are rejected.

The fade is a full viewport CanvasLayer (70), with editable duration (default 0.18 seconds), above gameplay/UI and scalable to phone aspect ratios. Networking continues; the SceneTree is not paused. The host also enforces the input lock, regardless of incoming client movement.

New peers joining during fade-out, loading or fade-in are enrolled in the current transition. After a completed transition, late joiners receive the current room/entry and live synchronized object/story state. A departing peer is removed from barriers. An unresponsive client is disconnected after eight seconds in a phase rather than holding the party indefinitely; a host-side loading failure closes the session. Returning to menu during a fade follows normal clean teardown.

`transition_started(generation)` and `transition_finished(room_id, spawn_entry)` are local coordinator signals for future presentation/gameplay hooks. World-changing handlers must run on the host. Visited room state is cached for the current World lifetime, including collected objects and door/switch state; newly added mutable objects must configure their normal Room StateSynchronizer properties. Disk persistence and independent player room travel are outside this step.

## Verification

```text
godot --headless --path . --script res://tests/room_transition_test.gd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\run_room_transition_tests.ps1
```

The focused test covers actual exits, all three rooms, named/default markers, persistent Player/story state, cached room state, fades, held-input protection and completion signals. The ENet test covers four peers, slower fades, joins during fade-out/fade-in, simultaneous requests, preserved node instances/authority/names/flags, stale-generation rejection, disconnect/rejoin, round-trip state restoration and host shutdown during fade. Physical mobile-device testing has not been performed.
