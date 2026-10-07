@tool
extends MarginContainer
## Shared safe-area padding in logical viewport coordinates for menu screens.

@export var padding: int = 12

func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	_update_margins.call_deferred()

func _update_margins() -> void:
	var insets := Vector4.ZERO
	if not Engine.is_editor_hint() and OS.has_feature("mobile"):
		var screen_safe := DisplayServer.get_display_safe_area()
		if screen_safe.has_area():
			var inverse := get_viewport().get_screen_transform().affine_inverse()
			var start := inverse * Vector2(screen_safe.position)
			var end := inverse * Vector2(screen_safe.end)
			var viewport_size := get_viewport_rect().size
			insets = Vector4(maxf(0, start.x), maxf(0, start.y), maxf(0, viewport_size.x - end.x), maxf(0, viewport_size.y - end.y))
	for entry in [["left", insets.x], ["top", insets.y], ["right", insets.z], ["bottom", insets.w]]:
		add_theme_constant_override("margin_" + entry[0], padding + int(ceil(entry[1])))