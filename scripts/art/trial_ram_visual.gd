@tool
extends Node2D
## Host-supplied direction and two half-second moves. Only the artwork turns.
const Art := preload("res://scripts/art/room_art.gd")
const START := Vector2(140, 200)
const HINGE := Vector2(300, 200)
const ENDS := [Vector2(520, 200), Vector2(300, 110), Vector2(300, 286)]
var _head := START
var _heading := 0.0
var _tween: Tween
var _fx: Node2D


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint():
		_fx = preload("res://scripts/ui/pixel_fx.gd").new()
		add_child(_fx)
		StoryManager.state_changed.connect(_refresh)


func _refresh(_revision: int) -> void:
	queue_redraw()


func pulse(level: int) -> void:
	if _tween:
		_tween.kill()
	_head = START
	_heading = 0.0
	if level <= 0:
		queue_redraw()
		return
	var target: Vector2 = ENDS[clampi(level - 1, 0, 2)]
	_tween = create_tween()
	_tween.tween_method(_move, START, HINGE, 0.5)
	_tween.tween_callback(_impact.bind(HINGE))
	_tween.tween_method(_move, HINGE, target, 0.5)
	_tween.tween_callback(_impact.bind(target))


func _impact(at: Vector2) -> void:
	if _fx:
		_fx.play(&"hit-spark", at, 0.85, Color("ffd397"))


func _move(value: Vector2) -> void:
	if _head != value:
		_heading = (value - _head).angle()
	_head = value
	queue_redraw()


func _draw() -> void:
	var choice := 0 if Engine.is_editor_hint() else int(StoryManager.get_global("renz_deflector", 0))
	Art.strand(self, Art.Strand.PIPE, START, HINGE, 13)
	for i in 3:
		var tint := Color.WHITE if choice == i else Color("a39abd70")
		Art.strand(self, Art.Strand.PIPE, HINGE, ENDS[i], 9, tint)
		if i != 1:
			Art.place(self, Art.DOCK, ENDS[i].x, ENDS[i].y + 7, 32, 16, tint)
	Art.shadow(self, _head.x, _head.y + 8, 44, 13)
	if _tween and _tween.is_running():
		Art.strand(self, Art.Strand.LIGHT, _head - Vector2.from_angle(_heading) * 37, _head, 17)
	Art.turn(self, Art.RAM, _head, _heading, 40, 28)
