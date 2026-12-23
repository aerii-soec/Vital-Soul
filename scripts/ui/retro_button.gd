@tool
extends Button
## A small focus/hover ornament; no input, navigation or audio behavior changes.
var _fx: Node2D
func _ready() -> void:
	if not Engine.is_editor_hint():
		_fx = preload("res://scripts/ui/pixel_fx.gd").new()
		add_child(_fx)
		button_down.connect(_ripple)
	for event in [focus_entered, focus_exited, mouse_entered, mouse_exited, resized]:
		event.connect(queue_redraw)

func _ripple() -> void:
	var point := get_local_mouse_position()
	if not Rect2(Vector2.ZERO, size).has_point(point): point = size * 0.5
	_fx.play(&"click-ripple", point, 1.0, Color(1, 0.9, 0.75, 0.75))

func _draw() -> void:
	if disabled or not (has_focus() or is_hovered()): return
	var center := Vector2(12, roundf(size.y * 0.5))
	var points := PackedVector2Array([center + Vector2(0, -4), center + Vector2(4, 0), center + Vector2(0, 4), center + Vector2(-4, 0)])
	draw_colored_polygon(points, Color("b59a62"))
