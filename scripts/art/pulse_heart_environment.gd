@tool
extends Node2D
## Cached static canvas art. Native texture detail; no process loop, lights or particles.
@export var approach := false:
	set(value):
		approach=value
		queue_redraw()
const COLORS := [Color("f2b34f"),Color("65d6eb"),Color("b98be9"),Color("86db80")]
const Art := preload("res://scripts/art/room_art.gd")
const BRASS := Color("8c7d70")
var _pulse_state := ""
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	if not Engine.is_editor_hint():
		StoryManager.state_changed.connect(_story_changed)
		_story_changed(0)
func _story_changed(_revision: int) -> void:
	var value:=String(StoryManager.get_global("great_pulse_final_state",""))
	if value==_pulse_state: return
	_pulse_state=value
	queue_redraw()
func _tint(slot: int) -> Color:
	return Color("48414c") if _pulse_state=="dying" else COLORS[slot%4]
func _draw() -> void:
	if approach: _vestibule()
	else: _heart()
	_walkway()

func _heart() -> void:
	# The painted wheel carries the stonework and all four channels. The
	# surviving light follows the same final state as the chapter script.
	var core := Vector2(320, 87)
	if _pulse_state != "dying":
		Art.light(self, core, 76, 101, Color(1.0, 0.65, 0.2, 0.35))
		Art.light(self, core, 13, 26, Color(1.0, 0.94, 0.73, 0.72))
	var sockets := [Vector2(320, 34), Vector2(278, 84), Vector2(362, 84), Vector2(320, 141)]
	for slot in 4:
		Art.light(self, sockets[slot], 54, 53, Color(_tint(slot), 0.45))


func _vestibule() -> void:
	for slot in 4:
		var x := 102 + slot * 145
		var tint := _tint(slot)
		Art.light(self, Vector2(x, 105), 131, 184, Color(tint, 0.25))
		Art.light(self, Vector2(x, 185), 71, 33, Color(tint, 0.23))
		Art.shadow(self, x, 168, 79)
		Art.place(self, Art.MEMORIAL, x, 171, 84, 98, Color("9c9ab2"))
		Art.light(self, Vector2(x, 113), 45, 48, Color(tint, 0.41))
		var gem := Vector2(x, 112)
		var shape := PackedVector2Array([Vector2(0, -13), Vector2(9, 0), Vector2(0, 13), Vector2(-9, 0)])
		for face in 4:
			draw_colored_polygon(PackedVector2Array([gem, gem + shape[face], gem + shape[(face + 1) % 4]]),
					tint.lightened(0.46) if face == 3 else tint.darkened(face * 0.19))

func _walkway() -> void:
	# Floors start exactly at each room's existing architectural collision edge.
	var top:=179 if approach else 212
	var path_y:=229 if approach else 251
	# Four quiet inlaid channels lead forward without masquerading as pickups.
	for slot in range(4):
		var y:=path_y+10+slot*7
		draw_line(Vector2(80,y),Vector2(561,y),Color(_tint(slot),0.12),1)
	# Preserve the original boundary between the wall and navigable approach.
	draw_line(Vector2(34,top-2),Vector2(606,top-2),Color(BRASS, 0.47),1)
