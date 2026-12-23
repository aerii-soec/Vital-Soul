@tool
extends Polygon2D
## Crisp, font-independent exclamation mark for world interaction markers.
func _draw() -> void:
	var ink := Color("ffe184")
	var outline := Color("17131e")
	draw_rect(Rect2(-4,-25,8,13),outline)
	draw_rect(Rect2(-4,-9,8,8),outline)
	draw_rect(Rect2(-2,-23,4,9),ink)
	draw_rect(Rect2(-2,-7,4,4),ink)
