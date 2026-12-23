extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("emman_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and String(world.current_room.room_id) == "BeatHall" and StoryManager.get_global("emman_met",false):
		return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter2/emman_wait.json",context.actor.peer_id) else InteractionResult.rejected("The party is already talking.")
	var arc := world.get_node_or_null("EmmanArc") if world != null else null
	if arc != null and arc.has_method("request_encounter") and arc.request_encounter(): return InteractionResult.accepted()
	return InteractionResult.rejected("Finish the current mix or conversation first.")
