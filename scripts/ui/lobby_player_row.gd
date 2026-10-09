extends HBoxContainer

func configure(player: LobbyPlayer, is_local: bool) -> void:
	$Name.text = player.display_name + (" (You)" if is_local else "")
	$Host.text = "HOST" if player.is_host else ""
	$Character.text = player.character_id.capitalize()
	$Ready.text = "Ready" if player.is_ready else "Not ready"
	$Ready.modulate = Color(0.7, 1.0, 0.8) if player.is_ready else Color(1.0, 0.85, 0.7)
