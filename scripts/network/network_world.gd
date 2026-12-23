extends Node2D
## Reusable host-owned World. Room and player visibility wait for world readiness.

signal interaction_applied(peer_id: int, interaction_id: StringName)
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/network_player.tscn")
@export var room_scene: PackedScene
@export var initial_room_id: StringName = &"TestRoom"
@export var room_definitions: Array[RoomDefinition] = []
@export var offline_mode: bool = false
@onready var transitions: Node = $Transitions
@onready var battle: CanvasLayer = $Battle
@onready var players: Node2D = $Players
@onready var rooms: Node2D = $Rooms
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner
@onready var room_spawner: MultiplayerSpawner = $RoomSpawner
var current_room: RoomController
var current_entry: StringName = &"default"
var room_epoch: int = 0
var _room_states: Dictionary = {}
var _slots: Dictionary = {}
var _last_interaction: Dictionary[int, int] = {}

func _ready() -> void:
	add_to_group("active_game_world")
	SaveManager.bind_world(self)
	spawner.spawn_function = _create_player
	room_spawner.spawn_function = _create_room
	NetworkManager.game_worlds_ready.connect(_spawn_roster)
	NetworkManager.peer_world_ready.connect(_on_peer_world_ready)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if offline_mode: _start_offline.call_deferred()

func _spawn_roster() -> void:
	if current_room == null:
		var room := room_spawner.spawn(initial_room_id) as RoomController
		_reveal_to_loaded_peers(room)
	for record in NetworkManager.players:
		spawn_player(record.peer_id)

func _create_room(data: Variant) -> Node:
	var descriptor: Dictionary = data if data is Dictionary else {"room_id": String(data), "epoch": 0, "entry": "default", "state": {}}
	var id := StringName(descriptor.room_id)
	room_epoch = int(descriptor.epoch)
	current_entry = StringName(descriptor.entry)
	var room := scene_for_room(id).instantiate() as RoomController
	room.spawn_offline_player = false
	room.name = String(id) if room_epoch == 0 else "%s_%d" % [id, room_epoch]
	room.room_id = id
	room.generation = room_epoch
	room.restore_state(descriptor.get("state", {}))
	room.set_multiplayer_authority(1)
	current_room = room
	return room

func spawn_player(peer_id: int) -> void:
	if not multiplayer.is_server() or not NetworkManager.simulation_started or NetworkManager.is_disconnecting:
		return
	if not NetworkManager.is_peer_world_loaded(peer_id) or current_room == null:
		return
	if _slots.has(peer_id) or players.has_node(str(peer_id)):
		return
	var record := NetworkManager.get_player(peer_id)
	if record == null or _slots.size() >= NetworkManager.MAX_PLAYERS:
		return
	_slots[peer_id] = record.slot
	var player := spawner.spawn({"peer_id": peer_id, "slot": record.slot,
		"position": current_room.get_entry_position(current_entry, record.slot), "facing": current_room.get_entry_facing(current_entry), "name": record.display_name, "character_id": record.character_id})
	_reveal_to_loaded_peers(player)

func _create_player(data: Variant) -> Node:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	player.name = str(int(data.peer_id))
	player.peer_id = int(data.peer_id)
	player.position = to_local(data.position)
	player.last_facing_direction = data.get("facing", Vector2.DOWN)
	player.display_name = String(data.name)
	player.character_id = PlayableCharacters.clean_id(String(data.get("character_id", PlayableCharacters.for_slot(int(data.slot)))))
	player.set_multiplayer_authority(1)
	player.get_node("NetworkInput").set_multiplayer_authority(player.peer_id)
	# Production character colors belong to their artwork, not a slot-wide tint.
	player.get_node("AnimatedSprite2D").modulate = Color.WHITE
	return player

func _reveal_to_loaded_peers(node: Node) -> void:
	var sync: MultiplayerSynchronizer = node.get_node("StateSynchronizer")
	for peer_id in NetworkManager.get_loaded_peers():
		if peer_id != 1:
			sync.set_visibility_for(peer_id, true)

