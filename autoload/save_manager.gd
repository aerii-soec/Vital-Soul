extends Node

signal campaign_saved
signal campaign_loaded
signal save_failed(message: String)

signal profile_saved
signal profile_loaded
signal setting_changed(key: String, value: Variant)


const SAVE_VERSION: int = 1
const PROFILE_VERSION: int = 1

const CAMPAIGN_PATH := "user://campaign_save.json"
const CAMPAIGN_BACKUP_PATH := "user://campaign_save.bak.json"

const PROFILE_PATH := "user://player_profile.json"
const PROFILE_BACKUP_PATH := "user://player_profile.bak.json"


var _world: Node = null
var _loading_campaign: bool = false
var _preserve_backup: Dictionary = {}
var _saved_profile_ids: Dictionary = {}

func is_loading_campaign() -> bool:
	return _loading_campaign

func has_campaign_save() -> bool:
	return FileAccess.file_exists(CAMPAIGN_PATH) or FileAccess.file_exists(CAMPAIGN_BACKUP_PATH)

func get_profile_id() -> String:
	var identity := String(_profile.get("profile_id", ""))
	# Optional separate histories for development instances sharing user://.
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--profile-slot="):
			return (identity + argument).sha256_text().left(32)
	return identity

func reset_campaign_metadata() -> void:
	_autosave_timer.stop()
	_saved_profile_ids.clear()
	_saved_profile_ids = _profile_associations()
	_npc_state.clear()
	_discovered_secrets.clear()
	_progression = {"battles_finished": 0, "last_battle_outcome": ""}

func _profile_associations() -> Dictionary:
	var result := _saved_profile_ids.duplicate()
	for record in NetworkManager.players:
		if record.is_registered and not record.profile_id.is_empty():
			result[record.profile_id] = record.player_id
	return result

func _restore_registered_profiles() -> void:
	if not _host_can_save(): return
	var histories: Dictionary = StoryManager.snapshot().players
	for record in NetworkManager.players:
		if record.is_host or not record.is_registered or record.profile_id.is_empty(): continue
		var previous := String(_saved_profile_ids.get(record.profile_id, ""))
		if previous == record.player_id or not histories.get(previous) is Dictionary: continue
		StoryManager.update_variables({}, histories[previous], record.player_id)
		_saved_profile_ids[record.profile_id] = record.player_id
	# Retain associations after disconnect too, including before the next autosave.
	_saved_profile_ids = _profile_associations()

var _npc_state: Dictionary = {}
var _discovered_secrets: Array[String] = []

var _progression: Dictionary = {
	"battles_finished": 0,
	"last_battle_outcome": ""
}

var _profile: Dictionary = {}
var _profile_dirty := false

var _autosave_timer: Timer
var _profile_save_timer: Timer

const SETTING_DEFAULTS := {
	"master_volume": 1.0, "music_volume": 1.0, "sfx_volume": 1.0,
	"dialogue_volume": 1.0, "ui_volume": 1.0, "critical_audio": true,
	"text_speed": 0.0, "vibration_enabled": true,
	"mobile_control_opacity": 0.75, "mobile_control_size": 1.0, "mobile_control_side": "left",
	"mobile_control_type": "joystick",
	"debug_touch": false, "debug_performance": false
}

func _validated_setting(key: String, value: Variant) -> Variant:
	if not SETTING_DEFAULTS.has(key): return value
	var fallback: Variant = SETTING_DEFAULTS[key]
	if key == "mobile_control_side": return String(value) if value is String and value in ["left","right"] else "left"
	if key == "mobile_control_type": return "pad" if value is String and value == "pad" else "joystick"
	if fallback is bool: return value if value is bool else fallback
	if not (value is float or value is int) or not is_finite(float(value)): return fallback
	match key:
		"mobile_control_opacity": return clampf(float(value), 0.25, 1.0)
		"mobile_control_size": return clampf(float(value), 0.75, 1.5)
		"text_speed": return clampf(float(value), 0.0, 2.0) # 0 = Instant; 1 = Normal
	return clampf(float(value), 0.0, 1.0)

func reset_settings() -> void:
	_profile["settings"] = SETTING_DEFAULTS.duplicate()
	for key in SETTING_DEFAULTS: setting_changed.emit(key, SETTING_DEFAULTS[key])
	save_profile()

func flush_profile() -> void:
	if _profile_dirty or (_profile_save_timer != null and not _profile_save_timer.is_stopped()): save_profile()

