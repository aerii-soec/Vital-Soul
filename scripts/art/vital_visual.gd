@tool
extends "res://scripts/art/world_art_visual.gd"
var _route := ""
var _meter := 0.0
var _aspect := -1
func present_vital_aspect(pattern: String) -> void:
	_aspect=["vital_claim_of_will","vital_claim_of_heart","vital_claim_of_mind","vital_claim_of_spark"].find(pattern)
	queue_redraw()
func has_presentation() -> bool: return true
func present_vital(route: String, meter: float) -> void:
	_route=route
	_meter=meter
	queue_redraw()
func _draw() -> void:
	var colors := [Color("f2b34f"),Color("65d6eb"),Color("b98be9"),Color("86db80")]
	for slot in range(4):
		var tint: Color=colors[slot]
		if _route=="genocide" and _meter >= (slot+1)*25: tint=Color("3a3542")
		draw_arc(Vector2(0,-30),31,slot*TAU/4+0.1,(slot+1)*TAU/4-0.1,12,Color(tint,0.55),1)
	if _aspect>=0: draw_circle(Vector2(0,-29),3,colors[_aspect])
	if _has_art: return
	# Visible fallback if the user later empties their SpriteFrames.
	draw_rect(Rect2(-9,-30,18,28),Color("555367"))
	draw_circle(Vector2(0,-39),8,Color("e6dce1"))
	draw_line(Vector2(-8,-43),Vector2(8,-43),Color("f2edf5"),4)
