@tool
extends Node2D
## Short presentation tween for the host's snapped impact choice, not rigid physics.
var _head := Vector2(140,200)
var _tween: Tween
func pulse(level: int) -> void:
	if _tween != null: _tween.kill()
	_head = Vector2(140,200)
	if level <= 0: queue_redraw(); return
	var target := Vector2(520,200) if level == 1 else Vector2(300,110) if level == 2 else Vector2(300,286)
	_tween = create_tween()
	_tween.tween_method(_move,Vector2(140,200),Vector2(300,200),0.5)
	_tween.tween_method(_move,Vector2(300,200),target,0.5)
	_tween.tween_callback(queue_redraw)
func _move(value: Vector2) -> void:
	_head = value
	queue_redraw()
func _draw() -> void:
	draw_line(Vector2(140,200),Vector2(300,200),Color("887657"),2)
	draw_rect(Rect2(_head - Vector2(10,6),Vector2(20,12)),Color("a09a88"))
	draw_rect(Rect2(_head - Vector2(10,6),Vector2(20,12)),Color("403b3b"),false,2)