func _on_peer_world_ready(peer_id: int) -> void:
	# Reveal existing state only after the joiner has matching spawner paths.
	for node in rooms.get_children() + players.get_children():
		var sync: MultiplayerSynchronizer = node.get_node("StateSynchronizer")
		sync.set_visibility_for(peer_id, true)
	spawn_player(peer_id)
	transitions.include_peer(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_slots.erase(peer_id)
	_last_interaction.erase(peer_id)
	var player := players.get_node_or_null(str(peer_id))
	if player != null:
		player.queue_free()

func request_interaction(id: StringName, expected_revision: int = -1, expected_epoch: int = -1) -> void:
	if (not offline_mode and not NetworkManager.simulation_started) or NetworkManager.is_disconnecting or not is_instance_valid(current_room):
		return
	if expected_epoch < 0: expected_epoch = room_epoch
	var target := current_room.get_interactable(id)
	if target == null:
		return
	if expected_revision < 0:
		expected_revision = target.revision
	if multiplayer.is_server():
		_apply_interaction(1, id, expected_revision, expected_epoch)
	else:
		_request_interaction.rpc_id(1, id, expected_revision, expected_epoch)

@rpc("any_peer", "call_remote", "reliable")
func _request_interaction(id: StringName, expected_revision: int, expected_epoch: int) -> void:
	if multiplayer.is_server():
		_apply_interaction(multiplayer.get_remote_sender_id(), id, expected_revision, expected_epoch)

func _apply_interaction(peer_id: int, id: StringName, expected_revision: int, expected_epoch: int) -> void:
	if SaveManager.is_loading_campaign(): return
	for flow in get_tree().get_nodes_in_group("arrival_flow") + get_tree().get_nodes_in_group("world_sequence_input"):
		if flow.blocks_input(): return
	if battle.controller.is_active(): return
	if transitions.busy or expected_epoch != room_epoch: return
	if (
		DialogueManager.is_peer_blocked(peer_id)
		or ChoiceManager.is_peer_blocked(peer_id)
	):
		return
	if not multiplayer.is_server() or (not offline_mode and not NetworkManager.simulation_started) or NetworkManager.is_disconnecting:
		return
	if not is_instance_valid(current_room) or (not offline_mode and not NetworkManager.is_peer_world_loaded(peer_id)):
		return
	var player := players.get_node_or_null(str(peer_id)) as PlayerController
	var object := current_room.get_interactable(id)
	if player == null or object == null:
		return
	var interactor: PlayerInteractor = player.get_node("Interactor")
	if not interactor.can_reach(object):
		_send_feedback(peer_id, "Move closer to interact.")
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_interaction.get(peer_id, -1000)) < 150:
		return
	_last_interaction[peer_id] = now
	var context := InteractionContext.new()
	context.actor = player
	for occupant in players.get_children():
		context.players.append(occupant)
	var result := current_room.apply_interaction(object, expected_revision, context)
	if result.success:
		interaction_applied.emit(peer_id, id)
	if not result.message.is_empty():
		_send_feedback(peer_id, result.message)

func _send_feedback(peer_id: int, message: String) -> void:
	if peer_id == 1:
		get_tree().call_group("interaction_feedback", "show_notice", message)
	else:
		_interaction_feedback.rpc_id(peer_id, message)

@rpc("authority", "call_remote", "reliable")
func _interaction_feedback(message: String) -> void:
	get_tree().call_group("interaction_feedback", "show_notice", message)

func scene_for_room(id: StringName) -> PackedScene:
	if id == initial_room_id: return room_scene
	for definition in room_definitions:
		if definition.room_id == id: return definition.scene
	return null

func validate_destination(id: StringName, spawn_entry: StringName) -> bool:
	var scene := scene_for_room(id)
	if scene == null: return false
	var candidate := scene.instantiate() as RoomController
	if candidate == null: return false
	var valid := candidate.has_entry(spawn_entry)
	candidate.free()
	return valid

func loaded_peer_ids() -> Array[int]:
	var ids: Array[int] = [1]
	return ids if offline_mode else NetworkManager.get_loaded_peers()

func replace_room(id: StringName, spawn_entry: StringName, generation: int) -> void:
	var old := current_room
	_room_states[String(old.room_id)] = old.capture_state()
	current_room = null
	rooms.remove_child(old)
	old.queue_free()
	await get_tree().process_frame
	if not is_inside_tree(): return
	var descriptor := {"room_id": String(id), "epoch": generation, "entry": String(spawn_entry), "state": _room_states.get(String(id), {})}
	if offline_mode: rooms.add_child(_create_room(descriptor))
	else:
		var room := room_spawner.spawn(descriptor)
		_reveal_to_loaded_peers(room)
		for record in NetworkManager.players: spawn_player(record.peer_id)
	for player in players.get_children():
		var record := NetworkManager.get_player(player.peer_id)
		if not offline_mode and record == null: continue
		var slot: int = 0 if offline_mode else record.slot
		player.global_position = current_room.get_entry_position(spawn_entry, slot)
		player.last_facing_direction = current_room.get_entry_facing(spawn_entry)
		player.velocity = Vector2.ZERO
		player.movement_state = false
		player.refresh_replica_visuals()
	_last_interaction.clear()

