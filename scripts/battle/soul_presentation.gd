extends Node2D
## A visual proxy; never simulates damage, input or authoritative positions.
var destination: Vector2:
	set(value):
		destination = value
		if is_node_ready(): set_process(is_visible_in_tree() and not position.is_equal_approx(destination))
var tint: Color = Color.WHITE:
	set(value):
		tint = value
		_update_appearance()
var alive: bool = true:
	set(value):
		alive = value
		_update_appearance()
var identifier: String = "?"

func _ready() -> void:
	_update_appearance()

func _update_appearance() -> void:
	if not is_node_ready(): return
	$Visual.modulate = tint if alive else Color(0.4, 0.4, 0.4, 0.5)
	queue_redraw()
func _process(delta: float) -> void:
	position = position.lerp(destination, minf(1, delta * 18.0))
	if position.is_equal_approx(destination):
		position = destination
		set_process(false)
func _draw() -> void:
	var color := (
		tint
		if alive
		else Color(0.4, 0.4, 0.4, 0.5)
	)

	if not $Visual.has_art():
		draw_rect(Rect2(-7, -7, 14, 14), Color(0.03, 0.04, 0.06))
		draw_rect(Rect2(-6, -6, 12, 12), color)
		draw_rect(Rect2(-3, -3, 6, 6), Color(0.12, 0.15, 0.2))

	draw_string(
		ThemeDB.fallback_font,
		Vector2(-3, 4),
		identifier,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		Color.WHITE
	)
