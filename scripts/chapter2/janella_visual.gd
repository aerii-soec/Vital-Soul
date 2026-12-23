@tool
extends "res://scripts/art/world_art_visual.gd"
## Neutral monster placeholder, not a species redesign. Optional SpriteFrames win.
var _clock := 0.0
var _redraw_clock := 0.0
var _serious := false
func _ready() -> void:
	placeholder = 4
	super._ready()
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())
func _on_visibility_changed() -> void:
	super._on_visibility_changed()
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())
func has_presentation() -> bool: return true
func pulse(level: int) -> void:
	_serious = level > 0
	queue_redraw()
func present_attack(_pattern: String, finale: bool) -> void: pulse(1 if finale else 0)
func _process(delta: float) -> void:
	_clock += delta
	_redraw_clock += delta
	if _redraw_clock >= 0.15:
		_redraw_clock = 0
		queue_redraw()
func _draw() -> void:
	if _has_art: return
	var lift := -1.0 if fmod(_clock,3.2) > 1.6 else 0.0
	var outline := Color("2c303e")
	# Modest feet, loose mantle and an unmistakably nonhuman silhouette.
	for x in [-10,4]: draw_rect(Rect2(x,-4,7,6),outline)
	draw_rect(Rect2(-15,-28 + lift,30,25),outline)
	draw_rect(Rect2(-12,-27 + lift,24,21),Color("758c82"))
	draw_rect(Rect2(-12,-47 + lift,24,22),outline)
	draw_rect(Rect2(-10,-45 + lift,20,18),Color("c7b8a8"))
	draw_rect(Rect2(-16,-45 + lift,6,9),Color("c7b8a8"))
	draw_rect(Rect2(10,-45 + lift,6,9),Color("c7b8a8"))
	for x in [-7,3]: draw_rect(Rect2(x,-37 + lift,4,2 if not _serious else 3),outline)
	draw_rect(Rect2(-3,-30 + lift,6,1),outline)
	draw_rect(Rect2(-10,-25 + lift,20,3),Color("c6b784"))
