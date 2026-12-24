@tool
extends Node2D
## Local visual cadence for the current room. Gameplay clocks are still read
## from StoryManager. This phase never drives a countdown or input window.
var phase := 0
var _fraction := 0.0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	visibility_changed.connect(_visibility)
	_visibility()


func _visibility() -> void:
	set_process(not Engine.is_editor_hint() and is_visible_in_tree())


func _process(delta: float) -> void:
	_fraction += delta
	if _fraction < 0.1:
		return
	var steps := floori(_fraction * 10.0)
	_fraction -= 0.1 * steps
	phase = (phase + steps) % 7200
	queue_redraw()
