extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("janella_boss_outcome","") == "killed": return InteractionResult.rejected()
	if StoryManager.get_global("janella_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	var arc := world.get_node_or_null("JanellaArc") if world != null else null
	if arc != null and arc.has_method("request_encounter") and arc.request_encounter(): return InteractionResult.accepted()
	return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter2/janella_wait.json",context.actor.peer_id) else InteractionResult.rejected("Finish the current conversation first.")
