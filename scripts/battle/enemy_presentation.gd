extends Control
## Placeholder drawing only. Enemy rules are in BattleModel/definition data.
func _draw() -> void:
	var center := size * 0.5
	draw_rect(Rect2(center + Vector2(-15, -15), Vector2(30, 30)), Color(0.65, 0.7, 0.75))
	draw_rect(Rect2(center + Vector2(-5, -5), Vector2(10, 10)), Color(0.2, 0.3, 0.4), false, 2)
