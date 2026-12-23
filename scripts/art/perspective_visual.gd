@tool
extends Node2D
## Actual snapped ray reflections, with a curtain blocking the projected marker.
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
func _changed(_revision: int) -> void: queue_redraw()
func _value(key: String) -> int:
	return 0 if Engine.is_editor_hint() else clampi(int(StoryManager.get_global(key,0)),0,2)
func _draw() -> void:
	var start := Vector2(160,180)
	var direction := Vector2.from_angle([-PI / 4,0.0,PI / 4][_value("stanly_lamp_angle")])
	var mirrors := [Vector2(300,180),Vector2(300,90)]
	var angles := [[-PI / 4,PI / 4,PI / 2][_value("stanly_mirror_angle")],[-PI / 4,PI / 4,0.0][_value("stanly_reflector_angle")]]
	var gold := Color("d7bd80")
	for index in range(2):
		var axis := Vector2.from_angle(angles[index])
		var point: Vector2 = mirrors[index]
		draw_line(point - axis * 20,point + axis * 20,Color("a6c2cc"),3)
		var hit: Variant = Geometry2D.segment_intersects_segment(start,start + direction * 350,point - axis * 20,point + axis * 20)
		if hit == null:
			draw_line(start,start + direction * 70,gold,2)
			return
		draw_line(start,hit,gold,2)
		start = hit
		direction = direction.bounce(axis.orthogonal()).normalized()
	var curtain := _value("stanly_curtain_position")
	draw_rect(Rect2(399,70,8,40 if curtain == 0 else 20 if curtain == 1 else 4),Color("77394e"))
	var end := start + direction * (98 if curtain != 2 else 190)
	draw_line(start,end,gold,2)
	if curtain == 2 and direction.x > 0.9:
		draw_polyline(PackedVector2Array([Vector2(480,96),Vector2(490,82),Vector2(500,96),Vector2(480,96)]),gold,2)
