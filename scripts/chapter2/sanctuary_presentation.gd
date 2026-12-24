extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## Swaying roots and a short, host-cued flowering.
@export var sanctuary: bool = false
var _field := false
var _sprout := 0.0


func pulse(level: int) -> void:
	_field = level > 0
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	_sprout = move_toward(_sprout, 1.0 if _field else 0.0, delta * 1.8)


func _draw() -> void:
	for x in [64, 571]:
		Art.shadow(self, x, 106, 105)
		Art.place(self, Art.ROOTS, x, 106, 106 if x < 320 else -106, 99, Color("a0afb6"))
		Art.place(self, Art.LOG, x, 333, 87, 50, Color("abb4b0"))
		var time: float = phase * TAU / 48.0 + x
		var twig := Vector2(x + 19 * (-1 if x > 320 else 1), 60)
		Art.turn(self, Art.BLOOMS, twig, sin(time) * 0.15, 35, 19, Color("b6b9cc"))
		Art.light(self, twig, 37, 29, Color(Art.HONEY, 0.15 + 0.09 * sin(time)))
	if not sanctuary: return
	var tint := Color("cef1ba") if _field else Color("8593a5")
	Art.light(self, Vector2(320, 225), 224, 97, Color(tint, 0.24 if _field else 0.06))
	for i in 4:
		var point := Vector2(242 + i * 52, 243 + (i % 2) * 14)
		Art.place(self, Art.REEDS, point.x, point.y, 32, 19, tint)
		var growth := smoothstep(0.10 * i, 0.60 + 0.10 * i, _sprout)
		if growth > 0:
			Art.place(self, Art.BLOOMS, point.x, point.y, 32, roundi(6 + 14 * growth), Color(tint, growth))
		if _field:
			Art.light(self, point - Vector2(0, 10), 51, 46, Color(Color("97f5bf"), growth * 0.5))
