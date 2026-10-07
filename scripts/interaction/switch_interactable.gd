class_name SwitchInteractable
extends StatefulInteractable

func get_prompt(_actor: PlayerController) -> String:
	return ("Deactivate " if active else "Activate ") + display_name

func refresh_presentation() -> void:
	$Label.text = display_name + ": " + ("on" if active else "off")
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-10, -10, 20, 20), Color(0.3, 0.85, 0.5) if active else Color(0.6, 0.6, 0.65))
