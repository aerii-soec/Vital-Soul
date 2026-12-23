@tool
extends ScrollContainer
## Width fitting only; page navigation remains in the existing menu controller.
@export var preferred_width: int = 360

func _ready() -> void:
	get_parent().resized.connect(fit_width)
	if get_parent().has_signal("safe_area_changed"):
		get_parent().connect("safe_area_changed", fit_width.call_deferred)
	get_viewport().size_changed.connect(fit_width)
	fit_width.call_deferred()

func set_page_width(width: int) -> void:
	preferred_width = width
	fit_width()
	scroll_vertical = 0

func fit_width() -> void:
	var parent := get_parent() as Control
	if parent == null: return
	var available := parent.size.x
	if parent is MarginContainer:
		available -= parent.get_theme_constant("margin_left") + parent.get_theme_constant("margin_right")
	custom_minimum_size.x = maxf(0, minf(preferred_width, floorf(available)))
