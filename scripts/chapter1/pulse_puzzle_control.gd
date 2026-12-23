extends Interactable
## Normal validated world interactions, not client-side puzzle commands.
@export var puzzle_path: NodePath
@export_enum("Adjust", "Replay", "Reset") var operation: int = 0
@export_range(0, 3) var channel: int = 0


func get_prompt(_actor: PlayerController) -> String:
	if operation == 2:
		return "Reset panel"
	if operation == 1:
		return "Replay sequence"
	var title := String($Label.text).get_slice("\n", 0)
	return interaction_prompt + " / " + title if not title.is_empty() else display_name


func execute_authoritative(context: InteractionContext) -> InteractionResult:
	var puzzle := get_node_or_null(puzzle_path) as PulsePuzzleController
	if puzzle == null: return InteractionResult.rejected("Panel unavailable.")
	return puzzle.operate(operation, channel, StoryManager.player_id_for_peer(context.actor.peer_id))

