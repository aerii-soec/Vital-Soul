extends Node2D
## Static art + one story-driven bridge. No simulation or continuous redraw.
@export var court: bool = false
var _field_active := false
@export var bridge_flag: String
@export var bridge_position := Vector2(368,194)
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh(0)
func _refresh(_revision: int) -> void:
	var closed: bool = not bridge_flag.is_empty() and not StoryManager.get_global(bridge_flag,false)
	var blocker := get_node_or_null("BridgeBlocker/CollisionShape2D") as CollisionShape2D
	if blocker != null: blocker.set_deferred("disabled",not closed)
	queue_redraw()
func pulse(level: int) -> void:
	_field_active = level > 0
	queue_redraw()
func _draw() -> void:
	if court:
		var tint := Color("88c9b5") if _field_active else Color("647970")
		draw_rect(Rect2(225,145,190,65),tint,false,2)
		for x in [243,301,359,397]: draw_line(Vector2(x,150),Vector2(x,205),tint,1)
	var open: bool = bridge_flag.is_empty() or StoryManager.get_global(bridge_flag,false)
	if not open:
		for x in [-22,20]: draw_rect(Rect2(bridge_position + Vector2(x,-19),Vector2(3,38)),Color("78654b"))
		return
	for index in range(6):
		draw_rect(Rect2(bridge_position + Vector2(-24 + index * 8,-19),Vector2(7,38)),Color("78654b"))
		draw_line(bridge_position + Vector2(-22 + index * 8,-15),bridge_position + Vector2(-22 + index * 8,14),Color("9e8864"),1)
	for y in [-19,16]: draw_rect(Rect2(bridge_position + Vector2(-26,y),Vector2(52,3)),Color("aa9470"))
