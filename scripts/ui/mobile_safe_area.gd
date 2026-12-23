@tool
class_name MobileSafeArea
extends MarginContainer
## Shared safe-area padding in logical viewport coordinates for menu screens.

@export var padding: int = 12
@export var avoid_keyboard: bool = false
@export var mirror_side_insets: bool = false
signal safe_area_changed
var _last_safe := Rect2()
var _refresh: Timer

static func viewport_safe_rect(viewport: Viewport, keyboard: bool = false) -> Rect2:
	var bounds := viewport.get_visible_rect()
	if Engine.is_editor_hint() or not OS.has_feature("mobile"): return bounds
	var physical := DisplayServer.get_display_safe_area()
	if not physical.has_area(): return bounds
	if keyboard:
		var keyboard_top := DisplayServer.screen_get_size().y - DisplayServer.virtual_keyboard_get_height()
		physical.size.y = maxi(0, mini(physical.end.y, keyboard_top) - physical.position.y)
	var inverse := viewport.get_screen_transform().affine_inverse()
	var start := inverse * Vector2(physical.position)
	var end := inverse * Vector2(physical.end)
	return bounds.intersection(Rect2(start, end - start))

func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	if not Engine.is_editor_hint() and OS.has_feature("mobile"):
		_refresh = Timer.new()
		_refresh.wait_time = 0.25
		_refresh.process_mode = Node.PROCESS_MODE_ALWAYS
		_refresh.timeout.connect(_update_margins)
		add_child(_refresh)
		visibility_changed.connect(_sync_timer)
		_sync_timer()
	_update_margins.call_deferred()

func _sync_timer() -> void:
	if is_visible_in_tree(): _refresh.start()
	else: _refresh.stop()

func _update_margins() -> void:
	# A deferred layout pass can outlive the screen during a scene change.
	if not is_inside_tree(): return
	var safe := viewport_safe_rect(get_viewport(), avoid_keyboard)
	if safe == _last_safe: return
	_last_safe = safe
	var viewport_size := get_viewport_rect().size
	var insets := Vector4(maxf(0, safe.position.x), maxf(0, safe.position.y), maxf(0, viewport_size.x - safe.end.x), maxf(0, viewport_size.y - safe.end.y))
	if mirror_side_insets:
		insets.x = maxf(insets.x, insets.z)
		insets.z = insets.x
	for entry in [["left", insets.x], ["top", insets.y], ["right", insets.z], ["bottom", insets.w]]:
		add_theme_constant_override("margin_" + entry[0], padding + int(ceil(entry[1])))
	safe_area_changed.emit()
