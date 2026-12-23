extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	var path := "res://data/dialogue/chapter3/renz/caretaker_dead.json" if StoryManager.get_global("renz_boss_outcome","") == "killed" else dialogue_file
	return InteractionResult.accepted() if DialogueManager.start_shared(path,context.actor.peer_id) else InteractionResult.rejected("The party is already talking.")
