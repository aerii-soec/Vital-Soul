@tool
extends Control
## Analog vector stays separate from global action state so lifting a thumb
## cannot release a keyboard key or gamepad direction that is still held.

@export_range(0.0, 0.5, 0.01) var deadzone: float = 0.15
@export_range(8.0, 28.0, 1.0) var thumb_radius: float = 18.0
@export_range(0.5, 1.0, 0.05) var travel_ratio: float = 0.79
var movement_vector := Vector2.ZERO
var debug_mouse_enabled := false
var touch_index := -1
var mouse_active := false
var knob_offset := Vector2.ZERO
var pad_mode := false:
	set(value):
		if value == pad_mode: return
		pad_mode = value
		reset()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(queue_redraw)
	_on_visibility_changed()

func _input(event: InputEvent) -> void:
	# Ignore mouse events synthesized from real fingers; touch has its own path.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		return
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.index == touch_index and (not event.pressed or event.canceled):
			reset()
			get_viewport().set_input_as_handled()
		elif event.pressed and not event.canceled and touch_index == -1 and not mouse_active and _contains(event.position):
			touch_index = event.index
			_update_vector(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update_vector(event.position)
		get_viewport().set_input_as_handled()
	elif debug_mouse_enabled and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed and mouse_active:
			reset()
		elif event.pressed and touch_index == -1 and _contains(event.position):
			mouse_active = true
			_update_vector(event.position)
	elif debug_mouse_enabled and event is InputEventMouseMotion and mouse_active:
		_update_vector(event.position)

func _contains(viewport_position: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_position
	if pad_mode:
		return Rect2(Vector2.ZERO, size).has_point(local)
	return local.distance_to(size * 0.5) <= size.x * 0.5

func _update_vector(viewport_position: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_position
	if pad_mode:
		var offset := local - size * 0.5
		# Use the entire quadrant as a thumb target. Slide across the
		# center to stop, or around it to turn without lifting a finger.
		var direction := Vector2.ZERO
		if offset.length() > size.x * 0.105:
			if absf(offset.x) > absf(offset.y):
				direction.x = signf(offset.x)
			else:
				direction.y = signf(offset.y)
		if direction != movement_vector:
			movement_vector = direction
			queue_redraw()
		return
	var radius := maxf(1.0, size.x * 0.5 * travel_ratio)
	var raw := ((local - size * 0.5) / radius).limit_length(1.0)
	knob_offset = raw * radius
	var magnitude := raw.length()
	movement_vector = Vector2.ZERO if magnitude <= deadzone else raw.normalized() * ((magnitude - deadzone) / (1.0 - deadzone))
	queue_redraw()

func reset() -> void:
	touch_index = -1
	mouse_active = false
	movement_vector = Vector2.ZERO
	knob_offset = Vector2.ZERO
	queue_redraw()

func _on_visibility_changed() -> void:
	set_process_input(not Engine.is_editor_hint() and is_visible_in_tree())
	if not is_visible_in_tree():
		reset()

func _draw() -> void:
	if pad_mode:
		_draw_pad()
		return
	var center := size * 0.5
	draw_circle(center, size.x * 0.5 - 3.0, Color(0.12, 0.16, 0.20, 0.45))
	draw_arc(center, size.x * 0.5 - 3.0, 0.0, TAU, 48, Color(0.8, 0.85, 0.9, 0.55), 2.0)
	draw_circle(center + knob_offset, thumb_radius * size.x / 112.0, Color(0.8, 0.85, 0.9, 0.65))

func _draw_pad() -> void:
	var center := (size * 0.5).round()
	var radius := floorf(minf(size.x, size.y) * 0.5)
	if radius < 12: return
	var width := floorf(radius * 0.34)
	var length := radius - width
	var theme_skin := MidnightUI.skin()
	MidnightUI.draw_frame(self, Rect2(center - Vector2.ONE * width, Vector2.ONE * width * 2), "reel")
	MidnightUI.diamond(self, center, 4, MidnightUI.GOLD)
	for axis: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
		var pressed := movement_vector == axis
		var tip := center + axis * (radius - length * 0.5)
		var extent := axis.abs() * length + axis.orthogonal().abs() * (width * 2)
		var box := theme_skin.get_stylebox("normal", "Chosen" if pressed else "Button")
		box.draw(get_canvas_item(), Rect2((tip - extent * 0.5).round(), extent))
		var ink := MidnightUI.DARK if pressed else MidnightUI.PAPER
		var rows := maxi(4, floori(length * 0.24))
		for i in rows:
			var point := tip.round() + axis * (floorf(rows * 0.5) - i)
			var d := axis.orthogonal().abs() * i
			draw_rect(Rect2(point - d, Vector2.ONE + d * 2), ink)
