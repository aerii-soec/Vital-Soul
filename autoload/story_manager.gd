extends Node
## Campaign state belongs here. Peer IDs are transport addresses, not story keys.
signal variable_changed(scope: String, key: String, old_value: Variant, new_value: Variant, player_id: String)
signal state_changed(revision: int)
signal campaign_reset

const GLOBAL_DEFAULTS: Dictionary = {
	"met_mira": false,
	"basement_open": false,
	"chapter": 1,

	"choice_test_majority": "",
	"choice_test_unanimous": "",
	"choice_test_complete": false,
	"arrival_intro_seen": false,
	"arrival_leynard_met": false,
	"arrival_resonance_complete": false,
	"arrival_party_decision": "",
	"arrival_dummy_done": false,
	"arrival_dummy_outcome": "",
	"arrival_prophecy_seen": false,
	"arrival_demo_complete": false
}
const PLAYER_DEFAULTS: Dictionary = {
	"talked_to_guard": false,
	"insulted_guard": false,
	"stole_key": false,
	"inspected_trash_count": 0,

	"choice_test_private": "",
	"arrival_attuned": false,
	"arrival_echo_choice": ""
}
var _globals: Dictionary = GLOBAL_DEFAULTS.duplicate()
var _players: Dictionary = {}
var _revision: int = 0
var _received_revision: int = -1

func _ready() -> void:
	NetworkManager.session_started.connect(reset_campaign)
	NetworkManager.session_ended.connect(func(_reason: String) -> void: reset_campaign())
	NetworkManager.roster_changed.connect(func(_count: int) -> void: _ensure_roster())
	NetworkManager.peer_world_ready.connect(_send_to_peer)
	_ensure_roster()

func is_authoritative() -> bool:
	return not NetworkManager.is_session_active() or multiplayer.is_server()

func player_id_for_peer(peer_id: int) -> String:
	return NetworkManager.get_story_player_id(peer_id)

func get_global(key: String, fallback: Variant = null) -> Variant:
	return _globals.get(key, fallback)

func get_player(player_id: String, key: String, fallback: Variant = null) -> Variant:
	return _players.get(player_id, {}).get(key, PLAYER_DEFAULTS.get(key, fallback))

func get_globals() -> Dictionary:
	return _globals.duplicate(true)

func get_player_variables(player_id: String) -> Dictionary:
	var values := PLAYER_DEFAULTS.duplicate()
	values.merge(_players.get(player_id, {}), true)
	return values

func snapshot() -> Dictionary:
	return {"global": _globals.duplicate(true), "players": _players.duplicate(true), "revision": _revision}

func set_global(key: String, value: Variant) -> bool:
	return update_variables({key: value})

func set_player(player_id: String, key: String, value: Variant) -> bool:
	return update_variables({}, {key: value}, player_id)

func _valid_value(value: Variant) -> bool:
	return value is bool or value is int or value is String or (value is float and is_finite(value) and value == floor(value))

func _normalize(value: Variant) -> Variant:
	return int(value) if value is float else value

func _valid_updates(writes: Dictionary, current: Dictionary) -> bool:
	for key in writes:
		if not key is String or not key.is_valid_identifier() or not _valid_value(writes[key]): return false
		if current.has(key) and typeof(current[key]) != typeof(_normalize(writes[key])): return false
	return true

func update_variables(global_writes: Dictionary, player_writes: Dictionary = {}, player_id: String = "") -> bool:
	if not is_authoritative() or NetworkManager.is_disconnecting: return false
	if not player_writes.is_empty() and not _players.has(player_id): return false
	if not _valid_updates(global_writes, _globals) or not _valid_updates(player_writes, _players.get(player_id, {})): return false
	var next_globals := _globals.duplicate(true)
	var next_players := _players.duplicate(true)
	for key in global_writes: next_globals[key] = _normalize(global_writes[key])
	for key in player_writes: next_players[player_id][key] = _normalize(player_writes[key])
	if next_globals == _globals and next_players == _players: return true
	_replace(next_globals, next_players, _revision + 1)
	_broadcast()
	return true

func dialogue_context(player_id: String) -> Dictionary:
	var result := get_globals()
	for key in _globals: result["global." + key] = _globals[key]
	for key in get_player_variables(player_id): result["player." + key] = get_player(player_id, key)
	return result

func check_condition(condition: Dictionary, player_id: String = "", player_count: int = -1) -> bool:
	if not DialogueDefinition.valid_condition(condition): return false
	if player_count < 0: player_count = maxi(1, NetworkManager.get_loaded_peers().size())
	return DialogueDefinition.matches(condition, dialogue_context(player_id), player_count)

