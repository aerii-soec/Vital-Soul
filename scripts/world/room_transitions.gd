extends Node
signal transition_started(generation: int)
signal transition_finished(room_id: StringName, spawn_entry: StringName)
## Persistent host-owned coordinator: fade barrier -> room barrier -> fade barrier.
enum Phase { IDLE, OUT, LOAD, IN }
const TIMEOUT_MS: int = 8000
var busy: bool = false
var phase: Phase = Phase.IDLE
var epoch: int = 0
var destination: StringName
var entry: StringName
var _participants: Array[int] = []
var _waiting: Array[int] = []
var _phase_started: int = 0
var _black: bool = false
var _install_ticket: int = 0
var _arrival_ready: bool = false
var _block_until_frame: int = -1
var _release_gate: bool = false
@onready var world: Node2D = get_parent()
@onready var fade: CanvasLayer = $RoomFade

func _ready() -> void:
	add_to_group("room_transition_input")
	multiplayer.peer_disconnected.connect(_peer_left)
	set_process(false)

func begin(room_id: StringName, spawn_entry: StringName) -> bool:
	if ChoiceManager.is_choice_active() or SaveManager.is_loading_campaign(): return false
	if world.battle.controller.is_active(): return false
	if not multiplayer.is_server() or busy or DialogueManager.shared_view.get("active", false): return false
	if not world.offline_mode and (not NetworkManager.simulation_started or NetworkManager.is_disconnecting): return false
	if not world.validate_destination(room_id, spawn_entry): return false
	epoch = maxi(epoch, world.room_epoch) + 1
	destination = room_id
	entry = spawn_entry
	_participants = world.loaded_peer_ids()
	_set_phase(Phase.OUT)
	for peer_id in _participants:
		if peer_id != 1: _begin_fade.rpc_id(peer_id, epoch)
	_begin_fade(epoch)
	return true

func _set_phase(value: Phase) -> void:
	phase = value
	_waiting = _participants.duplicate()
	_phase_started = Time.get_ticks_msec()

@rpc("authority", "call_remote", "reliable")
func _begin_fade(id: int) -> void:
	if busy and id <= epoch: return
	epoch = id
	busy = true
	set_process(multiplayer.is_server())
	_black = false
	_arrival_ready = false
	_lock_ui()
	transition_started.emit(id)
	AudioManager.play_event(&"room_transition")
	await fade.fade_out()
	if not is_inside_tree() or id != epoch: return
	_black = true
	_ack(Phase.OUT)

func _lock_ui() -> void:
	get_tree().call_group("local_touch_controls", "release_controls")
	get_tree().call_group("interaction_feedback", "close_message")
	get_tree().call_group("gameplay_navigation", "refresh_gameplay_controls")

func _ack(value: Phase) -> void:
	if multiplayer.is_server(): _accept_ack(1, epoch, value)
	else: _ready_for_phase.rpc_id(1, epoch, value)

@rpc("any_peer", "call_remote", "reliable")
func _ready_for_phase(id: int, value: int) -> void:
	if multiplayer.is_server(): _accept_ack(multiplayer.get_remote_sender_id(), id, value)

func _accept_ack(peer_id: int, id: int, value: int) -> void:
	if not busy or id != epoch or value != phase or peer_id not in _waiting: return
	_waiting.erase(peer_id)
	if _waiting.is_empty(): _advance.call_deferred(id, value)

func _advance(id: int, previous: int) -> void:
	if not is_inside_tree() or not busy or id != epoch or previous != phase or not _waiting.is_empty(): return
	match phase:
		Phase.OUT:
			_set_phase(Phase.LOAD)
			await world.replace_room(destination, entry, epoch)
			if not is_inside_tree() or id != epoch: return
			_arrival_ready = true
			_send_install(false)
		Phase.LOAD:
			_set_phase(Phase.IN)
			for peer_id in _participants:
				if peer_id != 1: _finish_fade.rpc_id(peer_id, epoch)
			_finish_fade(epoch)
		Phase.IN:
			for peer_id in _participants:
				if peer_id != 1: _release.rpc_id(peer_id, epoch)
			phase = Phase.IDLE
			_release(epoch)

func _send_install(finish_now: bool) -> void:
	var arrivals: Dictionary = world.player_arrivals()
	for peer_id in _participants:
		if peer_id != 1: _install.rpc_id(peer_id, epoch, arrivals, finish_now)
	_install(epoch, arrivals, finish_now)

@rpc("authority", "call_remote", "reliable")
func _install(id: int, arrivals: Dictionary, finish_now: bool) -> void:
	if not busy or id != epoch: return
	_install_ticket += 1
	var ticket := _install_ticket
	while is_inside_tree() and busy and id == epoch and ticket == _install_ticket:
		var ready: bool = _black and is_instance_valid(world.current_room) and world.current_room.generation == id
		for peer_id in arrivals:
			if world.players.get_node_or_null(String(peer_id)) == null: ready = false
		if ready: break
		await get_tree().process_frame
	if not is_inside_tree() or not busy or id != epoch or ticket != _install_ticket: return
	world.apply_arrivals(arrivals)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or not busy or id != epoch or ticket != _install_ticket: return
	if finish_now: _finish_fade(id)
	else: _ack(Phase.LOAD)

@rpc("authority", "call_remote", "reliable")
func _finish_fade(id: int) -> void:
	if not busy or id != epoch: return
	await fade.fade_in()
	if is_inside_tree() and id == epoch: _ack(Phase.IN)

@rpc("authority", "call_remote", "reliable")
func _release(id: int) -> void:
	if id != epoch: return
	busy = false
	set_process(false)
	_black = false
	_install_ticket += 1
	_block_until_frame = Engine.get_physics_frames() + 2
	_release_gate = true
	fade.release()
	_lock_ui()
	transition_finished.emit(world.current_room.room_id, world.current_entry)

func include_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or not busy or peer_id in _participants: return
	_participants.append(peer_id)
	_waiting.append(peer_id)
	_begin_fade.rpc_id(peer_id, epoch)
	if _arrival_ready:
		_install.rpc_id(peer_id, epoch, world.player_arrivals(), phase == Phase.IN)

func _peer_left(peer_id: int) -> void:
	if not multiplayer.is_server() or not busy: return
	_participants.erase(peer_id)
	_waiting.erase(peer_id)
	if phase == Phase.LOAD and _arrival_ready: _send_install(false)
	if _waiting.is_empty(): _advance.call_deferred(epoch, phase)

func _process(_delta: float) -> void:
	if not multiplayer.is_server() or not busy: return
	if Time.get_ticks_msec() - _phase_started <= TIMEOUT_MS: return
	# A disconnected/unresponsive client cannot hold the party indefinitely.
	for peer_id in _waiting.duplicate():
		if peer_id == 1:
			if not world.offline_mode: NetworkManager.disconnect_session()
			return
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		_peer_left(peer_id)
	_phase_started = Time.get_ticks_msec()

func blocks_input() -> bool:
	if busy or Engine.get_physics_frames() <= _block_until_frame: return true
	if _release_gate:
		for action in ["interact", "action", "pause", "cancel", "move_up", "move_down", "move_left", "move_right"]:
			if Input.is_action_pressed(action): return true
		_release_gate = false
	return false
