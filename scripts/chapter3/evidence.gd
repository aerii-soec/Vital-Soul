extends DialogueNPC
## Read-only marker binding. The dialogue graph still owns the actual write.
@export var evidence_key: String
@export_range(-1,1) var required_layer: int = -1
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if required_layer >= 0 and int(bool(StoryManager.get_global("masks_memory_active",false))) != required_layer:
		return InteractionResult.rejected("Use the Memory Anchor to inspect the other layer.")
	return super.execute_authoritative(context)