func save_at_lifecycle_boundary() -> void:
	flush_profile()
	if can_save_campaign(): save_campaign()
	else: request_autosave()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_profile_save_timer = Timer.new()
	_profile_save_timer.one_shot = true
	_profile_save_timer.wait_time = 0.35
	_profile_save_timer.timeout.connect(save_profile)
	add_child(_profile_save_timer)
	NetworkManager.roster_changed.connect(func(_count: int) -> void: _restore_registered_profiles.call_deferred())

	_autosave_timer = Timer.new()
	_autosave_timer.one_shot = true
	_autosave_timer.wait_time = 1.0

	add_child(_autosave_timer)

	_autosave_timer.timeout.connect(
		_on_autosave_timeout
	)

	StoryManager.state_changed.connect(
		_on_story_state_changed
	)

	load_profile()


# ==================================================
# WORLD BINDING
# ==================================================

func bind_world(world: Node) -> void:
	_world = world
	if not world.tree_exiting.is_connected(_unbind_world.bind(world)):
		world.tree_exiting.connect(_unbind_world.bind(world), CONNECT_ONE_SHOT)

	if (
		world.has_signal("interaction_applied")
		and not world.is_connected(
			"interaction_applied",
			_on_world_interaction
		)
	):
		world.connect(
			"interaction_applied",
			_on_world_interaction
		)

	var transitions := world.get_node_or_null(
		"Transitions"
	)

	if (
		transitions != null
		and transitions.has_signal(
			"transition_finished"
		)
		and not transitions.is_connected(
			"transition_finished",
			_on_room_transition_finished
		)
	):
		transitions.connect(
			"transition_finished",
			_on_room_transition_finished
		)


	var battle_controller := world.get_node_or_null(
		"Battle/Controller"
	)

	if (
		battle_controller != null
		and battle_controller.has_signal(
			"battle_finished"
		)
		and not battle_controller.is_connected(
			"battle_finished",
			_on_battle_finished
		)
	):
		battle_controller.connect(
			"battle_finished",
			_on_battle_finished
		)


func _host_can_save() -> bool:
	if NetworkManager.is_disconnecting:
		return false

	if (
		NetworkManager.is_session_active()
		and not multiplayer.is_server()
	):
		return false

	return true

func _unbind_world(world: Node) -> void:
	if _world != world: return
	_autosave_timer.stop()
	_world = null


func can_save_campaign() -> bool:
	for sequence in get_tree().get_nodes_in_group("world_sequence_input"):
		if sequence.blocks_checkpoint(): return false
	for flow in get_tree().get_nodes_in_group("arrival_flow"):
		if flow.startup_pending: return false
	if DialogueManager.shared_view.get("active", false) or ChoiceManager.is_choice_active(): return false
	if _loading_campaign:
		return false

	if not _host_can_save():
		return false

	if not is_instance_valid(_world):
		return false

	var transitions := _world.get_node_or_null(
		"Transitions"
	)

	if (
		transitions != null
		and bool(transitions.get("busy"))
	):
		return false

	var battle_controller := _world.get_node_or_null(
		"Battle/Controller"
	)

	if (
		battle_controller != null
		and bool(
			battle_controller.call(
				"is_active"
			)
		)
	):
		return false

	return true


# ==================================================
# CAMPAIGN SAVE
# ==================================================

func save_campaign(complete_ending: bool = false) -> bool:
	# Persist the completion snapshot before publishing the final card/history.
	if complete_ending and (not StoryManager.get_global("game_complete",false) or not preload("res://scripts/story/campaign_ending_resolver.gd").valid_saved(StoryManager.get_globals())): return false
	if not can_save_campaign():
		save_failed.emit(
			"Campaign cannot be saved right now."
		)

		return false


	var world_state: Dictionary = (
		_world.call("capture_save_state")
	)

	var host_player_id := (
		StoryManager.player_id_for_peer(1)
	)


	var document := {
		"metadata": preload("res://scripts/build_info.gd").save_metadata(SAVE_VERSION),
		"version": SAVE_VERSION,

		"saved_at_unix": int(
			Time.get_unix_time_from_system()
		),

		"campaign": {
			"player_profiles": _profile_associations(),
			"current_chapter": int(
				StoryManager.get_global(
					"chapter",
					1
				)
			),

			"current_room": String(
				world_state.get(
					"current_room",
					""
				)
			),

			"host_player_id":
				host_player_id,

			"story":
				StoryManager.snapshot(),

			"world":
				world_state,

			"npc_state":
				_npc_state.duplicate(true),

			"discovered_secrets":
				_discovered_secrets.duplicate(),

			"progression":
				_progression.duplicate(true)
		}
	}


	if complete_ending:
		document.campaign.story.global["ending_checkpoint"]="complete"
		document.campaign.story.global["vital_ending_presented"]=true
		document.campaign.story.revision=int(document.campaign.story.get("revision",0))+1
	if not _write_json_safely(
		CAMPAIGN_PATH,
		CAMPAIGN_BACKUP_PATH,
		document
	):
		save_failed.emit(
			"Could not write campaign save."
		)

		return false


	if complete_ending:
		StoryManager.update_variables({"ending_checkpoint":"complete","vital_ending_presented":true})
	# A manual save also satisfies the currently debounced request.
	_autosave_timer.stop()
	campaign_saved.emit()

	return true


