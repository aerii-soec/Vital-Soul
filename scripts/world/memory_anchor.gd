extends Interactable
@export var discovered_key: String
func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var changes := {"masks_memory_active":not bool(StoryManager.get_global("masks_memory_active",false))}
	if not discovered_key.is_empty(): changes[discovered_key] = true
	if not StoryManager.update_variables(changes): return InteractionResult.rejected("The anchor did not answer.")
	SaveManager.request_autosave()
	return InteractionResult.accepted("MEMORY" if changes.masks_memory_active else "PRESENT")
func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0,-20),Vector2(9,-10),Vector2(0,0),Vector2(-9,-10)]),Color("a5c5cb"))
	draw_rect(Rect2(-12,0,24,4),Color("665e52"))
