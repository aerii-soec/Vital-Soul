extends Node2D
## Lightweight local presentation; only the director/StoryManager decides its state.
@export var settled_flag: String = "leynard_post_battle_seen"
@export_range(0.0,1.0) var settled_opacity: float = 0.25
var _flash: Tween
func _ready() -> void:
	StoryManager.state_changed.connect(func(_revision: int) -> void:
		if StoryManager.get_global(settled_flag, false): pulse(0))
	if StoryManager.get_global(settled_flag, false): pulse(0)
func pulse(level: int) -> void:
	if _flash != null: _flash.kill()
	if level == 0:
		$Glow.modulate.a = settled_opacity
		return
	AudioManager.play_event(&"pulse_hum" if level == 1 else &"pulse_warning")
	_flash = create_tween()
	for index in range(2 if level == 1 else 4):
		_flash.tween_property($Glow,"modulate:a",1.0,0.15)
		_flash.tween_property($Glow,"modulate:a",0.2,0.18)
func _exit_tree() -> void:
	if _flash != null: _flash.kill()