# ==================================================
# CAMPAIGN LOAD
# ==================================================

func load_campaign() -> bool:
	for sequence in get_tree().get_nodes_in_group("world_sequence_input"):
		if sequence.blocks_checkpoint():
			save_failed.emit("Finish the cinematic or battle before loading.")
			return false
	if _loading_campaign or DialogueManager.shared_view.get("active", false) or ChoiceManager.is_choice_active():
		save_failed.emit("Finish the current conversation or choice before loading.")
		return false
	if not _host_can_save():
		save_failed.emit(
			"Only the host can load the campaign."
		)

		return false

	if not is_instance_valid(_world):
		save_failed.emit(
			"Start the game world before loading."
		)

		return false


	var transitions := _world.get_node_or_null(
		"Transitions"
	)

	if (
		transitions != null
		and bool(transitions.get("busy"))
	):
		save_failed.emit(
			"Wait for the room transition to finish."
		)

		return false


	var battle_controller := _world.get_node_or_null(
		"Battle/Controller"
	)

	if (
		battle_controller != null
		and bool(
			battle_controller.call(
				"is_active"
			)
		)
	):
		save_failed.emit(
			"Finish the battle before loading."
		)

		return false


	var document := _read_save_document(
		CAMPAIGN_PATH,
		CAMPAIGN_BACKUP_PATH
	)

	if document.is_empty():
		save_failed.emit(
			"No valid campaign save was found."
		)

		return false


	document = _migrate_campaign(document)

	if document.is_empty():
		save_failed.emit(
			"The campaign save version is unsupported."
		)

		return false


	var campaign = document.get(
		"campaign",
		{}
	)

	if not campaign is Dictionary:
		save_failed.emit(
			"Campaign save is invalid."
		)

		return false


	var story = campaign.get(
		"story",
		{}
	)

	var world_state = campaign.get(
		"world",
		{}
	)

	if not story is Dictionary or not story.get("global") is Dictionary or not story.get("players") is Dictionary:
		save_failed.emit(
			"Saved story data is invalid."
		)

		return false

	if not world_state is Dictionary:
		save_failed.emit(
			"Saved world data is invalid."
		)

		return false


	_loading_campaign = true


	# ----------------------------------------------
	# Host identity remapping
	#
	# NetworkManager currently creates a fresh
	# campaign player ID when a new host session is
	# started. Remap the previously saved host
	# history to the current host.
	# ----------------------------------------------

	var restored_story: Dictionary = (
		story.duplicate(true)
	)

	var players = restored_story.get(
		"players",
		{}
	)

	if players is Dictionary:
		var old_host_id := String(
			campaign.get(
				"host_player_id",
				""
			)
		)

		var current_host_id := (
			StoryManager.player_id_for_peer(1)
		)

		if (
			not old_host_id.is_empty()
			and not current_host_id.is_empty()
			and old_host_id != current_host_id
			and players.has(old_host_id)
			and players[old_host_id] is Dictionary
		):
			players[current_host_id] = (
				players[old_host_id].duplicate(true)
			)

			players.erase(old_host_id)

			restored_story["players"] = players


	if not StoryManager.restore_snapshot(
		restored_story
	):
		_loading_campaign = false

		save_failed.emit(
			"Could not restore story state."
		)

		return false


	var associations: Variant = campaign.get("player_profiles", {})
	_saved_profile_ids = associations.duplicate() if associations is Dictionary else {}
	_restore_registered_profiles()

	var loaded_npc_state = campaign.get(
		"npc_state",
		{}
	)

	_npc_state = {}
	if loaded_npc_state is Dictionary:
		for npc_id in loaded_npc_state:
			if npc_id is String and loaded_npc_state[npc_id] is Dictionary:
				_npc_state[npc_id] = loaded_npc_state[npc_id].duplicate(true)


	var loaded_secrets = campaign.get(
		"discovered_secrets",
		[]
	)

	_discovered_secrets.clear()

	if loaded_secrets is Array:
		for secret in loaded_secrets:
			if secret is String:
				_discovered_secrets.append(
					secret
				)


	var loaded_progression = campaign.get(
		"progression",
		{}
	)

	_progression = {"battles_finished": 0, "last_battle_outcome": ""}
	if loaded_progression is Dictionary:
		var battles: Variant = loaded_progression.get("battles_finished", 0)
		var outcome: Variant = loaded_progression.get("last_battle_outcome", "")
		_progression = {
			"battles_finished": maxi(0, int(battles)) if _valid_version(battles) else 0,
			"last_battle_outcome": outcome if outcome is String else ""
		}


	var world_restored := bool(
		await _world.call(
			"restore_save_state",
			world_state
		)
	)


	_loading_campaign = false


	if not world_restored:
		save_failed.emit(
			"Story loaded, but world restoration failed."
		)

		return false


	campaign_loaded.emit()

	return true


