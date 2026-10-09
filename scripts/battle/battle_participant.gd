class_name BattleParticipant
extends RefCounted
## Battle-only values. World identity/state stay in the persistent World/StoryManager.
const MAX_HEALTH: int = 3
var peer_id: int
var player_id: String
var display_name: String
var slot: int
var health: int = MAX_HEALTH
var items: int = 1
var command: int = -1
var act_id: StringName = &""
var defending: bool = false
var position: Vector2
var hit_cooldown: float = 0.0

func to_wire() -> Dictionary:
	return {"peer_id": peer_id, "player_id": player_id, "name": display_name,
		"slot": slot, "health": health, "items": items, "command": command,
		"defending": defending, "position": position, "act_id": String(act_id)}
