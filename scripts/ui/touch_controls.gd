@tool
extends CanvasLayer
## Reusable mobile overlay. Debug option also enables mouse testing on desktop.

@export var debug_show_controls: bool = false:
	set(value):
		debug_show_controls = value
		if is_node_ready():
			_refresh_visibility()

@export var show_pause_button: bool = true
@onready var controls: Control = $Controls
@onready var joystick: Control = $Controls/Joystick
@onready var interact_button: TouchScreenButton = $Controls/Interact
@onready var action_button: TouchScreenButton = $Controls/Action
@onready var pause_button: TouchScreenButton = $Controls/Pause
var mouse_button: TouchScreenButton
var gameplay_enabled: bool = true
var _safe_timer: Timer
var _last_safe := Rect2()

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("local_touch_controls")
		get_tree().root.focus_exited.connect(release_controls)
		SaveManager.setting_changed.connect(_setting_changed)
		SaveManager.profile_loaded.connect(_apply_settings)
		_safe_timer = Timer.new()
		_safe_timer.wait_time = 0.25
		_safe_timer.timeout.connect(_check_safe_area)
		add_child(_safe_timer)
	for button in [interact_button, action_button, pause_button]:
		button.pressed.connect(_set_button_feedback.bind(button, true))
		button.released.connect(_set_button_feedback.bind(button, false))
	controls.resized.connect(_layout_controls)
	_refresh_visibility()
	_layout_controls.call_deferred()
	if not Engine.is_editor_hint(): _apply_settings()

func _setting_changed(key: String, _value: Variant) -> void:
	if key.begins_with("mobile_control_"): _apply_settings()

func _apply_settings() -> void:
	controls.modulate.a = float(SaveManager.get_setting("mobile_control_opacity", 0.75))
	var factor := float(SaveManager.get_setting("mobile_control_size", 1.0))
	joystick.pad_mode = SaveManager.get_setting("mobile_control_type", "joystick") == "pad"
	joystick.size = Vector2.ONE * (maxf(112, roundf(132 * factor)) if joystick.pad_mode else 112 * factor)
	for button in [interact_button, action_button, pause_button]:
		# Small-control preference must not shrink a touch target below 44 units.
		button.scale = Vector2.ONE * maxf(factor, 22.0 / (button.shape as CircleShape2D).radius)
	_layout_controls()

func _check_safe_area() -> void:
	if MobileSafeArea.viewport_safe_rect(get_viewport()) != _last_safe: _layout_controls()

func _refresh_visibility() -> void:
	pause_button.visible = show_pause_button
	var debug_enabled := debug_show_controls or (not Engine.is_editor_hint() and "--touch-controls" in OS.get_cmdline_user_args())
	controls.visible = gameplay_enabled and (debug_enabled or (not Engine.is_editor_hint() and (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())))
	joystick.debug_mouse_enabled = debug_enabled
	set_process_input(not Engine.is_editor_hint() and controls.visible and debug_enabled)
	if _safe_timer != null:
		if controls.visible and OS.has_feature("mobile"): _safe_timer.start()
		else: _safe_timer.stop()
	if not controls.visible:
		release_controls()

func _layout_controls() -> void:
	release_controls()
	var safe := MobileSafeArea.viewport_safe_rect(get_viewport())
	_last_safe = safe
	var margin := 16.0
	var factor := interact_button.scale.x
	joystick.position = Vector2(safe.position.x + margin, safe.end.y - margin - joystick.size.y)
	interact_button.position = Vector2(safe.end.x - margin - 28.0 * factor, safe.end.y - margin - 28.0 * factor)
	action_button.position = interact_button.position + Vector2(-68.0 * factor, 0.0)
	if SaveManager.get_setting("mobile_control_side","left") == "right":
		joystick.position.x = safe.end.x - margin - joystick.size.x
		interact_button.position.x = safe.position.x + margin + 28.0 * factor
		action_button.position = interact_button.position + Vector2(68.0 * factor,0)
	var pause_radius := 24.0 * pause_button.scale.x
	pause_button.position = Vector2(safe.end.x - margin - pause_radius, safe.position.y + margin + pause_radius)

func get_movement_vector() -> Vector2:
	return joystick.movement_vector if controls.is_visible_in_tree() else Vector2.ZERO

func release_controls() -> void:
	if not is_node_ready():
		return
	joystick.reset()
	_release_mouse_button()
	# Hiding releases TouchScreenButton's captured fingers and action state.
	for button in [interact_button, action_button, pause_button]:
		button.hide()
		if button != pause_button or show_pause_button: button.show()

func _exit_tree() -> void:
	if is_node_ready():
		release_controls()

func _input(event: InputEvent) -> void:
	# Ignore mouse events synthesized from real fingers; touch has its own path.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		return
	if Engine.is_editor_hint() or not controls.is_visible_in_tree() or not joystick.debug_mouse_enabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			_release_mouse_button()
		else:
			for button in [interact_button, action_button, pause_button]:
				if not button.is_visible_in_tree(): continue
				var local: Vector2 = button.get_global_transform_with_canvas().affine_inverse() * event.position
				var circle := button.shape as CircleShape2D
				if local.length() <= circle.radius:
					mouse_button = button
					Input.action_press(button.action)
					_set_button_feedback(button, true)
					get_viewport().set_input_as_handled()
					break

func _release_mouse_button() -> void:
	if is_instance_valid(mouse_button):
		Input.action_release(mouse_button.action)
		_set_button_feedback(mouse_button, false)
	mouse_button = null

func _set_button_feedback(button: TouchScreenButton, pressed: bool) -> void:
	button.get_node("Backdrop").modulate = Color(1, 1, 1, 1.0 if pressed else 0.85)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		release_controls()
func set_gameplay_enabled(enabled: bool) -> void:
	gameplay_enabled = enabled
	_refresh_visibility()
