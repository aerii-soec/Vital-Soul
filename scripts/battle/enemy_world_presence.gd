extends Node
## Derive living actor presence from the host-owned saved story snapshot.
## Keep node paths stable for replication and cutscenes; remove every collider.
@export var outcome_story_key: String
@export var removed_outcomes: PackedStringArray = ["killed"]
var _actor: Interactable
var _initial_visible: bool
var _initial_enabled: bool
var _shapes: Dictionary = {}
var _objects: Dictionary = {}
func _ready() -> void:
	_actor = get_parent() as Interactable
	if _actor == null: return
	_initial_visible = _actor.visible
	_initial_enabled = _actor.enabled
	_capture(_actor)
	StoryManager.state_changed.connect(_refresh)
	_refresh(0)
func _capture(node: Node) -> void:
	if node is CollisionShape2D or node is CollisionPolygon2D: _shapes[node] = node.disabled
	if node is CollisionObject2D: _objects[node] = [node.collision_layer, node.collision_mask]
	for child in node.get_children(): _capture(child)
func _refresh(_revision: int) -> void:
	if not is_instance_valid(_actor): return
	var removed := String(StoryManager.get_global(outcome_story_key, "")) in removed_outcomes
	_actor.visible = _initial_visible and not removed
	_actor.enabled = _initial_enabled and not removed
	for shape in _shapes:
		if is_instance_valid(shape): shape.set_deferred("disabled", true if removed else _shapes[shape])
	for object in _objects:
		if is_instance_valid(object):
			object.set_deferred("collision_layer", 0 if removed else _objects[object][0])
			object.set_deferred("collision_mask", 0 if removed else _objects[object][1])
