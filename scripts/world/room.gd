class_name RoomController
extends Node2D
## Room-local registry and synchronous transactions; no object kinds or names.

@export var room_id: StringName = &"TestRoom"
@export var spawn_offline_player: bool = false
@export_group("Audio")
@export var background_music: AudioStream
@export var ambience: AudioStream
var _interactables: Dictionary[StringName, Interactable] = {}
var generation: int = 0

@onready var _fx := preload("res://scripts/ui/pixel_fx.gd").new()

func _ready() -> void:
	add_child(_fx)
	# World-space accents outside the interaction registry.
	_fx.z_index = 0
	for i in range(4):
		var at := Vector2(78 + i * 158, 76 + posmod(i * 145, 202))
		_fx.play(&"dust-motes" if i % 2 == 0 else &"magic-motes", at, 1.0, Color(0.85, 0.8, 1, 0.42), true, i * 0.39)
	AudioManager.enter_room(self, background_music, ambience)
	for node in $Objects.find_children("*", "", true, false):
		if node is Interactable:
			register_interactable(node)
	if spawn_offline_player:
		var player: PlayerController = preload("res://scenes/player/player.tscn").instantiate()
		player.name = "Player"
		player.position = Vector2(320, 180)
		add_child(player)

func register_interactable(object: Interactable) -> void:
	if object.interaction_id.is_empty():
		return
	if _interactables.has(object.interaction_id) and _interactables[object.interaction_id] != object:
		push_error("Duplicate room interaction ID: " + String(object.interaction_id))
		object.enabled = false
		return
	_interactables[object.interaction_id] = object
	object.tree_exiting.connect(_unregister_interactable.bind(object.interaction_id, object), CONNECT_ONE_SHOT)

func get_spawn_position(slot: int) -> Vector2:
	if has_entry(&"default"): return get_entry_position(&"default", slot)
	var points := $SpawnPoints.get_children()
	return points[clampi(slot, 0, points.size() - 1)].global_position

func has_entry(entry: StringName) -> bool:
	return String(entry).is_valid_identifier() and get_node_or_null("Entries/" + String(entry)) is RoomEntry

func get_entry_position(entry: StringName, slot: int) -> Vector2:
	return (get_node("Entries/" + String(entry)) as RoomEntry).position_for_slot(slot)

func get_entry_facing(entry: StringName) -> Vector2:
	return (get_node("Entries/" + String(entry)) as RoomEntry).facing.normalized()

func capture_state() -> Dictionary:
	var state: Dictionary = {}
	for id in _interactables:
		var object: Interactable = _interactables[id]
		var values := {"revision": object.revision}
		if object is StatefulInteractable: values["active"] = object.active
		state[String(id)] = values
	return state

func restore_state(state: Dictionary) -> void:
	for node in $Objects.find_children("*", "", true, false):
		if node is Interactable and state.has(String(node.interaction_id)):
			if not state[String(node.interaction_id)] is Dictionary: continue
			var values: Dictionary = state[String(node.interaction_id)]
			var revision: Variant = values.get("revision", 0)
			if (revision is int or revision is float) and is_finite(float(revision)):
				node.revision = maxi(0, int(revision))
			if node is StatefulInteractable and values.get("active", false) is bool:
				node.active = values.get("active", false)

func get_interactable(id: StringName) -> Interactable:
	return _interactables.get(id)

func apply_interaction(object: Interactable, expected_revision: int, context: InteractionContext) -> InteractionResult:
	if not is_multiplayer_authority() or not object.affects_world_state():
		return InteractionResult.rejected()
	if object.revision != expected_revision:
		return InteractionResult.rejected("Object changed. Interact again.")
	var members := object.transaction_members()
	for member in members:
		if get_interactable(member.interaction_id) != member:
			return InteractionResult.rejected("The interaction is not configured in this room.")
	# Handlers are synchronous: validation, writes and revision increments are atomic.
	var result := object.execute_authoritative(context)
	if result.success:
		for member in members:
			member.revision += 1
	return result

func _unregister_interactable(id: StringName, object: Interactable) -> void:
	if _interactables.get(id) == object:
		_interactables.erase(id)
