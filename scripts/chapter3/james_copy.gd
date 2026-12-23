extends "res://scripts/chapter3/evidence.gd"
@export var real_copy: bool = false
@export var stage_decoy: bool = false
@export var choice_id: String = ""
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	visible = not bool(StoryManager.get_global("james_boss_complete",false))
	if stage_decoy and StoryManager.get_global("james_met",false): visible = false
	elif not real_copy and StoryManager.get_global("masks_real_james_complete",false) and not stage_decoy: visible = false
	if not real_copy and not choice_id.is_empty() and StoryManager.get_global("masks_copies_answer","") == choice_id: visible = false
	enabled = visible
	$Visual/GroundShadow.visible = real_copy
