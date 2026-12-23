extends Node
## Peer-owned input transport. The server is the only movement simulator.

const SEND_INTERVAL: float = 1.0 / 30.0
const INPUT_TIMEOUT: float = 0.3

@onready var player: PlayerController = get_parent()
@onready var _smoothing: Node = player.get_node("RemoteSmoothing")
var _movement := Vector2.ZERO
var _since_input: float = INPUT_TIMEOUT
var _since_send: float = SEND_INTERVAL
var _last_sent := Vector2.ZERO
var _sent_once: bool = false
var _zero_retries: int = 3

func _ready() -> void:
	if is_multiplayer_authority(): add_to_group("local_network_input")
	set_physics_process(multiplayer.is_server() or is_multiplayer_authority())

func stop_local_input() -> void:
	if not is_multiplayer_authority(): return
	_movement = Vector2.ZERO
	_last_sent = Vector2.ZERO
	_zero_retries = 3
	_since_send = SEND_INTERVAL
	if NetworkManager.is_session_active() and not NetworkManager.is_disconnecting and not multiplayer.is_server():
		submit_input.rpc_id(1, Vector2.ZERO)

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
			_smoothing.predict_local_input(local_movement, delta)
			_since_send += delta
			# Send starts, stops and turns immediately. Throttle analog drift.
			var changed := local_movement.is_zero_approx() != _last_sent.is_zero_approx() or local_movement.distance_squared_to(_last_sent) >= 0.25
			if changed or _since_send >= SEND_INTERVAL:
				_since_send = 0.0
				if not _sent_once or local_movement != _last_sent: _zero_retries = 3
				if local_movement != Vector2.ZERO or _zero_retries > 0:
					submit_input.rpc_id(1, local_movement)
					_zero_retries = maxi(0, _zero_retries - 1)
					_last_sent = local_movement
					_sent_once = true
	if multiplayer.is_server():
		_since_input += delta
		for flow in get_tree().get_nodes_in_group("arrival_flow") + get_tree().get_nodes_in_group("world_sequence_input"):
			if flow.blocks_input(): _movement = Vector2.ZERO
		for battle in get_tree().get_nodes_in_group("battle_input"):
			if battle.is_active(): _movement = Vector2.ZERO
		for transition in get_tree().get_nodes_in_group("room_transition_input"):
			if transition.busy: _movement = Vector2.ZERO
		if (
			_since_input > INPUT_TIMEOUT
			or DialogueManager.is_peer_blocked(
				player.peer_id
			)
			or ChoiceManager.is_peer_blocked(
				player.peer_id
			)
		):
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
