@tool
extends Node2D
## Grouped historical competitors/judges; applause follows a recorded defeat.
@export var competitor: bool = false
@export var defeated: bool = false
func _draw() -> void:
	var count := 1 if competitor else 8
	for index in range(count):
		var p := Vector2(index % 4 * 18,floori(index / 4.0) * 19)
		draw_rect(Rect2(p + Vector2(-3,-18),Vector2(6,14)),Color(0.43,0.47,0.57,0.8))
		draw_rect(Rect2(p + Vector2(-4,-24),Vector2(8,6)),Color("b6a58e"))
		if competitor:
			draw_line(p + Vector2(4,-14),p + Vector2(10,-6 if defeated else -23),Color("b6a58e"),2)
		else:
			draw_line(p + Vector2(-7,-10),p + Vector2(-1,-15),Color("b6a58e"),1)
			draw_line(p + Vector2(7,-10),p + Vector2(1,-15),Color("b6a58e"),1)
