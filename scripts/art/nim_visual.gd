@tool
extends "res://scripts/art/world_art_visual.gd"
func has_presentation() -> bool: return true
func _draw() -> void:
	if _has_art: return
	draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-8,-32),Vector2(8,-32),Vector2(13,0)]),Color("77638f"))
	draw_circle(Vector2(0,-39),8,Color("d6c5d9"))
	draw_line(Vector2(-7,-41),Vector2(7,-41),Color("b8d0dc"),2)