func player_arrivals() -> Dictionary:
	var result: Dictionary = {}
	for player in players.get_children():
		if not offline_mode and not NetworkManager.is_peer_world_loaded(player.peer_id): continue
		result[str(player.peer_id)] = {"position": player.global_position, "facing": player.last_facing_direction}
	return result

func apply_arrivals(arrivals: Dictionary) -> void:
	for id in arrivals:
		var player := players.get_node_or_null(String(id)) as PlayerController
		if player == null: continue
		player.global_position = arrivals[id].position
		player.last_facing_direction = arrivals[id].facing
		player.velocity = Vector2.ZERO
		player.movement_state = false
		player.refresh_replica_visuals()
		var smoothing := player.get_node_or_null("RemoteSmoothing")
		if smoothing != null: smoothing.reset_after_teleport()

func _start_offline() -> void:
	if not is_inside_tree(): return
	rooms.add_child(_create_room(initial_room_id))
	var player := preload("res://scenes/player/player.tscn").instantiate() as PlayerController
	player.name = "1"
	player.position = current_room.get_spawn_position(0)
	players.add_child(player)
func capture_save_state() -> Dictionary:
	var saved_room_states := _room_states.duplicate(true)

	# _room_states contains rooms we've already left.
	# The current room has not been placed there yet,
	# so capture it now.
	if is_instance_valid(current_room):
		saved_room_states[String(current_room.room_id)] = (
			current_room.capture_state()
		)

	return {
		"current_room": (
			String(current_room.room_id)
			if is_instance_valid(current_room)
			else String(initial_room_id)
		),

		"current_entry": String(current_entry),

		"room_states": saved_room_states
	}
func can_restore_save_state(saved: Dictionary) -> bool:
	if not saved.get("current_room", String(initial_room_id)) is String or not saved.get("current_entry", "default") is String:
		return false
	var states: Variant = saved.get("room_states", {})
	if not states is Dictionary: return false
	for id in states:
		if not id is String or not states[id] is Dictionary: return false
	var room_id := StringName(
		saved.get(
			"current_room",
			String(initial_room_id)
		)
	)

	var entry_id := StringName(
		saved.get(
			"current_entry",
			"default"
		)
	)

	return validate_destination(
		room_id,
		entry_id
	)
func restore_save_state(saved: Dictionary) -> bool:
	# Only host/offline authority can restore world state.
	if (
		NetworkManager.is_session_active()
		and not multiplayer.is_server()
	):
		return false

	if transitions.busy:
		return false

	if battle.controller.is_active():
		return false

	if not can_restore_save_state(saved):
		return false


	var room_id := StringName(
		saved.get(
			"current_room",
			String(initial_room_id)
		)
	)

	var entry_id := StringName(
		saved.get(
			"current_entry",
			"default"
		)
	)

	var saved_states = saved.get(
		"room_states",
		{}
	)

	if not saved_states is Dictionary:
		saved_states = {}


	# Install all previously saved room state.
	_room_states = saved_states.duplicate(true)

	current_entry = entry_id

	# Remove current room WITHOUT writing its current
	# temporary state over the saved state.
	var old_room := current_room
	current_room = null

	if is_instance_valid(old_room):
		rooms.remove_child(old_room)
		old_room.queue_free()

		await get_tree().process_frame


	room_epoch += 1

	var descriptor := {
		"room_id": String(room_id),
		"epoch": room_epoch,
		"entry": String(entry_id),
		"state": _room_states.get(
			String(room_id),
			{}
		)
	}


	if offline_mode:
		rooms.add_child(
			_create_room(descriptor)
		)

	else:
		var room := (
			room_spawner.spawn(descriptor)
			as RoomController
		)

		if room == null:
			return false

		_reveal_to_loaded_peers(room)


	# Put all existing players at the saved room entry.
	for player in players.get_children():
		var slot := 0

		if not offline_mode:
			var record := NetworkManager.get_player(
				player.peer_id
			)

			if record != null:
				slot = record.slot

		player.global_position = (
			current_room.get_entry_position(
				entry_id,
				slot
			)
		)

		player.last_facing_direction = (
			current_room.get_entry_facing(
				entry_id
			)
		)

		player.velocity = Vector2.ZERO
		player.movement_state = false
		player.refresh_replica_visuals()

		var smoothing := player.get_node_or_null(
			"RemoteSmoothing"
		)

		if smoothing != null:
			smoothing.reset_after_teleport()


	_last_interaction.clear()

	return true
