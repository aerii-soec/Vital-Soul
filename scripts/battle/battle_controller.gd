extends Node
## Host-only rules/timing; clients send commands and dodge intent, never HP/outcomes.
signal state_changed(state: Dictionary)
signal positions_changed(frame: Dictionary)
signal action_resolved(peer_id: int, command: int)
signal battle_finished(battle_id: int, outcome: String)
@export var enemy: BattleEnemyDefinition
@export var command_timeout: float = 20.0
@export var dodge_duration: float = 2.5
@export var soul_speed: float = 90.0
var model := BattleModel.new()
var battle_id: int = 0
var view: Dictionary = {"active": false, "phase": BattleModel.Phase.IDLE}
var soul_frame: Dictionary = {}:
	set(value):
		soul_frame = value
		if is_node_ready() and multiplayer.is_server(): transport.frame = value
		positions_changed.emit(soul_frame)
var _version: int = 0
var _received_version: int = -1
var _elapsed: float = 0.0
var _intents: Dictionary = {}
var _send_elapsed: float = 0.0
var _direction_gate: bool = false
var _block_until_frame: int = -1
var _release_gate: bool = false
@onready var world: Node = get_parent().get_parent()
@onready var transport: Node = $SoulState
@onready var sync: MultiplayerSynchronizer = $SoulState/SoulSynchronizer

func _ready() -> void:
	transport.frame_changed.connect(func(frame: Dictionary) -> void:
		if not multiplayer.is_server(): soul_frame = frame)
	add_to_group("battle_input")
	NetworkManager.peer_world_ready.connect(_send_to_peer)
	multiplayer.peer_disconnected.connect(_peer_left)

func is_active() -> bool:
	return view.get("active", false)

func begin() -> bool:
	if not multiplayer.is_server() or is_active() or NetworkManager.is_disconnecting: return false
	if world.transitions.busy or DialogueManager.current_view().get("active", false): return false
	if not world.offline_mode and not NetworkManager.simulation_started: return false
	var records: Array[Dictionary] = []
	for peer_id in world.loaded_peer_ids():
		var actor := world.players.get_node_or_null(str(peer_id)) as PlayerController
		if actor == null: return false
		var roster := NetworkManager.get_player(peer_id)
		records.append({"peer_id": peer_id, "player_id": StoryManager.player_id_for_peer(peer_id),
			"name": actor.display_name, "slot": roster.slot if roster != null else 0})
	if not model.initialize(records, enemy): return false
	battle_id += 1
	_intents.clear()
	_set_phase(BattleModel.Phase.START)
	return true

func submit_command(command: int) -> void:
	if not is_active(): return
	if multiplayer.is_server(): _accept_command(1, battle_id, model.turn, command)
	else: _command.rpc_id(1, int(view.battle_id), int(view.turn), command)

@rpc("any_peer", "call_remote", "reliable")
func _command(id: int, turn: int, command: int) -> void:
	if multiplayer.is_server(): _accept_command(multiplayer.get_remote_sender_id(), id, turn, command)

func _accept_command(peer_id: int, id: int, turn: int, command: int) -> void:
	if not multiplayer.is_server() or (not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer_id)): return
	if not is_active() or id != battle_id or turn != model.turn or NetworkManager.is_disconnecting: return
	if not model.choose(peer_id, command): return
	if model.commands_ready(): _resolve()
	else: _publish()

func _resolve() -> void:
	model.phase = BattleModel.Phase.RESOLVE_PLAYER_ACTIONS
	model.resolve_actions()
	_elapsed = 0.0
	_publish()
	for member in model.members:
		if member.health > 0: action_resolved.emit(member.peer_id, member.command)

func _duration() -> float:
	match model.phase:
		BattleModel.Phase.COMMAND_SELECTION: return command_timeout
		BattleModel.Phase.DODGE: return dodge_duration
	return 0.3

func _physics_process(delta: float) -> void:
	# Local transport runs on every peer, but identifies the actual local participant.
	if is_active() and int(view.phase) == BattleModel.Phase.DODGE:
		_send_elapsed += delta
		if _send_elapsed >= 0.05:
			_send_elapsed = 0.0
			var movement := _local_movement()
			if multiplayer.is_server(): _accept_intent(1, battle_id, model.turn, movement)
			else: _dodge_intent.rpc_id(1, int(view.battle_id), int(view.turn), movement)
	if not multiplayer.is_server() or not is_active(): return
	_elapsed += delta
	if model.phase == BattleModel.Phase.DODGE:
		for member in model.members:
			member.hit_cooldown = maxf(0.0, member.hit_cooldown - delta)
			var intent: Vector2 = Vector2.ZERO
			var packet: Dictionary = _intents.get(member.peer_id, {})
			if not packet.is_empty() and Time.get_ticks_msec() - int(packet.time) <= 300: intent = packet.movement
			model.move_soul(member.peer_id, intent, delta, soul_speed)
		_update_positions()
	if _elapsed < _duration(): return
	match model.phase:
		BattleModel.Phase.START: _set_phase(BattleModel.Phase.COMMAND_SELECTION)
		BattleModel.Phase.COMMAND_SELECTION:
			for member in model.members:
				if member.health > 0 and member.command == -1: member.command = BattleModel.Command.DEFEND
			_resolve()
		BattleModel.Phase.RESOLVE_PLAYER_ACTIONS:
			_set_phase(BattleModel.Phase.EVALUATE_RESULTS if model.enemy_health <= 0 else BattleModel.Phase.ENEMY_ATTACK)
		BattleModel.Phase.ENEMY_ATTACK: _set_phase(BattleModel.Phase.DODGE)
		BattleModel.Phase.DODGE: _set_phase(BattleModel.Phase.EVALUATE_RESULTS)
		BattleModel.Phase.EVALUATE_RESULTS:
			if model.evaluate():
				_set_phase(BattleModel.Phase.END)
				battle_finished.emit(battle_id, model.outcome)
			else:
				model.next_turn()
				_set_phase(BattleModel.Phase.COMMAND_SELECTION)

