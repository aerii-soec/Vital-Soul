extends Node2D
## Static roots and brief field activation; scenery never owns story state.
@export var sanctuary: bool = false
var _field := false
func pulse(level: int) -> void:
	_field = level > 0
	queue_redraw()
func _draw() -> void:
	var timber := Color("635943")
	for x in [93,546]:
		draw_line(Vector2(x,63),Vector2(x + 16,132),timber,4)
		draw_line(Vector2(x + 16,132),Vector2(x - 24,172),timber,3)
		draw_line(Vector2(x + 16,132),Vector2(x + 36,184),timber,3)
	if not sanctuary: return
	var tint := Color("acd0b8") if _field else Color("687d69")
	draw_rect(Rect2(218,187,204,88),tint,false,2)
	if _field:
		for index in range(4):
			var point := Vector2(262 + index * 38,250)
			draw_line(Vector2(320,196),point,tint,1)
			draw_circle(point,7,tint,false,1)
