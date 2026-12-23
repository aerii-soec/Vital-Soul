@tool
extends Node2D
## Static pixel oval; redraw only when edited. No lights, shaders, or polling.
@export var shadow_size: Vector2 = Vector2(18,6):
	set(value):
		shadow_size = value
		queue_redraw()
@export var shadow_color: Color = Color(0.02,0.025,0.035,0.3):
	set(value):
		shadow_color = value
		queue_redraw()

func _draw() -> void:
	var width := clampi(roundi(shadow_size.x),2,128)
	var height := clampi(roundi(shadow_size.y),2,32)
	for row in range(height):
		var y := (row + 0.5) / height * 2.0 - 1.0
		var span := maxi(2,roundi(width * sqrt(maxf(0,1.0 - y * y))))
		draw_rect(Rect2(-floorf(span * 0.5),row - floorf(height * 0.5),span,1),shadow_color)
