extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("leynard_boss_complete"): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world == null: return InteractionResult.rejected("The regulator yard is unavailable right now.")
	var arc := world.get_node_or_null("LeynardArc")
	if arc != null and arc.request_confrontation(): return InteractionResult.accepted()
	return InteractionResult.rejected("Wait for the party's conversation to finish.")
