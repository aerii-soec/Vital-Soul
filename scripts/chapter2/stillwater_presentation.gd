extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## The host opens the crossing. A short, local bloom highlights both banks.
@export var court: bool = false
var _field_active := false
@export var bridge_flag: String
@export var bridge_position := Vector2(368,194)
var _bloom: Node2D


func _ready() -> void:
	super._ready()
	if not bridge_flag.is_empty():
		_bloom = preload("res://scripts/art/puzzle_response.gd").new()
		StoryManager.state_changed.connect(_refresh)
		_refresh(0)


func _refresh(_revision: int) -> void:
	var closed: bool = not bridge_flag.is_empty() and not StoryManager.get_global(bridge_flag,false)
	var blocker := get_node_or_null("BridgeBlocker/CollisionShape2D") as CollisionShape2D
	if blocker != null: blocker.set_deferred("disabled",not closed)
	if _bloom.observe(self, closed, &"" if closed else &"holy-cast", bridge_position):
		if not closed:
			for side in [-1, 1]:
				_bloom.play(&"fairy-motes", bridge_position + Vector2(22 * side, 0), 0.7)
	queue_redraw()


func pulse(level: int) -> void:
	_field_active = level > 0
	queue_redraw()


func _draw() -> void:
	if court:
		var tint := Color("9de5da") if _field_active else Color("8491b2")
		for x in [238, 296, 353, 405]:
			var wave := 0.5 + 0.5 * sin(phase * TAU / 28.0 + x)
			Art.light(self, Vector2(x, 168), 70, 92, Color(tint, 0.25 + wave * 0.25 if _field_active else 0.10))
			if _field_active:
				Art.place(self, Art.FLOWERS, x, 193, 37, 26, tint)
	var open: bool = bridge_flag.is_empty() or StoryManager.get_global(bridge_flag,false)
	if open:
		Art.shadow(self, bridge_position.x, bridge_position.y, 82, 48)
		Art.place(self, Art.BRIDGE, bridge_position.x, bridge_position.y + 24, 58, 48)
		for side in [-1, 1]:
			var glow := 0.34 + 0.16 * sin(phase * TAU / 28.0 + side)
			Art.light(self, bridge_position + Vector2(side * 23, -18), 19, 19, Color(Art.HONEY, glow))
	else:
		for side in [-1, 1]:
			var x: float = bridge_position.x + side * 23
			Art.place(self, Art.RUIN, x, bridge_position.y + 17, 10 * side, 36, Color("a8abac"))
