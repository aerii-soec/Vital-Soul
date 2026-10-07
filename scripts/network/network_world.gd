extends Node2D
## Reusable host-owned World. Room and player visibility wait for world readiness.

signal interaction_applied(peer_id: int, interaction_id: StringName)
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/network_player.tscn")
@export var room_scene: PackedScene
@export var initial_room_id: StringName = &"TestRoom"
@onready var players: Node2D = $Players
@onready var rooms: Node2D = $Rooms
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner
@onready var room_spawner: MultiplayerSpawner = $RoomSpawner
var current_room: RoomController
var _slots: Dictionary = {}
var _last_interaction: Dictionary[int, int] = {}

func _ready() -> void:
	add_to_group("active_game_world")
	spawner.spawn_function = _create_player
	room_spawner.spawn_function = _create_room
	NetworkManager.game_worlds_ready.connect(_spawn_roster)
	NetworkManager.peer_world_ready.connect(_on_peer_world_ready)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func _spawn_roster() -> void:
	if current_room == null:
		var room := room_spawner.spawn(initial_room_id) as RoomController
		_reveal_to_loaded_peers(room)
	for record in NetworkManager.players:
		spawn_player(record.peer_id)

func _create_room(id: Variant) -> Node:
	var room := room_scene.instantiate() as RoomController
	room.name = String(id)
	room.room_id = StringName(id)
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
		"position": current_room.get_spawn_position(record.slot), "name": record.display_name})
	_reveal_to_loaded_peers(player)

func _create_player(data: Variant) -> Node:
	var player := PLAYER_SCENE.instantiate() as PlayerController
	player.name = str(int(data.peer_id))
	player.peer_id = int(data.peer_id)
	player.position = to_local(data.position)
	player.display_name = String(data.name)
	player.set_multiplayer_authority(1)
	player.get_node("NetworkInput").set_multiplayer_authority(player.peer_id)
	var colors: Array[Color] = [Color.WHITE, Color(1, 0.8, 0.65), Color(0.7, 0.8, 1), Color(1, 0.7, 0.9)]
	player.get_node("AnimatedSprite2D").modulate = colors[int(data.slot)]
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

func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_slots.erase(peer_id)
	_last_interaction.erase(peer_id)
	var player := players.get_node_or_null(str(peer_id))
	if player != null:
		player.queue_free()

func request_interaction(id: StringName, expected_revision: int = -1) -> void:
	if not NetworkManager.simulation_started or NetworkManager.is_disconnecting or current_room == null:
		return
	var target := current_room.get_interactable(id)
	if target == null:
		return
	if expected_revision < 0:
		expected_revision = target.revision
	if multiplayer.is_server():
		_apply_interaction(1, id, expected_revision)
	else:
		_request_interaction.rpc_id(1, id, expected_revision)

@rpc("any_peer", "call_remote", "reliable")
func _request_interaction(id: StringName, expected_revision: int) -> void:
	if multiplayer.is_server():
		_apply_interaction(multiplayer.get_remote_sender_id(), id, expected_revision)

func _apply_interaction(peer_id: int, id: StringName, expected_revision: int) -> void:
	if DialogueManager.is_peer_blocked(peer_id):
		return
	if not multiplayer.is_server() or not NetworkManager.simulation_started or NetworkManager.is_disconnecting:
		return
	if current_room == null or not NetworkManager.is_peer_world_loaded(peer_id):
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
