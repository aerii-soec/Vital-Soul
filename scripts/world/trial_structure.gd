extends Node2D
## Derive room structure/collision from saved host-owned flags on every peer.
@export var completion_key: String
@export var collider_path: NodePath
@export var ram_target: bool = false
@export var training_target: bool = false
var _broken := false
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	_broken = bool(StoryManager.get_global(completion_key,false))
	var shape := get_node_or_null(collider_path) as CollisionShape2D
	if shape != null: shape.set_deferred("disabled",_broken)
	queue_redraw()
func pulse(level: int) -> void:
	_broken = level > 0
	queue_redraw()
func _draw() -> void:
	if training_target or ram_target:
		if _broken:
			for piece in range(5): draw_rect(Rect2(piece * 5 - 12,-3,4,3),Color("897b68"))
		else:
			draw_rect(Rect2(-18,-34,36,34),Color("514949"))
			draw_rect(Rect2(-18,-34,36,34),Color("b9a379"),false,3)
			draw_line(Vector2(-13,-29),Vector2(13,-5),Color("a6a093"),3)
	else:
		var box := Rect2(-40,-30,80,60)
		draw_rect(box,Color("978b76") if _broken else Color("15141b"))
		if _broken:
			for x in range(-36,40,12): draw_line(Vector2(x,-29),Vector2(x,29),Color("4c4440"),2)
		else: draw_rect(box,Color("7e6d58"),false,3)
