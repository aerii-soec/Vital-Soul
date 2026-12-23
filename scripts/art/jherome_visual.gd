@tool
extends "res://scripts/art/world_art_visual.gd"
func has_presentation() -> bool: return true
func _draw() -> void:
	if not _has_art:
		draw_rect(Rect2(-10,-36,20,35),Color("423349"))
		draw_circle(Vector2(0,-42),9,Color("d2cbb5"))
		draw_line(Vector2(-5,-28),Vector2(7,-8),Color("bda378"),2)
	draw_line(Vector2(12,-6),Vector2(25,-32),Color("e4ce97"),2)
	draw_rect(Rect2(-19,-15,13,10),Color("8e7994"))
