@tool
extends "res://scripts/art/world_art_visual.gd"
var _guard := false
var _heated := false
var _intro := false
func present_intro(enabled: bool) -> void:
	_intro = enabled
	queue_redraw()
func present_attack(pattern: String, final: bool) -> void:
	_guard = pattern == "cracked_guard"
	_heated = final or pattern in ["rupture_spiral","molten_fracture"]
	queue_redraw()
func present_fracture(pressure: float, guard: bool) -> void:
	_guard = guard
	_heated = pressure >= 67
	queue_redraw()
func _draw() -> void:
	var stone := Color("96908b") if _guard else Color("716e79")
	var heat := Color("ee944e") if _heated or _intro else Color("b9987b")
	if not _has_art:
		# Readable temporary gargoyle silhouette, replaced only by valid user frames.
		for side in [-1,1]:
			draw_colored_polygon(PackedVector2Array([Vector2(side * 7,-31),Vector2(side * 29,-45),Vector2(side * 23,-15),Vector2(side * 12,-22)]),stone.darkened(0.18))
			draw_rect(Rect2(side * 9 - 4,-5,9,7),stone)
		draw_rect(Rect2(-12,-32,24,28),stone)
		draw_rect(Rect2(-9,-45,18,13),stone.lightened(0.15))
		for side in [-1,1]: draw_colored_polygon(PackedVector2Array([Vector2(side * 6,-43),Vector2(side * 11,-53),Vector2(side * 3,-45)]),stone)
		draw_line(Vector2(0,-31),Vector2(3,-22),heat,2)
		draw_line(Vector2(3,-22),Vector2(-3,-15),heat,2)
		draw_rect(Rect2(-6,-40,3,2),heat)
		draw_rect(Rect2(3,-40,3,2),heat)
		draw_line(Vector2(17,3),Vector2(17,-51),Color("c5b09a"),2)
		draw_colored_polygon(PackedVector2Array([Vector2(12,-48),Vector2(17,-60),Vector2(22,-48)]),heat)
	if _guard: draw_arc(Vector2(0,-21),23,-PI,0,16,Color("d5d0b8"),3)
	if _intro: draw_arc(Vector2(0,-20),29,0,TAU,24,heat,2)
