class_name DialogueNPC
extends Interactable
## NPC supplies data/scope only. Graph, variables and networking live in the engine.
@export_file("*.json") var dialogue_file: String = "res://data/dialogue/guide.json"
@export var shared_dialogue: bool = true

func affects_world_state() -> bool:
	return shared_dialogue

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if DialogueManager.start_shared(dialogue_file, context.actor.peer_id):
		return InteractionResult.accepted()
	return InteractionResult.rejected("The party is already talking, or dialogue is unavailable.")

func execute_local(_actor: PlayerController) -> InteractionResult:
	if DialogueManager.start_private(dialogue_file): return InteractionResult.accepted()
	return InteractionResult.rejected()

func _draw() -> void:
	draw_rect(Rect2(-7, -22, 14, 18), Color(0.55, 0.75, 0.7))
	draw_rect(Rect2(-5, -30, 10, 8), Color(0.9, 0.8, 0.65))
