class_name BattleEncounter
extends Interactable
## Reuses the normal host identity/range/line-of-sight/revision validation.
@export var enemy_definition: BattleEnemyDefinition

func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null and not world.battle.controller.is_active():
		if enemy_definition != null: world.battle.controller.enemy = enemy_definition
		if world.battle.controller.begin(): return InteractionResult.accepted()
	return InteractionResult.rejected("The practice encounter is unavailable right now.")
