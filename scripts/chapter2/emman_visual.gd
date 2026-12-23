@tool
class_name EmmanVisual
extends "res://scripts/art/world_art_visual.gd"
## Replaceable, code-drawn pixel placeholder; eight distinct functional limbs.
var _arms := 8
var _clock := 0.0
var _rate := 3.0
var _redraw_clock := 0.0
func _ready() -> void:
	placeholder = 4
	super._ready()
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())
func _on_visibility_changed() -> void:
	super._on_visibility_changed()
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())
func has_presentation() -> bool: return true
func pulse(level: int) -> void:
	_arms = clampi(level,0,8)
	_rate = 6.0 if level > 8 else 3.0
	queue_redraw()
func present_attack(pattern: String, finale: bool) -> void:
	pulse(10 if finale else 2 if pattern == "bass_drop" else 3 if pattern == "waveform" else 4 if pattern == "spotlight" else 6 if pattern == "tentacle_mix" else 8)
func _process(delta: float) -> void:
	_clock += delta
	_redraw_clock += delta
	if _redraw_clock >= 0.10:
		_redraw_clock = 0
		queue_redraw()
func _draw() -> void:
	if _has_art: return
	var outline := Color("222035")
	var skin := Color("9872a3")
	var tip := Color("c6a0bf")
	# Two decks, mixer, light desk and royal amplifier spread around the body.
	draw_rect(Rect2(-58,-13,116,14),Color("443c37"))
	for x in [-45,-28,28,45]:
		draw_rect(Rect2(x - 7,-17,14,8),Color("726258"))
		draw_rect(Rect2(x - 4,-15,8,3),Color("d4bd80"))
	for arm in range(8):
		var x := -49.0 + arm * 14.0
		var lift := roundf(sin(_clock * _rate + arm * 0.8) * 3) if arm < _arms else 0.0
		var start := Vector2(-14 + arm * 4,-21)
		var elbow := Vector2(roundf(x * 0.6),-10 - arm % 2 * 6 - lift)
		var end := Vector2(x,2 - lift * 0.5) if arm >= 6 else Vector2(x,-30 - lift) if arm == 5 else Vector2(x,-12 - lift)
		draw_line(start,elbow,outline,6)
		draw_line(elbow,end,outline,6)
		draw_line(start,elbow,skin,4)
		draw_line(elbow,end,skin,4)
		draw_rect(Rect2(end - Vector2(2,2),Vector2(4,4)),tip)
	# Broad mantle, expressive eyes, headphones, modest princely crest.
	draw_rect(Rect2(-18,-44,36,26),outline)
	draw_rect(Rect2(-15,-42,30,24),skin)
	draw_rect(Rect2(-11,-46,22,6),skin)
	for x in [-10,6]:
		if fmod(_clock,4.0) > 3.8: draw_rect(Rect2(x,-33,6,2),outline)
		else:
			draw_rect(Rect2(x,-35,6,6),Color("eee2c9"))
			draw_rect(Rect2(x + 2,-32 if _arms == 0 else -34,3,4),outline)
	draw_rect(Rect2(-20,-38,5,12),Color("697889"))
	draw_rect(Rect2(15,-38,5,12),Color("697889"))
	draw_rect(Rect2(-11,-49,22,3),Color("c8b37a"))
	for x in [-8,-1,6]: draw_rect(Rect2(x,-53,3,5),Color("c8b37a"))
	draw_rect(Rect2(-4,-24,8,2),outline)
