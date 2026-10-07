extends Node2D
## Keep the offline movement test available; network worlds supply their own roster.

@export var spawn_offline_player: bool = true

func _ready() -> void:
	if spawn_offline_player:
		var player: Node2D = preload("res://scenes/player/player.tscn").instantiate()
		player.name = "Player"
		player.position = Vector2(320, 180)
		add_child(player)