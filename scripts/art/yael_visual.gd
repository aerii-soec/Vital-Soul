@tool
extends "res://scripts/art/world_art_visual.gd"
var awakening := 0.0
var awake := false
func has_presentation() -> bool: return true
func present_attack(_pattern: String, final: bool) -> void:
	awake = final
	queue_redraw()
func present_awakening(value: float, final: bool) -> void:
	awakening = value
	awake = final
	queue_redraw()
func _draw() -> void:
	if _has_art: return
	# Replaceable, low sloth silhouette; no pacing, standing or humanoid robes.
	draw_style_box(_body(Color("443154")),Rect2(-30,-29,60,27))
	draw_style_box(_body(Color("75617e")),Rect2(-9,-22,29,18))
	draw_style_box(_body(Color("574065")),Rect2(-28,-36,28,27))
	draw_style_box(_body(Color("b4a2b9")),Rect2(-24,-32,20,18))
	for x in [-20,-11]:
		draw_line(Vector2(x,-24),Vector2(x + 4,-24),Color("49365e"),2)
		if awake or awakening >= 75: draw_rect(Rect2(x + 1,-27,2,5),Color("bba0f1"))
	for x in [9,22]:
		draw_rect(Rect2(x,-7,11,7),Color("574065"))
		for claw in range(3): draw_line(Vector2(x + claw * 3,-1),Vector2(x + claw * 3 + 1,3),Color("d7c9d9"),1)
	draw_arc(Vector2(12,-19),5,0.6,5.4,12,Color("c5b0df"),1)
	for point in [Vector2(23,-22),Vector2(4,-27),Vector2(27,-13)]: draw_rect(Rect2(point,Vector2(2,2)),Color("b3a1d0"))
func _body(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(7)
	box.corner_detail = 1
	return box
