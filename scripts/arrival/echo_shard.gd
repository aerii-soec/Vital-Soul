extends Interactable
const CONTENT := "res://data/dialogue/arrival/choices.json"

func can_interact(actor: PlayerController) -> bool:
	var identity := StoryManager.player_id_for_peer(actor.peer_id)
	return super.can_interact(actor) and String(StoryManager.get_player(identity, "arrival_echo_choice", "")).is_empty()

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	var identity := StoryManager.player_id_for_peer(context.actor.peer_id)
	if identity.is_empty() or not String(StoryManager.get_player(identity, "arrival_echo_choice", "")).is_empty():
		return InteractionResult.rejected("The shard is quiet for you.")
	if DialogueManager.shared_view.get("active", false): return InteractionResult.rejected()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT))
	var echo: Dictionary = data.echo
	if ChoiceManager.start_individual("arrival_echo", context.actor.peer_id, echo.prompt, echo.options, "arrival_echo_choice"):
		return InteractionResult.accepted()
	return InteractionResult.rejected("The shard is listening to another Soul. Try again shortly.")

