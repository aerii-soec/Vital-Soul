@tool
extends "res://scripts/art/world_art_visual.gd"
## One supplied sprite framed by stage effects; no extra animation is required.
var _opening := false
var _elapsed := 0.0
func _ready() -> void:
	super._ready()
	set_process(false)
func present_intro(enabled: bool) -> void:
	if _opening == enabled: return
	_opening = enabled
	_elapsed = 0
	set_process(enabled)
	queue_redraw()
func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
func _draw() -> void:
	if not _opening: return
	# A single crisp light, then standing silhouettes; visuals work muted.
	draw_colored_polygon(PackedVector2Array([Vector2(-3,-74),Vector2(-42,2),Vector2(42,2),Vector2(3,-74)]),Color(0.9,0.77,0.46,0.12))
	draw_line(Vector2(-42,2),Vector2(42,2),Color("cbb47f"),1)
	for index in range(12):
		var x := -70 + index * 12
		var standing := _elapsed > 0.35 + index * 0.06
		draw_rect(Rect2(x,-10 if standing else -5,3,9 if standing else 4),Color("766478"))
		if standing:
			draw_line(Vector2(x,-8),Vector2(x - 3,-11),Color("bda4c1"),1)
			draw_line(Vector2(x + 3,-8),Vector2(x + 6,-11),Color("bda4c1"),1)