# ==================================================
# AUTOSAVE
# ==================================================

func request_autosave() -> void:
	if _loading_campaign:
		return

	if not _host_can_save():
		return

	if not is_instance_valid(_world):
		return

	_autosave_timer.start()


func _on_autosave_timeout() -> void:
	if can_save_campaign():
		save_campaign()

	else:
		# Battle or transition may still be active.
		# Try again shortly instead of throwing away
		# the autosave request.
		if (
			_host_can_save()
			and is_instance_valid(_world)
		):
			_autosave_timer.start()


func _on_story_state_changed(
	_revision: int
) -> void:
	request_autosave()


func _on_world_interaction(
	_peer_id: int,
	_interaction_id: StringName
) -> void:
	request_autosave()


func _on_room_transition_finished(
	_room_id: StringName,
	_spawn_entry: StringName
) -> void:
	request_autosave()


func _on_battle_finished(
	_battle_id: int,
	outcome: String
) -> void:
	_progression["battles_finished"] = (
		int(
			_progression.get(
				"battles_finished",
				0
			)
		) + 1
	)

	_progression["last_battle_outcome"] = (
		outcome
	)

	request_autosave()


# ==================================================
# NPC / SECRETS / PROGRESSION API
# ==================================================

func set_npc_state(
	npc_id: String,
	key: String,
	value: Variant
) -> void:
	if not _host_can_save():
		return

	if not _npc_state.has(npc_id):
		_npc_state[npc_id] = {}

	_npc_state[npc_id][key] = value

	request_autosave()


func get_npc_state(
	npc_id: String,
	key: String,
	fallback: Variant = null
) -> Variant:
	return _npc_state.get(
		npc_id,
		{}
	).get(
		key,
		fallback
	)


func discover_secret(
	secret_id: String
) -> void:
	if not _host_can_save(): return
	if secret_id.is_empty():
		return

	if secret_id in _discovered_secrets:
		return

	_discovered_secrets.append(
		secret_id
	)

	request_autosave()


func has_discovered_secret(
	secret_id: String
) -> bool:
	return secret_id in _discovered_secrets


func get_progression() -> Dictionary:
	return _progression.duplicate(true)


# ==================================================
# LOCAL PLAYER PROFILE
# ==================================================

func _default_profile() -> Dictionary:
	return {
		"version": PROFILE_VERSION,

		"profile_id":
			Crypto.new()
			.generate_random_bytes(16)
			.hex_encode(),

		"player_name": "Player",

		"selected_character": "will",

		"settings": SETTING_DEFAULTS.duplicate(),

		"cosmetics": [],

		"achievements": [],
		"unlocked_endings": []
	}


