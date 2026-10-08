class_name RoomExit
extends Interactable
@export var destination_room: StringName
@export var destination_entry: StringName = &"default"

func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and world.transitions.begin(destination_room, destination_entry):
		return InteractionResult.accepted()
	return InteractionResult.rejected("The exit is unavailable right now.")

func _draw() -> void:
	draw_rect(Rect2(-12, -18, 24, 20), Color(0.65, 0.75, 0.85), false, 2)
