extends DialogueNPC
func _ready() -> void:
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	var living: bool = StoryManager.get_global("stanly_boss_outcome","") != "killed"
	visible = living and bool(StoryManager.get_global("stanly_met",false))
	enabled = visible
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("stanly_boss_outcome","") == "killed": return InteractionResult.rejected()
	if StoryManager.get_global("stanly_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and world.get_node("StanlyArc").request_encounter(): return InteractionResult.accepted()
	return InteractionResult.rejected("Reconstruct the erased performance first.")
