@tool
extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## The defeated competitor lowers their sword. Both stands still applaud.
@export var competitor := false
@export var defeated := false


func _draw() -> void:
	var count := 1 if competitor else 8
	for i in count:
		var p := Vector2(i % 4 * 18, floori(i / 4.0) * 19)
		Art.shadow(self, p.x, p.y, 18, 6)
		Art.place(self, Art.GUEST if competitor else Art.ECHO, p.x, p.y, 17, 24, Color("c5c9e0ed"))
		if competitor:
			var sway := sin(phase * TAU / 32.0) * 0.054
			var tilt := (2.4 if defeated else 0.45) + sway
			Art.turn(self, Art.SWORD, p + Vector2(9, -7 if defeated else -18), tilt, 8, 18)
		else:
			Art.applause(self, p, phase + i % 3)
