extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("james_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and world.get_node("JamesArc").request_encounter(): return InteractionResult.accepted()
	return InteractionResult.rejected("Recover the evidence and finish the copy investigation first.")
