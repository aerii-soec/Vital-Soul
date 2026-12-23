@tool
extends HSlider
## Crisp focus boundary around the full existing touch target.
func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)

func _draw() -> void:
	if has_focus(): get_theme_stylebox("focus", "Button").draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
