extends Control
## A mouse-transparent child overlays the native button without changing global UI resources.
var _started := -1
func show_redaction(enabled: bool) -> void:
	if enabled and _started < 0: _started = Time.get_ticks_msec()
	if not enabled: _started = -1
	visible = enabled
	set_process(enabled)
	queue_redraw()
func _process(_delta: float) -> void:
	queue_redraw()
	if Time.get_ticks_msec() - _started > 650: set_process(false)
func _draw() -> void:
	if _started < 0: return
	var start := Vector2(3,3)
	var end := size - Vector2(3,3)
	var progress := clampf((Time.get_ticks_msec() - _started) / 550.0,0,1)
	draw_line(start,start.lerp(end,progress),Color("ac82bb"),3)
