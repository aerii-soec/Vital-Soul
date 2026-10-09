extends Node
## Host-only rules/timing; clients send commands and dodge intent, never HP/outcomes.
signal state_changed(state: Dictionary)
signal positions_changed(frame: Dictionary)
signal action_resolved(peer_id: int, command: int)
signal battle_finished(battle_id: int, outcome: String)
@export var enemy: BattleEnemyDefinition
@export var command_timeout: float = 20.0
@export var dodge_duration: float = 5.0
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
var attack_state: Dictionary = {}
var _send_elapsed: float = 0.0
var _attack_timeline := BattleAttackPatterns.Timeline.new()
var _tick_hazards: Array[Dictionary] = []
var _zero_intent_retries: int = 0
var _last_intent := Vector2.ZERO
var _intent_sent: bool = false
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
	set_physics_process(false)

func is_active() -> bool:
	return view.get("active", false)

func begin() -> bool:
	if ChoiceManager.is_choice_active(): return false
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
func submit_act(act_id: StringName) -> void:
	if not is_active():
		return

	if multiplayer.is_server():
		_accept_act(
			1,
			battle_id,
			model.turn,
			act_id
		)
	else:
		_act.rpc_id(
			1,
			int(view.battle_id),
			int(view.turn),
			String(act_id)
		)
@rpc("any_peer", "call_remote", "reliable")
func _act(
	id: int,
	turn: int,
	act_id: String
) -> void:
	if multiplayer.is_server():
		_accept_act(
			multiplayer.get_remote_sender_id(),
			id,
			turn,
			StringName(act_id)
		)
func _accept_act(
	peer_id: int,
	id: int,
	turn: int,
	act_id: StringName
) -> void:
	if not multiplayer.is_server():
		return

	if (
		not world.offline_mode
		and not NetworkManager.is_peer_world_loaded(peer_id)
	):
		return

	if not is_active():
		return

	if id != battle_id:
		return

	if turn != model.turn:
		return

	if NetworkManager.is_disconnecting:
		return

	if not model.choose_act(
		peer_id,
		act_id,
		enemy
	):
		return

	if model.commands_ready():
		_resolve()
	else:
		_publish()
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
	model.resolve_actions(enemy)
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
			else:
				if not _intent_sent or movement != _last_intent: _zero_intent_retries = 3
				if movement != Vector2.ZERO or _zero_intent_retries > 0:
					_dodge_intent.rpc_id(1, int(view.battle_id), int(view.turn), movement)
					_zero_intent_retries = maxi(0, _zero_intent_retries - 1)
					_last_intent = movement
					_intent_sent = true
	if not multiplayer.is_server() or not is_active(): return
	_elapsed += delta
	if model.phase == BattleModel.Phase.DODGE:
		_tick_hazards = _attack_timeline.evaluate(_elapsed)
		for member in model.members:
			member.hit_cooldown = maxf(0.0, member.hit_cooldown - delta)
			var intent: Vector2 = Vector2.ZERO
			var packet: Dictionary = _intents.get(member.peer_id, {})
			if not packet.is_empty() and Time.get_ticks_msec() - int(packet.time) <= 300: intent = packet.movement
			model.move_soul(member.peer_id, intent, delta, soul_speed)
			_check_attack_hits()

		if model.phase != BattleModel.Phase.DODGE:
			return
		_update_positions()
	if _elapsed < _duration(): return
	match model.phase:
		BattleModel.Phase.START: _set_phase(BattleModel.Phase.COMMAND_SELECTION)
		BattleModel.Phase.COMMAND_SELECTION:
			for member in model.members:
				if member.health > 0 and member.command == -1: member.command = BattleModel.Command.DEFEND
			_resolve()
		BattleModel.Phase.RESOLVE_PLAYER_ACTIONS:
			_set_phase(
				BattleModel.Phase.EVALUATE_RESULTS
				if model.enemy_health <= 0
				or model.enemy_friendly
				else BattleModel.Phase.ENEMY_ATTACK
			)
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
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return Vector2.ZERO
	if _direction_gate:
		for action in ["move_up", "move_down", "move_left", "move_right"]:
			if Input.is_action_pressed(action): return Vector2.ZERO
		_direction_gate = false
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return (movement + get_parent().get_dodge_touch_vector()).limit_length(1.0)

