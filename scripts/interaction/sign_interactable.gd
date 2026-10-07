class_name SignInteractable
extends Interactable

@export_multiline var text: String = "Interaction test: switches control their linked doors."

func affects_world_state() -> bool:
	return false

func execute_local(_actor: PlayerController) -> InteractionResult:
	return InteractionResult.accepted(text)

func _draw() -> void:
	draw_rect(Rect2(-2, 0, 4, 16), Color(0.6, 0.4, 0.25))
	draw_rect(Rect2(-14, -14, 28, 18), Color(0.85, 0.75, 0.5))
