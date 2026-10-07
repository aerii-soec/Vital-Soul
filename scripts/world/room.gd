class_name RoomController
extends Node2D
## Room-local registry and synchronous transactions; no object kinds or names.

@export var room_id: StringName = &"TestRoom"
@export var spawn_offline_player: bool = false
var _interactables: Dictionary[StringName, Interactable] = {}

func _ready() -> void:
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
	var points := $SpawnPoints.get_children()
	return points[clampi(slot, 0, points.size() - 1)].global_position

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
