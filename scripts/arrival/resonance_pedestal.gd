extends Interactable
@export var answered: int = 0:
	set(value):
		answered = value
		queue_redraw()
		if has_node("Visual"): $Visual.queue_redraw()
@export var required: int = 1:
	set(value):
		required = value
		queue_redraw()
		if has_node("Visual"): $Visual.queue_redraw()

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not StoryManager.get_global("arrival_leynard_met"):
		return InteractionResult.rejected("Leynard is waiting nearby. Ask him about the pedestal first.")
	var identity := StoryManager.player_id_for_peer(context.actor.peer_id)
	if identity.is_empty(): return InteractionResult.rejected()
	if StoryManager.get_global("arrival_resonance_complete"):
		return InteractionResult.accepted("Every present Soul resonates. The sealed gate answers.")
	if StoryManager.get_player(identity, "arrival_attuned", false):
		return InteractionResult.rejected("Your Soul has already answered.")
	if not StoryManager.set_player(identity, "arrival_attuned", true): return InteractionResult.rejected()
	var director := get_tree().get_first_node_in_group("arrival_flow")
	if director != null: director.recalculate_resonance()
	return InteractionResult.accepted("Every present Soul resonates. The sealed gate answers." if StoryManager.get_global("arrival_resonance_complete") else "%d/%d Souls have answered." % [answered, required])

