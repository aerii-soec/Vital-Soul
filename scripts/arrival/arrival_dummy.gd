extends BattleEncounter
## The existing encounter/controller handles combat; this adds a story introduction.
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("arrival_dummy_done"):
		if StoryManager.get_global("arrival_dummy_outcome") == "peaceful" and DialogueManager.start_shared("res://data/dialogue/arrival/dummy_spared.json", context.actor.peer_id):
			return InteractionResult.accepted()
		return InteractionResult.rejected("The Dummy has finished guarding the mural.")
	var director := get_tree().get_first_node_in_group("arrival_flow")
	if director != null and director.start_dialogue("res://data/dialogue/arrival/battle_intro.json", context.actor.peer_id):
		return InteractionResult.accepted()
	return InteractionResult.rejected("Finish the current conversation or choice first.")

