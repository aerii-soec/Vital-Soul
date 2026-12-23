@tool
extends "res://scripts/art/world_art_visual.gd"
## Replaceable caretaker placeholder. Mother of Monsters is a role, not a species.
var _aware := false
var _serious := false
var _clock := 0.0
var _redraw := 0.0
func _ready() -> void:
	placeholder = 4
	super._ready()
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())
func _on_visibility_changed() -> void:
	super._on_visibility_changed()
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())
func has_presentation() -> bool: return true
func pulse(level: int) -> void:
	_aware = level > 0
	_serious = level > 1
	queue_redraw()
func present_attack(_pattern: String, finale: bool) -> void: pulse(2 if finale else 1)
func _process(delta: float) -> void:
	_clock += delta
	_redraw += delta
	if _redraw >= 0.16:
		_redraw = 0
		queue_redraw()
func _draw() -> void:
	if _has_art: return
	var outline := Color("282d32")
	var cloth := Color("697969")
	var skin := Color("c6bca7")
	var lift := -1.0 if fmod(_clock,4) > 2 else 0.0
	for x in [-11,4]: draw_rect(Rect2(x,-3,8,5),outline)
	draw_rect(Rect2(-18,-33 + lift,36,30),outline)
	draw_rect(Rect2(-15,-31 + lift,30,27),cloth)
	draw_rect(Rect2(-8,-49 + lift,16,20),skin)
	draw_rect(Rect2(-13,-47 + lift,26,15),outline)
	draw_rect(Rect2(-10,-46 + lift,20,14),skin)
	for x in [-15,11]: draw_rect(Rect2(x,-52 + lift,4,11),Color("998e73"))
	draw_rect(Rect2(-7 if _aware else -9,-38 + lift,4,2),outline)
	draw_rect(Rect2(3 if _aware else 1,-38 + lift,4,2),outline)
	draw_rect(Rect2(-3,-32 + lift,6,1),outline)
	draw_rect(Rect2(-16,-27 + lift,32,4),Color("b9a581"))
	draw_line(Vector2(-12,-24 + lift),Vector2(9,-7),Color("b9a581"),2)
	if _serious: draw_rect(Rect2(-2,-20 + lift,4,8),Color("c7d0b1"))
