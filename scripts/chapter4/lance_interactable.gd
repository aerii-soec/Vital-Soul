extends DialogueNPC
func _ready() -> void:
	if StoryManager.get_global("lance_met",false): position = Vector2(320,172)
	StoryManager.state_changed.connect(_refresh)
	_refresh()
func _refresh(_revision: int = 0) -> void:
	visible = StoryManager.get_global("lance_boss_outcome","") != "killed"
	enabled = visible
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not visible: return InteractionResult.rejected()
	if StoryManager.get_global("lance_boss_complete",false): return super.execute_authoritative(context)
	var world := get_tree().get_first_node_in_group("active_game_world")
	var arc := world.get_node_or_null("LanceArc") if world != null else null
	return InteractionResult.accepted() if arc != null and arc.request_encounter() else InteractionResult.rejected("The regional stabilizers need your help first.")