func _local_movement() -> Vector2:
	if _direction_gate:
		for action in ["move_up", "move_down", "move_left", "move_right"]:
			if Input.is_action_pressed(action): return Vector2.ZERO
		_direction_gate = false
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return (movement + get_parent().get_dodge_touch_vector()).limit_length(1.0)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _dodge_intent(id: int, turn: int, movement: Vector2) -> void:
	if multiplayer.is_server(): _accept_intent(multiplayer.get_remote_sender_id(), id, turn, movement)

func _accept_intent(peer_id: int, id: int, turn: int, movement: Vector2) -> void:
	if not multiplayer.is_server() or (not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer_id)): return
	if id != battle_id or turn != model.turn or model.phase != BattleModel.Phase.DODGE or not movement.is_finite(): return
	var member := model.member_for_peer(peer_id)
	if member == null or member.health <= 0: return
	_intents[peer_id] = {"movement": movement.limit_length(1.0), "time": Time.get_ticks_msec()}

func apply_hit(peer_id: int) -> bool:
	if not multiplayer.is_server() or not is_active() or not model.hit(peer_id): return false
	if not model.alive(): _set_phase(BattleModel.Phase.EVALUATE_RESULTS)
	else: _publish()
	return true

func close_battle() -> bool:
	if not multiplayer.is_server() or model.phase != BattleModel.Phase.END: return false
	_set_phase(BattleModel.Phase.IDLE)
	return true

func _set_phase(phase: BattleModel.Phase) -> void:
	model.phase = phase
	_elapsed = 0.0
	_intents.clear()
	_update_positions()
	_update_visibility()
	_publish()

func _update_positions() -> void:
	var positions: Dictionary = {}
	for member in model.members: positions[str(member.peer_id)] = member.position
	soul_frame = {"battle_id": battle_id, "turn": model.turn, "positions": positions}

func _update_visibility() -> void:
	if world.offline_mode: return
	for peer_id in NetworkManager.get_loaded_peers():
		if peer_id != 1: sync.set_visibility_for(peer_id, model.phase == BattleModel.Phase.DODGE)

func _publish() -> void:
	_version += 1
	var members: Array[Dictionary] = []
	for member in model.members: members.append(member.to_wire())
	_install_view({"active": model.phase != BattleModel.Phase.IDLE, "version": _version,
		"battle_id": battle_id, "phase": model.phase, "phase_name": BattleModel.PHASE_NAMES[model.phase],
		"turn": model.turn, "enemy": enemy.display_name, "enemy_health": model.enemy_health,
		"members": members, "log": model.log.duplicate(), "outcome": model.outcome,
		"remaining": maxf(0, _duration() - _elapsed)})
	if multiplayer.is_server() and not world.offline_mode and not NetworkManager.is_disconnecting:
		for peer_id in NetworkManager.get_loaded_peers():
			if peer_id != 1: _receive_state.rpc_id(peer_id, view)

@rpc("authority", "call_remote", "reliable")
func _receive_state(state: Dictionary) -> void:
	if multiplayer.is_server() or int(state.version) <= _received_version: return
	_received_version = int(state.version)
	_install_view(state.duplicate(true))

func _install_view(state: Dictionary) -> void:
	var changed_phase: bool = view.get("phase", 0) != state.phase
	view = state
	if changed_phase:
		_direction_gate = false
		if int(state.phase) == BattleModel.Phase.DODGE:
			for action in ["move_up", "move_down", "move_left", "move_right"]:
				if Input.is_action_pressed(action): _direction_gate = true
		get_parent().reset_dodge_touch()
	if not is_active():
		_block_until_frame = Engine.get_physics_frames() + 2
		_release_gate = true
	state_changed.emit(view)
	get_tree().call_group("gameplay_navigation", "refresh_gameplay_controls")
	get_tree().call_group("interaction_feedback", "close_message")

func _send_to_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or peer_id == 1: return
	if _version > 0: _receive_state.rpc_id(peer_id, view)
	if is_active(): sync.set_visibility_for(peer_id, model.phase == BattleModel.Phase.DODGE)

func _peer_left(peer_id: int) -> void:
	if not multiplayer.is_server() or not is_active(): return
	model.remove_peer(peer_id)
	_intents.erase(peer_id)
	if model.members.is_empty():
		model.outcome = "cancelled"
		_set_phase(BattleModel.Phase.END)
		battle_finished.emit(battle_id, model.outcome)
	elif model.phase == BattleModel.Phase.COMMAND_SELECTION and model.commands_ready(): _resolve()
	else: _publish()

func blocks_world_input() -> bool:
	if is_active() or Engine.get_physics_frames() <= _block_until_frame: return true
	if _release_gate:
		for action in ["interact", "action", "move_up", "move_down", "move_left", "move_right"]:
			if Input.is_action_pressed(action): return true
		_release_gate = false
	return false
