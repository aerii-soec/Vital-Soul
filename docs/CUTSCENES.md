# In-world cutscenes

`CutsceneDirector` is a persistent child of the existing ArrivalWorld, not another autoload, room loader, dialogue manager or battle loader. `LeynardArc` owns only the Chapter 1 trigger/outcome decisions. `leynard_sequences.gd` contains the scene-specific sequence dictionaries; all spoken content remains in existing-format DialogueManager JSON.

## Author a sequence

Every `run()` automatically fades the world to black on entry using the existing RoomFade. Initial quiet/party/camera/effect/face/flags setup happens under the cover. The scene fades back in before the first wait, movement, dialogue, choice, or other visible beat, so staging does not pop into view. Setup-only sequences also reveal when complete. Explicit authored fade steps take over after the entry cover. Entry fades use RoomFade's configured duration and the existing reliable presentation events for all connected players; snapshots restore both black and revealed states for late joins. Existing abort/menu cleanup releases the cover.

Return `Array[Dictionary]` from a small scene-specific GDScript. Supported step kinds:

| Kind | Fields / purpose |
| --- | --- |
| wait | seconds; pause between visual beats |
| move | actor, marker, seconds; move a Node2D actor to a named Marker2D |
| face | actor, direction; use directional SpriteFrames when present, existing idle/flip fallback otherwise |
| party | stage existing players at CinematicMarkers/Party0 through Party3 and face them upward |
| camera | position; integer-rounded camera position, no zoom change |
| effect | actor, level; call the small pulse/flash presentation interface |
| quiet | enabled; duck existing ambience without changing its stream/user bus volume |
| dialogue | file; existing DialogueManager shared JSON, host drives advancement |
| choice | id, prompt, options, key; existing ChoiceManager majority transaction |
| flags | values; host StoryManager global writes |
| fade | out; use the existing room fade presentation |

Example:

```gdscript
var steps: Array[Dictionary] = [
    {"kind": "move", "actor": "Objects/Guide", "marker": "CinematicMarkers/Panel", "seconds": 0.8},
    {"kind": "wait", "seconds": 0.5},
    {"kind": "dialogue", "file": "res://data/dialogue/chapter1/example.json"}
]
if await cinematic.run(steps):
    cinematic.finish()
```

Actor/marker paths are relative to `world.current_room`, not the room's generated network node name. Keep actors under the Y-sorted Objects container. Only NPC roots move; custom SpriteFrames are never replaced by the director. If an actor has a resident IdleAnimation, it stops while moving and resumes afterward. A missing directional pose falls back to existing art rather than generating a replacement.

## Authority and late joins

Only the host runs the sequence and commits actor staging, choices, flags and the existing battle controller's `begin()`. Reliable presentation events contain the room epoch, sequence serial and event cursor. Actor tween endpoints/durations are sent once. Player staging uses existing player roots and arrival/smoothing helpers; their normal synchronizers remain authoritative. There are no projectile or animation-frame RPCs.

A world-ready late join receives the current lock, NPC poses, remaining motion durations, staged player arrivals, camera, effects and ambience/fade presentation. Installation waits for the matching room epoch. Events arriving during room installation queue behind the snapshot; its cursor discards already represented events. An installation timeout requests another authoritative snapshot. Shared dialogue is replayed as its current view by DialogueManager. Party votes are visible to newcomers as read-only spectators; they do not change the vote's original electorate. Individual choices remain private. Current battle late-join behavior is retained: newcomers spectate a battle already underway rather than inserting a new participant midway.

Disconnecting non-host players do not stop timed actor beats. Existing DialogueManager driver fallback and ChoiceManager electorate cleanup apply. New party staging filters disconnected/queued players. Host loss follows the existing session shutdown; no migration is implemented.

## Input, saves and cleanup

The world_sequence_input group is checked by local keyboard/gamepad/touch input, host movement simulation, authoritative interactions and touch-control visibility. Interaction indicators are hidden and held touch/network intents are released. Battle dodge input uses its own existing adapter, so the checkpoint guard does not disable Souls. Dialogue/choice advancement stays in the current overlays.

The local menu still follows current rules: offline pause stops the scene, online menus do not pause the host simulation. Back during cinematic dialogue opens that menu instead of cancelling critical story dialogue. No skip feature was added.

Call `reserve_checkpoint()` immediately after a safe pre-scene save when scheduling a sequence asynchronously. `run()` retains its lock after the last step, so the caller can start the existing battle without one frame of free movement. Use `finish(true)` after a successful battle start to retain the checkpoint/world-input guard through battle END and the post-battle handoff; use `finish()` after the post-battle flags commit. SaveManager blocks both campaign save and load while the sequence/checkpoint guard is active. Autosave requests remain pending in the existing retry system.

`abort()` kills actor tweens, restores captured actor/player positions and camera when still in the same room, stops transient effects, releases the fade/audio duck and clears input ownership. Input resumes after a short frame/release guard, with an explicit touch-UI refresh. Leaving the world removes the group and kills its tweens; lifetime checks precede MultiplayerAPI access. Normal room transitions clear idle sequence references without sending a stale cinematic snapshot.

Story completion flags belong to each chapter, not this generic controller. Restore finished room poses from those flags in the room presentation script. Do not serialize an exact cinematic playhead or add a second save format.

## Validation limits

Only parser/resource/serialized path and data inspections were performed for Step 21B. Timings, visual staging, input restoration, joins/disconnects, save boundaries and both battle outcomes still need manual gameplay review. No automated tests, gameplay sessions, multiplayer process suites, builds, exports or benchmarks were run.