func load_profile() -> void:
	var loaded := _read_save_document(
		PROFILE_PATH,
		PROFILE_BACKUP_PATH
	)

	if (
		loaded.is_empty()
		or not _valid_version(loaded.get("version", 0))
		or int(
			loaded.get(
				"version",
				0
			)
		) > PROFILE_VERSION
	):
		_profile = _default_profile()
		save_profile()

	else:
		var defaults := _default_profile()

		# Keep saved persistent profile ID.
		_profile = defaults

		for key in loaded:
			if key == "settings":
				continue

			if defaults.has(key) and typeof(loaded[key]) == typeof(defaults[key]):
				_profile[key] = loaded[key]
		if String(_profile.profile_id).length() != 32 or not String(_profile.profile_id).is_valid_hex_number():
			_profile.profile_id = Crypto.new().generate_random_bytes(16).hex_encode()
		_profile.player_name = LobbyPlayer.clean_name(_profile.player_name)
		_profile.selected_character = PlayableCharacters.clean_id(_profile.selected_character)
		var endings: Array=[]
		for ending in preload("res://scripts/story/campaign_ending_resolver.gd").IDS:
			if ending in _profile.get("unlocked_endings",[]): endings.append(ending)
		_profile["unlocked_endings"]=endings

		var loaded_settings = loaded.get(
			"settings",
			{}
		)

		if loaded_settings is Dictionary:
			var settings: Dictionary = (
				defaults["settings"].duplicate(true)
			)

			for key in loaded_settings:
				if settings.has(key):
					settings[key] = _validated_setting(String(key), loaded_settings[key])

			_profile["settings"] = settings


	profile_loaded.emit()


func save_profile() -> bool:
	if _profile_save_timer != null: _profile_save_timer.stop()
	_profile["version"] = PROFILE_VERSION

	var success := _write_json_safely(
		PROFILE_PATH,
		PROFILE_BACKUP_PATH,
		_profile
	)

	_profile_dirty=not success
	if success:
		profile_saved.emit()

	return success


func get_profile() -> Dictionary:
	return _profile.duplicate(true)


func get_profile_name() -> String:
	return String(
		_profile.get(
			"player_name",
			"Player"
		)
	)


func set_profile_name(
	player_name: String
) -> void:
	var clean_name := LobbyPlayer.clean_name(
		player_name
	)
	if clean_name == get_profile_name(): return

	_profile["player_name"] = clean_name

	save_profile()


func get_selected_character() -> String:
	return String(
		_profile.get(
			"selected_character",
			"will"
		)
	)


func set_selected_character(
	character_id: String
) -> void:
	if character_id.is_empty():
		return

	_profile["selected_character"] = character_id

	save_profile()


func get_setting(
	key: String,
	fallback: Variant = null
) -> Variant:
	var settings = _profile.get(
		"settings",
		{}
	)

	if not settings is Dictionary:
		return fallback

	return settings.get(
		key,
		fallback
	)


func set_setting(
	key: String,
	value: Variant,
	defer_write: bool = false
) -> void:
	value = _validated_setting(key, value)
	var settings = _profile.get(
		"settings",
		{}
	)

	if not settings is Dictionary:
		settings = {}
	if settings.has(key) and settings[key] == value: return

	settings[key] = value

	_profile["settings"] = settings
	setting_changed.emit(key, value)
	if defer_write: _profile_save_timer.start()
	else: save_profile()


# ==================================================
# VERSION MIGRATION
# ==================================================

func _migrate_campaign(
	document: Dictionary
) -> Dictionary:
	if not _valid_version(document.get("version", 0)): return {}
	var version := int(
		document.get(
			"version",
			0
		)
	)

	if version > SAVE_VERSION:
		return {}


	while version < SAVE_VERSION:
		match version:
			0:
				# First migration placeholder.
				#
				# If we ever had an unversioned prototype
				# save, this upgrades it into version 1.
				document["version"] = 1
				version = 1

			_:
				return {}


	return document

func _valid_version(value: Variant) -> bool:
	return value is int and value >= 0 or (value is float and is_finite(value) and value >= 0 and value == floor(value))


# ==================================================
# SAFE JSON READ / WRITE
# ==================================================

func _read_json(
	path: String
) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:
		return {}

	var contents := file.get_as_text()
	file.close()

	var json := JSON.new()

	var error := json.parse(contents)

	if error != OK:
		return {}

	if not json.data is Dictionary:
		return {}

	return json.data


# Use the same checks for loading and rotation. Never promote a broken
# primary over the recovery copy, or downgrade a save from a newer build.
func _newer_save(path: String, data: Dictionary) -> bool:
	var version: Variant = data.get("version", 0)
	return _valid_version(version) and version > (PROFILE_VERSION if path == PROFILE_PATH else SAVE_VERSION)

