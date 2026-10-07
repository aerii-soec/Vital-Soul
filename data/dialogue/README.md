# Dialogue authoring (Step 7)

Conversations live in JSON files here. NPCs only select a file and its scope; they contain no dialogue lines or branching logic. `guide.json` is a short example. Place `scenes/npc/guide.tscn` in a room's Objects container, give it a unique interaction ID, and set `dialogue_file` in the Inspector. The existing interaction system validates range and line of sight before a shared conversation starts.

## Data format

Each file has `id`, `start`, `nodes` and an optional `on_finish` array of named events. Every node has a unique `id`.

- `line` (default type): `speaker`, `text`, optional `next`, `when`, `else`, `set` and `choices`.
- `branch`: `when`, `next` when true, and `else` when false. No text is displayed.
- `end`: completes the conversation and can apply final `set` values.
- Choices have unique `id`, `text`, `next`, optional `when`, and optional `set` values. Only eligible choices are displayed. If no choices qualify, Continue follows the line's `next` (or finishes if it is empty).
- A conditional line that fails its `when` skips to `else`, or to `next` if no `else` exists.
- `set` writes boolean, string or integer story values when an eligible line/end is entered or a choice is selected. Integral JSON numbers become integers; fractional writes are rejected. Use a line/end for writes after a branch.

Example condition:

```json
{"key": "player_count", "op": "==", "value": 4}
```

Story conditions use `global.met_mira` or `player.talked_to_guard`; legacy `story.met_guide` is a global alias. Shared player conditions/writes target the initiating campaign player ID. Missing story values are null unless a default is declared. Operators are `==`, `!=`, `>`, `>=`, `<`, `<=`; ordered comparisons require numbers. Combine conditions with `{"all": [...]}`, `{"any": [...]}`, or `{"not": {...}}`. Empty conditions are true. Conditions are interpreted as data; no code/expression evaluation occurs.

The sample branches for three and four players, filters a party-related choice for two or more players, sets variables from a choice and completion, and changes its greeting on repeat conversations. Party size is the current number of world-loaded players when a node/choice is evaluated; an already displayed line remains stable if someone joins or leaves.

Visible choices refresh when the loaded party or authoritative variables change. A changed choice list increments the session revision, so an old button request cannot select an option that is no longer eligible. Refreshing choices does not repeat node writes.

Invalid links, duplicate IDs, invalid conditions/values and unsupported node types are rejected. Automatic branch chains are bounded to prevent cycles from hanging the host.

## Shared and private sessions

`DialogueManager.start_shared(path, initiating_peer_id)` runs only on the host (or offline). All world-loaded players see the same line and choice list. The initiator controls Continue/choices/cancellation; spectators can read but cannot advance it. If the initiator leaves, the host takes over. Leaving as host closes the session through the existing network teardown.

Each client request contains the current session ID and revision. The host validates sender identity, world readiness, revision and eligible choice before changing the graph. Duplicate/stale requests cannot skip lines or repeat effects. Reliable snapshots are sent only on dialogue/story changes and when a peer's world becomes ready. Late joiners receive the current line and story variables. The host also blocks player movement and world interactions throughout shared dialogue, independent of client input.

Set an NPC's `shared_dialogue` to false to use `start_private(path)`. Private progress and variables stay on that device; other players keep playing. Private dialogue cannot write authoritative shared story variables. An incoming shared conversation cancels private dialogue. Only one shared session is active at a time.

Shared campaign variables now belong to `StoryManager`, with boolean/integer/string values and global/player scopes. `DialogueManager.story_variables` is a read-only compatibility snapshot; `private_variables` remain local. State resets on Return to Menu/disconnect. Save-game persistence is outside this step. Use StoryManager setters on the host (the old `DialogueManager.set_story_variable` delegates there). Clients cannot write shared state. Data writes made before cancellation remain; cancellation suppresses successful completion events. See [StoryManager usage](../story/README.md).

## Completion callbacks

Subscribe to `DialogueManager.dialogue_finished(dialogue_id, scope, cancelled)` for local private completion or host shared completion. Successful `on_finish` entries emit `event_requested(event_name, dialogue_id, scope)` once per completed session. Shared events execute on the host only, so a world-changing callback cannot run once per client. Client presentation uses `presentation_changed` and story updates use `story_variables_changed`.

For example, a future quest component can connect `event_requested` and handle `guide_conversation_finished`. JSON provides event names, never arbitrary method names or executable callbacks. There are no quest/story callbacks hardcoded into this sample NPC.

## Controls and mobile layout

DialogueBox uses a readable 18-pixel body font, 20-pixel speaker font, 44-pixel minimum button heights, wrapped text, scrolling choices/body, gamepad focus navigation and mobile safe-area padding. Tap text or Continue to advance a line. Tap a choice to select it. Keyboard Interact/Action and gamepad confirm work too; arrow keys/D-pad move choice focus. Cancel/Pause cancels when used by the dialogue driver.

The modal UI disables gameplay touch controls, blocks movement/interactions, ignores the opening button until released, debounces transitions, and requires held gameplay actions to be released before gameplay resumes. It does not pause the SceneTree/network. No typewriter effect or final artwork is included.

The Android export preset includes `*.json` so dialogue data is packaged with the game. Use the same include filter in future iOS/desktop export presets.

## Verification

```text
godot --headless --path . --script res://tests/dialogue_test.gd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\run_dialogue_multiplayer_tests.ps1
```

The focused test checks the graph, player counts, story branches, choices, actual NPC interaction/UI, tap input, aspect ratios, button sizes, held-input blocking, private scope, cancellation and events. The four-instance ENet test checks shared authority, unauthorized/stale/duplicate requests, movement locks, late joins, synchronized story changes, repeated conversations, initiator disconnect, private isolation and session cleanup.

Physical Android/iOS touchscreen testing has not been performed.
