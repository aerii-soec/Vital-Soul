extends DialogueNPC
@export var evidence_key: String
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	var result := super.execute_authoritative(context)
	if result.success and not evidence_key.is_empty():
		StoryManager.set_global(evidence_key,true)
		SaveManager.request_autosave()
	return result