func _usable_save(path: String, data: Dictionary) -> bool:
	if data.is_empty() or _newer_save(path, data) or not _valid_version(data.get("version", 0)):
		return false
	if path == PROFILE_PATH:
		var id: Variant = data.get("profile_id", "")
		var valid_id: bool = id is String and id.length() == 32 and id.is_valid_hex_number()
		# Older profiles can predate persistent IDs.
		return (valid_id or (not data.has("profile_id") and data.get("player_name") is String)) and data.get("settings", {}) is Dictionary
	if path != CAMPAIGN_PATH:
		return true
	var campaign: Variant = data.get("campaign")
	if not campaign is Dictionary or not campaign.get("host_player_id", "") is String:
		return false
	var story: Variant = campaign.get("story")
	if not story is Dictionary or not story.get("global") is Dictionary or not story.get("players") is Dictionary:
		return false
	var world_state: Variant = campaign.get("world")
	if not world_state is Dictionary or not world_state.get("current_room") is String:
		return false
	if not world_state.get("current_entry", "default") is String:
		return false
	var rooms: Variant = world_state.get("room_states", {})
	if not rooms is Dictionary:
		return false
	for key in rooms:
		if not rooms[key] is Dictionary: return false
	return true

func _can_load_document(path: String, data: Dictionary) -> bool:
	if not _usable_save(path, data):
		return false
	# Destination checks instantiate a room. Never do this on every autosave.
	return path != CAMPAIGN_PATH or (is_instance_valid(_world) and bool(_world.call("can_restore_save_state", data.campaign.world)))

func _read_save_document(path: String, backup_path: String) -> Dictionary:
	var document := _read_json(path)
	if _newer_save(path, document) or _can_load_document(path, document):
		_preserve_backup.erase(path)
		return document
	var backup := _read_json(backup_path)
	if _can_load_document(path, backup):
		_preserve_backup[path] = true
		push_warning("Recovered %s from backup." % path)
		return backup
	# Let the profile loader salvage names, settings and unlocks if neither
	# copy has a usable ID. It already repairs malformed IDs in memory.
	if path == PROFILE_PATH and document.get("player_name") is String:
		return document
	return {}

func _write_json_safely(
	path: String,
	backup_path: String,
	data: Dictionary
) -> bool:
	var primary := _read_json(path)
	if _newer_save(path, primary) or _newer_save(path, _read_json(backup_path)):
		return false
	var temporary_path := path + ".tmp"

	var file := FileAccess.open(
		temporary_path,
		FileAccess.WRITE
	)

	if file == null:
		return false

	file.store_string(
		JSON.stringify(
			data,
			"\t"
		)
	)

	file.flush()
	var write_error:=file.get_error()
	file.close()
	if write_error != OK or not _usable_save(path, _read_json(temporary_path)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return false # Never rotate the good save after an incomplete disk write.


	var final_absolute := (
		ProjectSettings.globalize_path(path)
	)

	var backup_absolute := (
		ProjectSettings.globalize_path(
			backup_path
		)
	)

	var temporary_absolute := (
		ProjectSettings.globalize_path(
			temporary_path
		)
	)


	# Preserve the recovery backup when the primary is missing or corrupt.
	if not _preserve_backup.has(path) and _usable_save(path, primary):
		if FileAccess.file_exists(backup_path):
			if DirAccess.remove_absolute(backup_absolute) != OK:
				DirAccess.remove_absolute(temporary_absolute)
				return false
		var backup_error := (
			DirAccess.rename_absolute(
				final_absolute,
				backup_absolute
			)
		)

		if backup_error != OK:
			DirAccess.remove_absolute(
				temporary_absolute
			)

			return false
	elif FileAccess.file_exists(path):
		if DirAccess.remove_absolute(final_absolute) != OK:
			DirAccess.remove_absolute(temporary_absolute)
			return false


	var move_error := (
		DirAccess.rename_absolute(
			temporary_absolute,
			final_absolute
		)
	)


	if move_error != OK:
		# Restore previous save if replacement failed.
		if FileAccess.file_exists(
			backup_path
		):
			DirAccess.rename_absolute(
				backup_absolute,
				final_absolute
			)

		return false


	_preserve_backup.erase(path)
	return true

func record_unlocked_ending(ending: String) -> void:
	if ending not in preload("res://scripts/story/campaign_ending_resolver.gd").IDS: return
	var unlocked: Array = _profile.get("unlocked_endings", [])
	if ending in unlocked: return
	unlocked.append(ending)
	_profile["unlocked_endings"] = unlocked
	save_profile()
