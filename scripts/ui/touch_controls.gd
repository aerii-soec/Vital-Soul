@tool
extends CanvasLayer
## Reusable mobile overlay. Debug option also enables mouse testing on desktop.

@export var debug_show_controls: bool = false:
	set(value):
		debug_show_controls = value
		if is_node_ready():
			_refresh_visibility()

@onready var controls: Control = $Controls
@onready var joystick: Control = $Controls/Joystick
@onready var interact_button: TouchScreenButton = $Controls/Interact
@onready var action_button: TouchScreenButton = $Controls/Action
@onready var pause_button: TouchScreenButton = $Controls/Pause
var mouse_button: TouchScreenButton
var gameplay_enabled: bool = true

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("local_touch_controls")
		get_tree().root.focus_exited.connect(release_controls)
	for button in [interact_button, action_button, pause_button]:
		button.pressed.connect(_set_button_feedback.bind(button, true))
		button.released.connect(_set_button_feedback.bind(button, false))
	controls.resized.connect(_layout_controls)
	_refresh_visibility()
	_layout_controls.call_deferred()

func _refresh_visibility() -> void:
	var debug_enabled := debug_show_controls or (not Engine.is_editor_hint() and "--touch-controls" in OS.get_cmdline_user_args())
	controls.visible = gameplay_enabled and (debug_enabled or (not Engine.is_editor_hint() and (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())))
	joystick.debug_mouse_enabled = debug_enabled
	if not controls.visible:
		release_controls()

func _layout_controls() -> void:
	release_controls()
	var safe := Rect2(Vector2.ZERO, controls.size)
	if not Engine.is_editor_hint() and OS.has_feature("mobile"):
		# Safe area is in physical screen coordinates. Invert the viewport's
		# screen transform to include integer scaling and any letterbox offsets.
		var screen_safe := DisplayServer.get_display_safe_area()
		var inverse := get_viewport().get_screen_transform().affine_inverse()
		var safe_start := inverse * Vector2(screen_safe.position)
		var safe_end := inverse * Vector2(screen_safe.end)
		if screen_safe.has_area():
			safe = safe.intersection(Rect2(safe_start, safe_end - safe_start))
	var margin := 16.0
	joystick.position = Vector2(safe.position.x + margin, safe.end.y - margin - joystick.size.y)
	interact_button.position = Vector2(safe.end.x - margin - 28.0, safe.end.y - margin - 28.0)
	action_button.position = interact_button.position + Vector2(-68.0, 0.0)
	pause_button.position = Vector2(safe.end.x - margin - 20.0, safe.position.y + margin + 20.0)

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
		button.show()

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