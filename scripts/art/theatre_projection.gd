extends Node2D
## A single theatrical distraction using the user's frames; no actor simulation.
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	visible = not bool(StoryManager.get_global("stanly_met",false)) and not bool(StoryManager.get_global("stanly_boss_complete",false))
func pulse(level: int) -> void: visible = level > 0
