class_name LobbyPlayer
extends RefCounted
## Shared structured roster record. Dictionaries are used only on the RPC boundary.

var peer_id: int
var player_id: String = ""
var profile_id: String = "" # Host-only save association, never multiplayer authority.
var display_name: String
var slot: int
var character_id: String = "will"
var is_host: bool
var is_ready: bool
var is_registered: bool

func _init(id: int = 0, player_name: String = "Player", player_slot: int = 0) -> void:
	peer_id = id
	display_name = clean_name(player_name)
	slot = player_slot
	character_id = PlayableCharacters.for_slot(slot)
	is_host = id == 1
	is_ready = is_host
	is_registered = is_host

static func clean_name(value: String) -> String:
	var result := ""
	for character in value:
		if character.unicode_at(0) >= 32 and character.unicode_at(0) != 127:
			result += character
	result = result.strip_edges().left(20)
	return "Player" if result.is_empty() else result

func to_wire() -> Dictionary:
	return {"peer_id": peer_id, "player_id": player_id, "name": display_name, "slot": slot,
		"ready": is_ready, "registered": is_registered, "character_id": character_id}

static func from_wire(data: Dictionary) -> LobbyPlayer:
	var player := LobbyPlayer.new(int(data.peer_id), String(data.name), int(data.slot))
	player.player_id = String(data.get("player_id", ""))
	player.character_id = PlayableCharacters.clean_id(String(data.get("character_id", PlayableCharacters.for_slot(player.slot))))
	player.is_ready = bool(data.ready)
	player.is_registered = bool(data.registered)
	return player
