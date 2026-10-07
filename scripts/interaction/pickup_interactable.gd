class_name PickupInteractable
extends StatefulInteractable

func can_interact(actor: PlayerController) -> bool:
	return not active and super.can_interact(actor)

func get_prompt(_actor: PlayerController) -> String:
	return "Pick up " + display_name

func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	if not is_multiplayer_authority() or active:
		return InteractionResult.rejected()
	active = true
	return InteractionResult.accepted()

func refresh_presentation() -> void:
	visible = not active
	$InteractionArea.set_deferred("monitorable", not active)
	queue_redraw()

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)]), Color(0.95, 0.8, 0.3))
