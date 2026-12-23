@tool
extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## Grouped historical competitors/judges; applause follows a recorded defeat.
@export var competitor: bool = false
@export var defeated: bool = false
func _draw() -> void:
	var count := 1 if competitor else 8
	for index in range(count):
		var p := Vector2(index % 4 * 18,floori(index / 4.0) * 19)
		Art.shadow(self, p.x, p.y, 18, 6)
		Art.place(self, Art.GUEST if competitor else Art.ECHO, p.x, p.y, 17, 24, Color("c5c9e0dc"))
		if competitor:
			draw_line(p + Vector2(4,-14),p + Vector2(10,-6 if defeated else -23),Color("b6a58e"),2)
		else:
			draw_line(p + Vector2(-7,-10),p + Vector2(-1,-15),Color("b6a58e"),1)
			draw_line(p + Vector2(7,-10),p + Vector2(1,-15),Color("b6a58e"),1)
