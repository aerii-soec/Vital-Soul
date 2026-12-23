@tool
extends "res://scripts/art/world_art_visual.gd"
var tension := 35.0
var free := false
var _clock := 0.0
var _lifted := false
var _final := false
func present_attack(_pattern: String, final: bool) -> void:
	if final and not _final: _clock = 0
	_final = final
var _holding := false
var _gesture_time := 0.0
func pulse(level: int) -> void:
	_lifted = level > 0
	queue_redraw()
func present_hand(holding: bool) -> void:
	if holding and not _holding: _gesture_time = 0
	_holding = holding
func has_presentation() -> bool: return true
func present_tension(value: float, _state: String, released: bool) -> void:
	tension = value
	free = released
	queue_redraw()
func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree(): return
	_clock += delta
	_gesture_time += delta
	if get_parent() is Interactable:
		free = StoryManager.get_global("yhuan_boss_outcome","") == "peaceful"
		_lifted = _lifted or bool(StoryManager.get_global("yhuan_met",false))
	if is_instance_valid(sprite):
		# Small snapped offsets around the supplied art, never destructive frame edits.
		var snap := fposmod(_clock,2.7)
		sprite.position = Vector2.ZERO if free else Vector2(2 if snap < 0.12 else 0,-2 if snap < 0.18 else 0)
		if not free and tension < 25 and snap >= 0.18 and snap < 0.4: sprite.position.y = 2
		sprite.rotation = -0.12 if get_parent() is Interactable and not _lifted else 0.0
		if get_parent() is Interactable and not _lifted: sprite.position.y += 9
	queue_redraw()
func _draw() -> void:
	if _holding:
		var point := Vector2(-38,-8).lerp(Vector2(-15,-25),clampf(_gesture_time / 0.18,0,1))
		draw_circle(point,3,Color("eac577"))
	if not free:
		for x in [-18,-5,13,23].slice(0,clampi(int(_clock * 2) + 1,1,4) if _final else 4): draw_line(Vector2(x,-86),Vector2(x * 0.7,-45 if x % 2 == 0 else -20),Color("799fb8"),1)
	if not _has_art:
		draw_circle(Vector2(0,-32),11,Color("bcc6cf"))
		draw_rect(Rect2(-8,-23,16,23),Color("283f5d"))
