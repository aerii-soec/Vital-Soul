extends CanvasLayer
## Gameplay return control; host/join now belong to MainMenu and Lobby.

signal return_to_menu

func _ready() -> void:
	$ReturnToMenu.pressed.connect(func() -> void: return_to_menu.emit())
