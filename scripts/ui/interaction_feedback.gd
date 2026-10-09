extends CanvasLayer
## Small local-only sign/result panel. It never pauses the multiplayer world.

@onready var panel: PanelContainer = $Center/Panel
var _block_until_physics_frame: int = -1
var _notice_time: float = 0.0

func _ready() -> void:
	set_process(false)
	add_to_group("interaction_feedback")
	$Center/Panel/Contents/Close.pressed.connect(close_message)

func show_message(message: String) -> void:
	$Center/Panel/Contents/Text.text = message
	panel.show()
	$Center/Panel/Contents/Close.grab_focus()

func close_message() -> void:
	panel.hide()
	$Notice.hide()
	_notice_time = 0.0
	set_process(false)
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and panel.is_ancestor_of(focused):
		focused.release_focus()
	# Closing via gamepad UI-accept must not reopen the same sign immediately.
	_block_until_physics_frame = Engine.get_physics_frames() + 2

func blocks_player_input() -> bool:
	return panel.visible or Engine.get_physics_frames() <= _block_until_physics_frame

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event.is_action_pressed("cancel"):
		close_message()
		get_viewport().set_input_as_handled()

func show_notice(message: String) -> void:
	$Notice.text = message
	$Notice.show()
	_notice_time = 2.0
	set_process(true)

func _process(delta: float) -> void:
	if _notice_time > 0:
		_notice_time -= delta
		if _notice_time <= 0:
			$Notice.hide()
			set_process(false)
