@tool
extends Button
## A small focus/hover ornament; no input, navigation or audio behavior changes.
func _ready() -> void:
	for event in [focus_entered, focus_exited, mouse_entered, mouse_exited, resized]:
		event.connect(queue_redraw)

func _draw() -> void:
	if disabled or not (has_focus() or is_hovered()): return
	var center := Vector2(12, roundf(size.y * 0.5))
	var points := PackedVector2Array([center + Vector2(0, -4), center + Vector2(4, 0), center + Vector2(0, 4), center + Vector2(-4, 0)])
	draw_colored_polygon(points, Color("b59a62"))
