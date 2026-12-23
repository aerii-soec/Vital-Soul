@tool
extends "res://scripts/art/world_art_visual.gd"
## Effects around the supplied Minotaur frames; animation additions are optional.
var _intro := false
var _time := 0.0
var _staggered := false
var _momentum := 0
func _ready() -> void:
	super._ready()
	set_process(false)
func present_intro(enabled: bool) -> void:
	if enabled == _intro: return
	_intro = enabled
	_time = 0
	set_process(enabled)
	queue_redraw()
func present_momentum(staggered: bool, value: int) -> void:
	if staggered == _staggered and value == _momentum: return
	_staggered = staggered
	_momentum = value
	modulate = Color("b9b1a9") if staggered else Color.WHITE
	queue_redraw()
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
func _draw() -> void:
	if _intro:
		var rising := _time > 0.6
		draw_arc(Vector2(0,-15),24 if rising else 18,0,TAU,20,Color(0.8,0.5,0.28,0.65),2)
		for hoof in [-1,1]: draw_rect(Rect2(hoof * 10 - 3,2,6,2),Color("ab8e65"))
	if _staggered: draw_string(ThemeDB.fallback_font,Vector2(-21,-44),"...",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("cfbea1"))
