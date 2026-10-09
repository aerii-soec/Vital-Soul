extends DialogueNPC
## Select existing JSON graphs from campaign flags; no authored conversation here.
@export_enum("Inspection", "WakeStone", "LeynardHall", "LeynardSanctum", "Mural") var role: int = 0
@export_enum("Stone", "Leynard", "Mural", "Pillar", "Basin") var appearance: int = 0

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	var path := dialogue_file
	var data := "res://data/dialogue/arrival/"
	match role:
		1: path = data + ("opening.json" if not StoryManager.get_global("arrival_intro_seen") else "wakestone.json")
		2:
			path = data + "leynard_intro.json"
			if StoryManager.get_global("arrival_leynard_met") and StoryManager.get_global("arrival_resonance_complete"):
				path = data + ("party_invitation.json" if String(StoryManager.get_global("arrival_party_decision")).is_empty() else "party_response.json")
		3: path = data + ("sanctum_leynard.json" if not StoryManager.get_global("arrival_dummy_done") else "prophecy.json")
		4:
			if not StoryManager.get_global("arrival_dummy_done"):
				path = data + "mural_obscured.json"
			else: path = data + "prophecy.json"
	var director := get_tree().get_first_node_in_group("arrival_flow")
	if director != null and director.start_dialogue(path, context.actor.peer_id): return InteractionResult.accepted()
	return InteractionResult.rejected("Finish the current conversation or choice first.")

