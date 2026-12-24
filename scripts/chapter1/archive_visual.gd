extends Node2D
## Presentation levels use existing CutsceneDirector effects/snapshots.
func _ready() -> void:
	$Label.add_theme_font_override("font", MidnightUI.FONT)
	$Label.add_theme_font_size_override("font_size", MidnightUI.TYPE)
	$Label.add_theme_constant_override("outline_size", 4)
	$Label.add_theme_color_override("font_outline_color", MidnightUI.INK)
	$Label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	StoryManager.state_changed.connect(_settle)
	_settle(0)
func _settle(_revision: int) -> void:
	if StoryManager.get_global("first_beat_vital_clue_seen",false): $Label.text = "ARCHIVE OFFLINE"
func pulse(level: int) -> void:
	$Label.text = ["", "RESONANCE PATTERN ACCEPTED", "VITAL", "IDENTITY RECORD ERROR\nCONNECTION LOST"][clampi(level,0,3)]
	$Label.add_theme_color_override("font_color", MidnightUI.CORAL if level >= 3 else MidnightUI.GOLD)
