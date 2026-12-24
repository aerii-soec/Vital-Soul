class_name RoomExit
extends Interactable
const ExitArt := preload("res://scripts/art/room_art.gd")
var _gate_closed := false
@export var destination_room: StringName
@export var destination_entry: StringName = &"default"

func _ready() -> void:
	for key in ["Caption", "Label"]:
		var caption := get_node_or_null(key) as Label
		if not caption:
			continue
		caption.z_index = 12
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position.y = 5.0 if position.y < 286 else -48.0
		caption.add_theme_font_override("font", MidnightUI.SMALL)
		caption.add_theme_font_size_override("font_size", MidnightUI.DETAIL)
		caption.add_theme_constant_override("outline_size", 4)
		caption.add_theme_color_override("font_outline_color", Color("090916"))
		caption.add_theme_color_override("font_color", Color("ffe3a4"))

func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and world.transitions.begin(destination_room, destination_entry):
		return InteractionResult.accepted()
	return InteractionResult.rejected("The exit is unavailable right now.")

func _draw() -> void:
	var width := -29 if position.x < 320 else 29
	ExitArt.shadow(self, 0, 0, 39, 12)
	ExitArt.place(self, ExitArt.LOCK if _gate_closed else ExitArt.SIGN, 0, 2, width, 27)
