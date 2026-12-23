extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("jhanell_boss_outcome","") == "killed": return InteractionResult.rejected()
	if StoryManager.get_global("jhanell_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	var arc := world.get_node_or_null("JhanellArc") if world != null else null
	return InteractionResult.accepted() if arc != null and arc.has_method("request_encounter") and arc.request_encounter() else InteractionResult.rejected("Finish the current conversation or the sanctuary echoes first.")