func stop_local_input() -> void:
	_direction_gate = true
	_zero_intent_retries = 3
	if not is_active() or int(view.phase) != BattleModel.Phase.DODGE: return
	if multiplayer.is_server(): _accept_intent(1, battle_id, model.turn, Vector2.ZERO)
	elif NetworkManager.is_session_active() and not NetworkManager.is_disconnecting:
		_dodge_intent.rpc_id(1, int(view.battle_id), int(view.turn), Vector2.ZERO)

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

	if phase == BattleModel.Phase.DODGE:
		attack_state = _create_attack_state()
		_attack_timeline.configure(String(attack_state.pattern_id), int(attack_state.seed), attack_state.params)
	else:
		attack_state = {}
		_tick_hazards.clear()

	_update_positions()
	_update_visibility()
	_publish()

func _update_positions() -> void:
	var positions: Dictionary = {}

	for member in model.members:
		positions[str(member.peer_id)] = member.position

	soul_frame = {
		"battle_id": battle_id,
		"turn": model.turn,
		"positions": positions,
		"attack_elapsed": (
			_elapsed
			if model.phase == BattleModel.Phase.DODGE
			else 0.0
		),
	}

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
		"remaining": maxf(0, _duration() - _elapsed), "attack": attack_state.duplicate(true), "act_options":
		model.available_act_options(enemy), "enemy_state": model.enemy_state.duplicate(true), "enemy_spareable": model.enemy_spareable, "enemy_friendly": model.enemy_friendly})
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
	set_physics_process(is_active() and int(state.phase) != BattleModel.Phase.END and (multiplayer.is_server() or int(state.phase) == BattleModel.Phase.DODGE))
	if changed_phase:
		_intent_sent = false
		_zero_intent_retries = 3
		_send_elapsed = 0.0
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
func _create_attack_state() -> Dictionary:
	var pattern_ids: Array[String] = [
		"falling",
		"horizontal",
		"expanding",
	]

	var pattern_id := pattern_ids[(model.turn - 1) % pattern_ids.size()]

	# Reproducible but different for each battle/turn.
	var seed := battle_id * 10007 + model.turn * 7919

	var params: Dictionary = {}

	match pattern_id:
		"falling":
			params = {
				"count": 22,
				"interval": 0.20,
				"speed": 82.0,
				"radius": 5.0,
			}

		"horizontal":
			params = {
				"count": 18,
				"interval": 0.26,
				"speed": 105.0,
				"radius": 5.0,
			}

		"expanding":
			params = {
				"count": 4,
				"interval": 0.9,
				"speed": 55.0,
				"thickness": 8.0,
				"warning_time": 0.45,
				"max_radius": 105.0,
			}

	return {
		"attack_id": "%d:%d" % [battle_id, model.turn],
		"pattern_id": pattern_id,
		"seed": seed,

		# Useful authoritative reference/debug value.
		# Do not compare this directly against another phone's ticks.
		"start_time_msec": Time.get_ticks_msec(),

		"duration": dodge_duration,
		"params": params,
	}
func _check_attack_hits() -> void:
	if not multiplayer.is_server():
		return

	if model.phase != BattleModel.Phase.DODGE:
		return

	if attack_state.is_empty():
		return

	# One reconstruction per tick, reused by the existing ordered hit sweeps.
	var hazards := _tick_hazards

	for member in model.members:
		if member.health <= 0:
			continue

		if member.hit_cooldown > 0.0:
			continue

		for hazard in hazards:
			if BattleAttackPatterns.overlaps_soul(
				hazard,
				member.position,
				BattleModel.SOUL_RADIUS
			):
				apply_hit(member.peer_id)
				break
