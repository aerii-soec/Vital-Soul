# Campaign state (Step 8)

`StoryManager` centrally owns shared campaign state. NPCs only reference dialogue files; important flags are not stored on NPC nodes. The host (or offline single player) may write state. Network clients can read their replicated cache and subscribe to signals, but setters return false on clients. Host gameplay code must validate an interaction before updating flags; there is no arbitrary client story-write RPC.

## Values and scope

Supported values are booleans, integers and strings. Existing variables keep their type. JSON integral numbers are normalized to integers; fractions, objects, arrays, null and invalid variable names are rejected. Global defaults are `met_mira = false`, `basement_open = false`, `chapter = 1`. Per-player defaults are `talked_to_guard`, `insulted_guard`, `stole_key` (false) and `inspected_trash_count = 0`. Additional variables are created through the same setters.

```gdscript
# Run these writes on the host after validating gameplay intent.
StoryManager.set_global("met_mira", true)
StoryManager.set_global("chapter", 2)
StoryManager.set_global("route", "basement")
var actor_id := StoryManager.player_id_for_peer(actor.peer_id)
StoryManager.set_player(actor_id, "talked_to_guard", true)
var count: int = StoryManager.get_player(actor_id, "inspected_trash_count", 0)
StoryManager.set_player(actor_id, "inspected_trash_count", count + 1)

# Both scopes are validated before any write, then committed together.
StoryManager.update_variables(
    {"basement_open": true, "chapter": 2},
    {"stole_key": true}, actor_id)
```

Use `get_global(key, fallback)`, `get_player(player_id, key, fallback)`, `get_globals()`, `get_player_variables(player_id)` or `snapshot()` to read. Snapshots are defensive copies; modifying one does not modify authoritative state. Unknown player IDs cannot be written. Missing player values return the declared default or supplied fallback.

`variable_changed(scope, key, old_value, new_value, player_id)` reports actual changes. Scope is `global` or `player`, and global events have an empty player ID. `state_changed(revision)` reports committed snapshots/batches; `campaign_reset` reports reset. A batch is fully installed before signals fire, so listeners read coherent global/player state. Reassigning the same value emits no update.

```gdscript
func _ready() -> void:
    StoryManager.variable_changed.connect(_on_story_variable_changed)

func _on_story_variable_changed(scope: String, key: String,
        _old_value: Variant, value: Variant, _player_id: String) -> void:
    if scope == "global" and key == "basement_open":
        print("Basement flag: ", value)
```

## Conditions and dialogue

`check_condition(condition, player_id, player_count = -1)` uses the same small comparison/`all`/`any`/`not` format as dialogue. Omitted player count uses world-loaded party size (at least one). No general scripting language, expression evaluation or arbitrary callbacks are added.

```gdscript
var can_enter := StoryManager.check_condition({"all": [
    {"key": "global.basement_open", "op": "==", "value": true},
    {"key": "player.stole_key", "op": "==", "value": true}
]}, actor_id)
```

Dialogue conditions/writes use `global.met_mira`, `global.chapter`, `player.talked_to_guard`, etc. `player_count` remains supported. Legacy `story.met_guide` conditions and unqualified writes such as `met_guide` map to global state. Shared dialogue resolves `player.*` against its initiating campaign player ID, not its current input driver. If the initiator disconnects and the host takes over, subsequent player writes still belong to the initiator.

`guard.json` writes `player.talked_to_guard` on the first greeting, remembers that player on subsequent greetings, offers choices that set booleans/integers/strings, and gates a key choice on `global.basement_open`. Changes made outside dialogue refresh eligible shared choices without repeating node writes. Private dialogue retains isolated device-local variables and cannot commit campaign state. `DialogueManager.set_story_variable()` delegates to StoryManager for compatibility; new gameplay should use StoryManager directly.

## Stable player identity and replication

The host assigns a random `LobbyPlayer.player_id` when a player registers. This is independent of the player's ENet peer ID, name and slot. A separate random resume credential is sent only to that player and retained in that game process, keyed by development host IP/port. Reconnecting to the same running host restores the campaign ID after the host validates the credential; an already-connected identity cannot be claimed again. Public player IDs cannot be used as resume credentials. A new participant receiving an old slot gets a new ID with default flags.

State for disconnected campaign IDs remains on the host. Story snapshots replicate reliably on actual changes and at world readiness, so late joiners see correct global and per-player state. The StoryManager autoload RPC path stays available while world scenes load. Clients do not provide actor IDs when starting shared NPC dialogue; the interaction host derives identity from the actual validated actor/peer.

The current campaign lasts for a hosting/offline session. Return to Menu, disconnect or a fresh hosting session restores defaults. IDs/credentials/state are not persisted to disk, and restarting a game process does not restore its identity. Save games and account authentication are future work.

## Tests

`tests/story_test.gd` verifies defaults/types, global/player writes, change signals, defensive snapshots, failed atomic batches, scoped conditions, central dialogue writes and private isolation. The expanded `run_dialogue_multiplayer_tests.ps1` verifies replication, client-write rejection, late joins, per-player separation, a new player reusing a slot, and a reconnect that changes ENet ID while restoring the original campaign ID/flags. The existing lobby/world/movement suite remains available separately.
