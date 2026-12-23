extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## Static roots and brief field activation; scenery never owns story state.
@export var sanctuary: bool = false
var _field := false
func pulse(level: int) -> void:
	_field = level > 0
	queue_redraw()
func _draw() -> void:
	for x in [64, 571]:
		Art.shadow(self, x, 106, 105)
		Art.place(self, Art.ROOTS, x, 106, 106 if x < 320 else -106, 99, Color("a0afb6"))
		Art.place(self, Art.LOG, x, 333, 87, 50, Color("abb4b0"))
	if not sanctuary: return
	var tint := Color("cef1ba") if _field else Color("8593a5")
	Art.light(self, Vector2(320, 225), 224, 97, Color(tint, 0.24 if _field else 0.06))
	for i in 4:
		var point := Vector2(242 + i * 52, 243 + (i % 2) * 14)
		Art.place(self, Art.BLOOMS if _field else Art.REEDS, point.x, point.y, 32, 19, tint)
		if _field:
			Art.light(self, point - Vector2(0, 10), 51, 46, Color("97f5bf77"))
