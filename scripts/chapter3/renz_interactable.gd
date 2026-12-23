extends DialogueNPC
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	var living: bool = StoryManager.get_global("renz_boss_outcome","") != "killed"
	visible = living
	enabled = visible
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("renz_boss_outcome","") == "killed": return InteractionResult.rejected()
	if StoryManager.get_global("renz_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	var arc := world.get_node_or_null("RenzArc") if world != null else null
	if arc != null and arc.request_encounter(): return InteractionResult.accepted()
	return InteractionResult.rejected("Complete the trials and reconstruct the honored champion first.")
