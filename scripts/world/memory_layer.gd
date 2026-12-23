extends Node2D
## Shared preserved resonance, not time travel. StoryManager replicates/saves the layer.
@export var state_key: String = "masks_memory_active"
@export var corrupted_key: String = ""
@export var present_path: NodePath = ^"Present"
@export var memory_path: NodePath = ^"Memory"
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	var memory := bool(StoryManager.get_global(state_key,false))
	get_node(present_path).visible = not memory
	get_node(memory_path).visible = memory
	get_node(memory_path).modulate = Color(0.82,0.82,0.95,0.82) if not corrupted_key.is_empty() and StoryManager.get_global(corrupted_key,false) else Color(0.80,0.88,0.93,0.82)
	# No blur, render target, extra processing, or independent client layer.
