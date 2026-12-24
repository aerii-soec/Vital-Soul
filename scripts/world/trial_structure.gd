extends Node2D
## Derive room structure/collision from saved host-owned flags on every peer.
@export var completion_key: String
@export var collider_path: NodePath
@export var ram_target: bool = false
@export var training_target: bool = false
const Art := preload("res://scripts/art/room_art.gd")
@onready var _response := preload("res://scripts/art/puzzle_response.gd").new()
var _broken := false
func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	_observe(bool(StoryManager.get_global(completion_key,false)))
	var shape := get_node_or_null(collider_path) as CollisionShape2D
	if shape != null: shape.set_deferred("disabled",_broken)
	queue_redraw()
func pulse(level: int) -> void:
	_observe(level > 0)
	queue_redraw()

func _observe(value: bool) -> void:
	_broken = value
	var hit := &"counter-hit-burst" if ram_target or training_target else &"holy-cast"
	_response.observe(self, value, hit if value else &"", Vector2(0, -16))


func _draw() -> void:
	if training_target or ram_target:
		Art.shadow(self, 0, 0, 46)
		if _broken:
			Art.place(self, Art.WRECK, 0, 1, 45, 18)
		else:
			Art.place(self, Art.GONG if ram_target else Art.TARGET, 0, 0, 40, 44)
			if ram_target:
				Art.light(self, Vector2(0, -19), 37, 38, Art.HONEY)
	else:
		# Match the existing 80 x 60 bridge gap exactly.
		Art.pit(self, Rect2(-40, -30, 80, 60))
		if _broken:
			Art.place(self, Art.BRIDGE, 0, 30, 83, 61)
		else:
			for side in [-1, 1]:
				Art.place(self, Art.GEAR, 38 * side, 2, 13, 13)
