extends "res://scripts/ui/virtual_joystick.gd"
## Battle-only skin. Dead zone, touch capture and sensitivity stay shared.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		reset()

func _draw() -> void:
	if pad_mode:
		_draw_pad()
		return
	var center := (size * 0.5).round()
	var radius := floorf(size.x * 0.5) - 3
	if radius < 3: return
	var held := touch_index != -1 or mouse_active
	var edge := MidnightUI.GOLD if held else MidnightUI.SILVER
	var thumb := center + knob_offset.round()
	var knob := roundf(thumb_radius * size.x / 112.0)
	draw_circle(center, radius, Color(MidnightUI.INK, 0.83))
	draw_arc(center, radius, 0, TAU, 36, edge, 1.0)
	for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var tip: Vector2 = center + axis * (radius - 5)
		for i in range(4):
			var d: Vector2 = axis.orthogonal() * i
			draw_line(tip - axis * i - d, tip - axis * i + d, MidnightUI.GOLD, 1)
	if not movement_vector.is_zero_approx():
		var angle := knob_offset.angle()
		draw_arc(center, radius - 2, angle - 0.34, angle + 0.34, 12, MidnightUI.GOLD, 3)
	draw_circle(thumb, knob, MidnightUI.RAISED)
	draw_arc(thumb, knob, 0, TAU, 22, edge, 2)
	MidnightUI.diamond(self, thumb, 4, MidnightUI.GOLD)
	if held: draw_rect(Rect2(thumb - Vector2.ONE, Vector2(3, 3)), MidnightUI.PAPER)
