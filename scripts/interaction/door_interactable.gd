class_name DoorInteractable
extends StatefulInteractable

@export var blocking_size := Vector2(24, 48)

func get_prompt(_actor: PlayerController) -> String:
	return "Close " + display_name if active else "Open " + display_name

func can_set_active(value: bool, context: InteractionContext) -> bool:
	if value:
		return true
	var occupied := Rect2(-blocking_size * 0.5 - Vector2(6, 5), blocking_size + Vector2(12, 10))
	for player in context.players:
		if occupied.has_point(to_local(player.global_position)):
			return false
	return true

func refresh_presentation() -> void:
	$Blocker/CollisionShape2D.set_deferred("disabled", active)
	$Label.text = display_name + ": " + ("open" if active else "closed")
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-blocking_size * 0.5, blocking_size), Color(0.35, 0.8, 0.65) if active else Color(0.65, 0.4, 0.25), not active, 2.0 if active else -1.0)
