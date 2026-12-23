extends DialogueNPC
@export var required_flag: String
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not StoryManager.get_global(required_flag,false): return InteractionResult.rejected("The recorder has not completed that analysis yet.")
	return super.execute_authoritative(context)
