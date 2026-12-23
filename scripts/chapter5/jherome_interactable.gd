extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	var route := BattleJherome.CORRUPTION.route(StoryManager.snapshot().get("global",{}))
	if route == "pending": return InteractionResult.rejected("The twelve earlier major encounters do not yet have complete campaign records.")
	if route not in ["neutral","genocide","pacifist"]: return InteractionResult.rejected("Jherome's %s encounter is reserved for its dedicated chapter update." % route)
	if StoryManager.get_global("jherome_boss_outcome","") == "killed": return InteractionResult.rejected()
	if StoryManager.get_global("jherome_boss_complete",false):
		if StoryManager.get_global("jherome_boss_outcome","") == "peaceful":
			return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter5/jherome/followup_pacifist.json",context.actor.peer_id) else InteractionResult.rejected("Finish the current event first.")
		return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	var arc := world.get_node_or_null("JheromeArc") if world != null else null
	return InteractionResult.accepted() if arc != null and arc.request_encounter() else InteractionResult.rejected("Finish the current event first.")
