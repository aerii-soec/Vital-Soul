extends RoomExit
@export var required_flag: String
@export var additional_flags: PackedStringArray = []
@export var closed_texture: Texture2D
@export var open_texture: Texture2D
@export_multiline var blocked_message: String = "The nearby Pulse system needs repair first."
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not required_flag.is_empty() and not StoryManager.get_global(required_flag, false):
		return InteractionResult.rejected(blocked_message)
	for flag in additional_flags:
		if not StoryManager.get_global(flag, false): return InteractionResult.rejected(blocked_message)
	return super.execute_authoritative(context)

func _ready() -> void:
	super._ready()
	StoryManager.state_changed.connect(func(_revision: int) -> void: _refresh_gate())
	_refresh_gate()
func _refresh_gate() -> void:
	var locked: bool = not required_flag.is_empty() and not StoryManager.get_global(required_flag, false)
	for flag in additional_flags: locked = locked or not StoryManager.get_global(flag, false)
	if locked != _gate_closed:
		_gate_closed = locked
		queue_redraw()
	var visual := get_node_or_null("Visual") as Sprite2D
	if visual != null:
		visual.texture = preload("res://scripts/art/prop_art.gd").texture(closed_texture if locked else open_texture)
		if visual.texture != null:
			self_modulate.a = 0
			visual.position.y = 2 - visual.texture.get_height() * 0.5
	var label := get_node_or_null("Label") as Label
	if label != null and not required_flag.is_empty(): label.text = "LOCKED" if locked else "OPEN >"
