class_name BattleEncounter
extends Interactable
## Reuses the normal host identity/range/line-of-sight/revision validation.
func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and world.battle.controller.begin(): return InteractionResult.accepted()
	return InteractionResult.rejected("The practice encounter is unavailable right now.")
func _draw() -> void:
	draw_rect(Rect2(-10, -24, 20, 24), Color(0.65, 0.7, 0.75))
	draw_rect(Rect2(-4, -17, 8, 8), Color(0.2, 0.3, 0.4), false, 2)
