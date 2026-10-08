extends Node2D
## A visual proxy; never simulates damage, input or authoritative positions.
var destination: Vector2
var tint: Color = Color.WHITE
var alive: bool = true
func _process(delta: float) -> void:
	position = position.lerp(destination, minf(1, delta * 18.0))
func _draw() -> void:
	var color := tint if alive else Color(0.4, 0.4, 0.4, 0.5)
	draw_rect(Rect2(-5, -5, 10, 10), color)
	draw_rect(Rect2(-2, -2, 4, 4), Color(0.12, 0.15, 0.2))
