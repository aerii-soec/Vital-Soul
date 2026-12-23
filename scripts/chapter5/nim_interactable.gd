extends DialogueNPC
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not multiplayer.is_server() or StoryManager.get_global("nim_boss_outcome","") == "killed": return InteractionResult.rejected()
	var route := String(CampaignRoutes.classify(StoryManager.get_globals()).route)
	if route != StoryManager.get_global("nim_route_variant","") and not String(StoryManager.get_global("nim_route_variant","")).is_empty(): return InteractionResult.rejected()
	if route == "pacifist" and StoryManager.get_global("nim_encounter_complete",false):
		return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter5/nim/followup_pacifist.json",context.actor.peer_id) else InteractionResult.rejected()
	if route == "neutral" and StoryManager.get_global("nim_encounter_complete",false):
		var file := "followup_neutral_peaceful.json" if StoryManager.get_global("nim_boss_outcome","")=="peaceful" else "followup_neutral_defeated.json"
		return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter5/nim/"+file,context.actor.peer_id) else InteractionResult.rejected()
	var world := get_tree().get_first_node_in_group("active_game_world")
	var arc := world.get_node_or_null("NimArc") if world != null else null
	if arc == null: return InteractionResult.rejected()
	if arc.request_encounter(): return InteractionResult.accepted()
	if route == "neutral" and StoryManager.get_global("nim_neutral_battle_unlocked",false) and StoryManager.get_global("nim_truth_revealed",false):
		if arc.request_neutral_battle(): return InteractionResult.accepted()
		return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter5/nim/ready.json",context.actor.peer_id) else InteractionResult.rejected()
	return InteractionResult.rejected("Finish the current event first.")
