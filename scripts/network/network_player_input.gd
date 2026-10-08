extends Node
## Peer-owned input transport. The server is the only movement simulator.

const SEND_INTERVAL: float = 1.0 / 30.0
const INPUT_TIMEOUT: float = 0.3

@onready var player: PlayerController = get_parent()
var _movement := Vector2.ZERO
var _since_input: float = INPUT_TIMEOUT
var _since_send: float = SEND_INTERVAL

func _physics_process(delta: float) -> void:
	if not NetworkManager.is_session_active() or NetworkManager.is_disconnecting:
		return
	# Every instance has local input, but only the peer owning this node reads it.
	if is_multiplayer_authority():
		var local_movement: Vector2 = player.input_source.get_movement_vector()
		if multiplayer.is_server():
			_movement = local_movement.limit_length(1.0)
			_since_input = 0.0
		else:
			_since_send += delta
			if _since_send >= SEND_INTERVAL:
				_since_send = 0.0
				submit_input.rpc_id(1, local_movement)
	if multiplayer.is_server():
		_since_input += delta
		for battle in get_tree().get_nodes_in_group("battle_input"):
			if battle.is_active(): _movement = Vector2.ZERO
		for transition in get_tree().get_nodes_in_group("room_transition_input"):
			if transition.busy: _movement = Vector2.ZERO
		if _since_input > INPUT_TIMEOUT or DialogueManager.is_peer_blocked(player.peer_id):
			_movement = Vector2.ZERO
		player.apply_movement(_movement)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_input(movement: Vector2) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting:
		return
	# A client cannot submit input for another client's Player.
	if multiplayer.get_remote_sender_id() != player.peer_id:
		return
	if not movement.is_finite():
		return
	_movement = movement.limit_length(1.0)
	_since_input = 0.0

