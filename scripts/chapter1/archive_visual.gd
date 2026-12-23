extends Node2D
## Presentation levels use existing CutsceneDirector effects/snapshots.
func _ready() -> void:
	StoryManager.state_changed.connect(_settle)
	_settle(0)
func _settle(_revision: int) -> void:
	if StoryManager.get_global("first_beat_vital_clue_seen",false): $Label.text = "ARCHIVE OFFLINE"
func pulse(level: int) -> void:
	$Label.text = ["", "RESONANCE PATTERN ACCEPTED", "VITAL", "IDENTITY RECORD ? ERROR\nCONNECTION LOST"][clampi(level,0,3)]