func apply_dialogue_writes(writes: Dictionary, player_id: String) -> bool:
	var global_writes: Dictionary = {}
	var player_writes: Dictionary = {}
	for key in writes:
		if String(key).begins_with("player."): player_writes[String(key).trim_prefix("player.")] = writes[key]
		else: global_writes[String(key).trim_prefix("global.")] = writes[key]
	return update_variables(global_writes, player_writes, player_id)

func _ensure_roster() -> void:
	if not is_authoritative(): return
	var identities: Array[String] = []
	if not NetworkManager.is_session_active(): identities.append("offline_local")
	else:
		for player in NetworkManager.players:
			if player.is_registered and not player.player_id.is_empty(): identities.append(player.player_id)
	var next := _players.duplicate(true)
	for identity in identities:
		if not next.has(identity): next[identity] = PLAYER_DEFAULTS.duplicate()
	if next != _players:
		_replace(_globals.duplicate(), next, _revision + 1)
		_broadcast()

func _replace(globals: Dictionary, players: Dictionary, revision: int) -> void:
	var previous_globals := _globals
	var previous_players := _players
	_globals = globals
	_players = players
	_revision = revision
	# Install the complete batch before emitting, so listeners see coherent state.
	_emit_changes("global", "", previous_globals, _globals)
	var identities := previous_players.keys()
	for identity in _players:
		if identity not in identities: identities.append(identity)
	for identity in identities: _emit_changes("player", identity, previous_players.get(identity, {}), _players.get(identity, {}))
	state_changed.emit(_revision)

func _emit_changes(scope: String, identity: String, before: Dictionary, after: Dictionary) -> void:
	var keys := before.keys()
	for key in after:
		if key not in keys: keys.append(key)
	for key in keys:
		if before.get(key) != after.get(key): variable_changed.emit(scope, key, before.get(key), after.get(key), identity)

func _broadcast() -> void:
	if NetworkManager.is_session_active() and multiplayer.is_server() and not NetworkManager.is_disconnecting:
		for peer_id in multiplayer.get_peers(): _send_to_peer(peer_id)

func _send_to_peer(peer_id: int) -> void:
	if multiplayer.is_server() and peer_id != 1 and not NetworkManager.is_disconnecting:
		# Keep individual Echo answers in the host save, but deliver only one's own.
		var visible_players := _players.duplicate(true)
		var recipient := player_id_for_peer(peer_id)
		for identity in visible_players:
			if identity != recipient: visible_players[identity].erase("arrival_echo_choice")
		_receive_story.rpc_id(peer_id, _revision, _globals, visible_players)

@rpc("authority", "call_remote", "reliable")
func _receive_story(revision: int, globals: Dictionary, players: Dictionary) -> void:
	if is_authoritative() or revision <= _received_revision: return
	_received_revision = revision
	_replace(globals.duplicate(true), players.duplicate(true), revision)
func restore_snapshot(saved: Dictionary) -> bool:
	if not is_authoritative():
		return false

	if NetworkManager.is_disconnecting:
		return false

	var saved_globals = saved.get("global", {})
	var saved_players = saved.get("players", {})

	if not saved_globals is Dictionary:
		return false

	if not saved_players is Dictionary:
		return false

	# Start from the CURRENT defaults.
	# This means new flags added in future versions
	# automatically receive their default value.
	var next_globals := GLOBAL_DEFAULTS.duplicate(true)

	for key in saved_globals:
		if not key is String:
			continue

		# Ignore obsolete/unknown variables.
		if not next_globals.has(key):
			continue

		var value = _normalize(saved_globals[key])

		if not _valid_value(value):
			continue

		if typeof(value) != typeof(next_globals[key]):
			continue

		next_globals[key] = value


	var next_players: Dictionary = {}

	for player_id in saved_players:
		if not player_id is String:
			continue

		if String(player_id).is_empty():
			continue

		var saved_values = saved_players[player_id]

		if not saved_values is Dictionary:
			continue

		var values := PLAYER_DEFAULTS.duplicate(true)

		for key in saved_values:
			if not key is String:
				continue

			if not values.has(key):
				continue

			var value = _normalize(saved_values[key])

			if not _valid_value(value):
				continue

			if typeof(value) != typeof(values[key]):
				continue

			values[key] = value

		next_players[player_id] = values

	_replace(
		next_globals,
		next_players,
		_revision + 1
	)

	# Add currently connected players if the save
	# doesn't already contain them.
	_ensure_roster()

	# Host distributes the restored story state
	# to connected clients.
	_broadcast()

	return true
func reset_campaign() -> void:
	_received_revision = -1
	var players: Dictionary = {}
	if not NetworkManager.is_session_active(): players["offline_local"] = PLAYER_DEFAULTS.duplicate()
	_replace(GLOBAL_DEFAULTS.duplicate(), players, _revision + 1)
	_ensure_roster()
	_broadcast()
	campaign_reset.emit()
