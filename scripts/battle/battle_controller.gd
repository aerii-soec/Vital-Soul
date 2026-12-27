extends Node
## Host-only rules/timing; clients send commands and dodge intent, never HP/outcomes.
const CAMPAIGN_STATS = preload("res://scripts/battle/campaign_stats.gd")
signal state_changed(state: Dictionary)
signal positions_changed(frame: Dictionary)
signal action_resolved(peer_id: int, command: int)
signal battle_finished(battle_id: int, outcome: String)
@export var enemy: BattleEnemyDefinition
@export var command_timeout: float = 20.0
@export var dodge_duration: float = 5.0
@export var soul_speed: float = 120.0
@export_group("Debug Player Stats")
@export var debug_override_player_stats: bool = false
@export_range(1,100000) var debug_player_max_health: int = BattleParticipant.DEBUG_MAX_HEALTH
@export_range(1,100000) var debug_player_fight_damage: int = 222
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
var _gamble_salt: int = randi()
var _send_elapsed: float = 0.0
var _vital := BattleVitalRules.new()
var _vital_owners: Dictionary = {}
var _vital_chambers := false
var _vital_cue := ""
var _nim := BattleNimRules.new()
var _nim_story_wait := false
var _nim_in_chambers := false
var _personal := BattlePersonalArenas.new()
var _creator_rules := BattleCreatorRules.new()
var _creator_intro_started := false
var _creator_intro_wait := false
var _creator_previous_pattern := ""
var _momentum := BattleMomentum.new()
var _morph_repositions: Dictionary = {}
var _yael_frozen: Array[Dictionary] = []
var _audience := AudienceAttention.new()
var _soul_links := BattleSoulLinks.new()
var _attack_timeline := BattleAttackPatterns.Timeline.new()
var _tick_hazards: Array[Dictionary] = []
var _previous_attack_id: StringName = &""
var _target_cursor: int = 0
var _resonance_cursor := 0
var _phase_action_release := false
var _local_resonance_mode := 0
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
	NetworkManager.session_ended.connect(_creator_session_ended)
	multiplayer.peer_disconnected.connect(_peer_left)
	set_physics_process(false)

func is_active() -> bool:
	return view.get("active", false)

func begin() -> bool:
	if enemy == null: return false
	if not BattleModel.GAMBLE.validation_errors().is_empty():
		push_error("Invalid Gamble configuration")
		return false
	if BattleVital.is_enemy(enemy):
		if not StoryManager.get_global("vital_route_unlocked",false) or not StoryManager.get_global("nim_encounter_complete",false) or StoryManager.get_global("game_complete",false): return false
		if StoryManager.get_global("campaign_route","") != enemy.initial_state.get("vital_route",""): return false
		if world.current_room==null or world.current_room.room_id!=&"PulseHeart": return false
	if enemy.enemy_id == &"nim":
		if CampaignRoutes.classify(StoryManager.get_globals()).route != "neutral" or StoryManager.get_global("nim_route_variant","") != "neutral": return false
		if not StoryManager.get_global("nim_truth_revealed",false) or not StoryManager.get_global("nim_neutral_battle_unlocked",false) or StoryManager.get_global("nim_encounter_complete",false): return false
		# Never fall through to the controller's generic placeholder attacks.
		if enemy.attacks.is_empty(): return false
	if enemy.enemy_id == &"jherome":
		var variant := BattleJherome.CORRUPTION.route(StoryManager.snapshot().get("global",{}))
		if variant not in ["neutral","genocide","pacifist"]: return false
		if (variant == "pacifist") != (enemy.resource_path == "res://data/enemies/jherome_pacifist.tres"): return false
		if (variant != "pacifist" and enemy.opening_attack == null) or enemy.battle_intro_dialogue.is_empty() or enemy.final_sequence == null or not enemy.final_sequence.creator_theme: return false
	if enemy.major_boss:
		if enemy.final_sequence == null or enemy.final_attack == null or not enemy.require_final_before_spare or enemy.final_test_state.is_empty() or enemy.after_final_state.is_empty() or enemy.aggressive_attacks.is_empty() or enemy.final_attack.pattern_id != &"boss_final_sequence" or enemy.final_attack_threshold < 0.2 or enemy.final_attack_threshold > (0.35 if enemy.final_sequence != null and enemy.final_sequence.arena_morph_theme else 0.3) or enemy.aggressive_threshold <= enemy.final_attack_threshold:
			push_error("Major boss lacks required final-phase data: " + String(enemy.enemy_id))
			return false
		var errors := enemy.final_sequence.validation_errors(enemy.attacks)
		if not errors.is_empty():
			push_error("Invalid boss final sequence: " + str(errors))
			return false
	if not enemy.completion_story_key.is_empty() and StoryManager.get_global(enemy.completion_story_key,false): return false
	if not enemy.outcome_story_key.is_empty() and StoryManager.get_global(enemy.outcome_story_key) == "killed": return false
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
			"name": actor.display_name, "character_id": actor.character_id, "slot": roster.slot if roster != null else 0})
	var stats := CAMPAIGN_STATS.for_campaign(StoryManager.snapshot().get("global",{}))
	if OS.is_debug_build() and debug_override_player_stats:
		stats.max_health = debug_player_max_health
		stats.fight_damage = debug_player_fight_damage
	if not model.initialize(records, enemy,stats): return false
	_ve09_reset()
	_ve09_seen.clear()
	_vital_owners.clear()
	if BattleVital.is_enemy(enemy):
		for member in model.members: _vital_owners[member.slot]={"peer":member.peer_id,"player":member.player_id}
	if enemy.enemy_id == &"jherome":
		model.enemy_state["route_variant"] = BattleJherome.CORRUPTION.route(StoryManager.snapshot().get("global",{}))
	_audience = AudienceAttention.new()
	_momentum.reset()
	_yael_frozen.clear()
	_nim.reset()
	_vital.reset()
	_nim_story_wait = false
	_nim_in_chambers = false
	_vital_chambers = false
	if enemy.enemy_id == &"nim":
		model.enemy_state["opening_done"] = false
		model.enemy_state["survived_bosses"] = 12-int(StoryManager.get_global("killed_boss_count",0))
		StoryManager.update_variables({"nim_neutral_battle_started":true})
	_creator_intro_wait = enemy.enemy_id == &"jherome"
	_creator_intro_started = false
	_creator_rules.reset()
	_creator_previous_pattern = ""
	_personal.clear()
	if enemy.enemy_id == &"renz": _momentum.reset()
	if enemy.enemy_id == &"yhuan":
		var kills := 0
		var spared := 0
		for boss in ["leynard","wilson","rjay","emman","janella","jhanell","james","stanly","renz","lance","yael"]:
			var outcome := String(StoryManager.get_global(boss + "_boss_outcome",""))
			if outcome == "killed": kills += 1
			elif outcome == "peaceful": spared += 1
		model.enemy_state["tension"] = 65.0 if kills >= 6 else 25.0 if spared > kills else 40.0
		model.log.append("The strings tighten at your approach." if kills >= 6 else "His hand almost reaches toward you." if spared > kills else "He looks at the empty seats.")
	if enemy.enemy_id == &"yael":
		_yael_frozen.clear()
		var kills := 0
		for boss in ["leynard","wilson","rjay","emman","janella","jhanell","james","stanly","renz","lance"]:
			if StoryManager.get_global(boss + "_boss_outcome","") == "killed": kills += 1
		model.enemy_state["awakening"] = minf(20,kills * 3.0)
	for key in enemy.story_state_bindings:
		model.enemy_state[key] = StoryManager.get_global(String(enemy.story_state_bindings[key]))
	battle_id += 1
	_previous_attack_id = &""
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
	# Guard is assigned internally on timeout; it is no longer a visible command.
	if command == BattleModel.Command.DEFEND: return
	if command == BattleModel.Command.MERCY:
		var mercy := _mercy_act()
		if mercy.is_empty(): return
		_accept_act(peer_id,id,turn,mercy)
		return
	if not model.choose(peer_id, command): return
	if model.commands_ready(): _resolve()
	else: _publish()

func _resolve() -> void:
	model.phase = BattleModel.Phase.RESOLVE_PLAYER_ACTIONS
	_ve09_reset()
	var offered := not _mercy_act().is_empty()
	var serial := model.enemy_hit_serial
	model.resolve_actions(enemy)
	_ve09_after(offered,serial)
	if BattleJherome.MERCY.enabled(model) and int(model.enemy_state.get("peace_step",0)) >= 2 and not StoryManager.get_global("jherome_creator_truth_seen",false): StoryManager.update_variables({"jherome_creator_truth_seen":true})
	if enemy.enemy_id == &"jherome" and model.enemy_state.get("route_variant","") == "genocide":
		model.log.append(["You erased every answer you were given.","Now you expect the story to answer you.","You call this resolve?"][model.turn % 3])
	if enemy.enemy_id == &"stanly": model.enemy_state["attention"] = clampf(float(model.enemy_state.get("attention",35)),0,100)
	_elapsed = 0.0
	_publish()
	for member in model.members:
		if member.health > 0: action_resolved.emit(member.peer_id, member.command)

func _duration() -> float:
	return maxf(_ve09_base_duration(), _ve09_until)

func _ve09_base_duration() -> float:
	match model.phase:
		BattleModel.Phase.COMMAND_SELECTION: return maxf(30.0,command_timeout) if BattleVital.is_enemy(enemy) or enemy.enemy_id == &"nim" or BattleJherome.MERCY.enabled(model) else command_timeout
		BattleModel.Phase.RESOLVE_PLAYER_ACTIONS: return 4.5 if BattleVital.is_enemy(enemy) or enemy.enemy_id == &"nim" or BattleJherome.MERCY.enabled(model) else 0.8 if _has_gamble() else 0.3
		BattleModel.Phase.DEATH: return clampf(" ".join(model.log).length()*0.04,2.0,5.0)
		BattleModel.Phase.ENEMY_ATTACK: return 1.8 if model.final_attack_pending else 0.8
		BattleModel.Phase.DODGE: return float(attack_state.get("duration", dodge_duration))
	return 0.3

func _physics_process(delta: float) -> void:
	# Local transport runs on every peer, but identifies the actual local participant.
	if is_active() and int(view.phase) == BattleModel.Phase.DODGE:
		var movement := _local_movement()
		if multiplayer.is_server():
			_accept_intent(1, battle_id, model.turn, movement)
		else:
			_send_elapsed += delta
			# Send edges immediately, repeat held input at 20 Hz, and repeat
			# stops to tolerate dropped unreliable packets.
			var changed := not _intent_sent or movement.is_zero_approx() != _last_intent.is_zero_approx() or movement.distance_squared_to(_last_intent) >= 0.25
			if changed or _send_elapsed >= 0.05:
				_send_elapsed = 0.0
				if changed or movement != _last_intent:
					_zero_intent_retries = 3
				if movement != Vector2.ZERO or _zero_intent_retries > 0:
					_dodge_intent.rpc_id(1, int(view.battle_id), int(view.turn), movement)
					_zero_intent_retries = maxi(0, _zero_intent_retries - 1)
					_last_intent = movement
					_intent_sent = true
	if not multiplayer.is_server() or not is_active(): return
	if _nim_story_wait: return
	if enemy.enemy_id == &"jherome" and model.phase == BattleModel.Phase.START and _creator_intro_wait:
		if not _creator_intro_started:
			_creator_intro_started = true
			_start_creator_intro.call_deferred()
		return
	_elapsed += delta
	if model.phase==BattleModel.Phase.COMMAND_SELECTION and _tick_gamble(): return
	if enemy.enemy_id == &"jherome" and model.phase == BattleModel.Phase.COMMAND_SELECTION and model.enemy_state.get("command_lock",false) and _elapsed >= 1.4:
		model.enemy_state["command_lock"] = false
		_publish()
	if model.phase == BattleModel.Phase.DODGE:
		if BattleVital.enabled(attack_state): _tick_vital(delta)
		elif BattleNim.enabled(attack_state): _tick_nim(delta)
		elif BattleJherome.enabled(attack_state): _tick_creator(delta)
		else: _tick_standard_dodge(delta)

	if _ve09_tick(): return
	if _elapsed < _duration(): return
	match model.phase:
		BattleModel.Phase.START: _set_phase(BattleModel.Phase.ENEMY_ATTACK if (enemy.enemy_id in [&"jherome",&"nim"] or BattleVital.is_enemy(enemy)) else BattleModel.Phase.COMMAND_SELECTION)
		BattleModel.Phase.COMMAND_SELECTION:
			for member in model.members:
				if member.health<=0: continue
				if member.command==-1 or (member.command==BattleModel.Command.GAMBLE and not member.gamble.has("symbols")):
					member.command=BattleModel.Command.DEFEND
					member.gamble.clear()
			if model.commands_ready(): _resolve()
		BattleModel.Phase.RESOLVE_PLAYER_ACTIONS:
			if BattleVital.is_enemy(enemy) and BattleVital.route(model)=="pacifist" and int(model.enemy_state.get("peace_step",0))>=1 and not model.enemy_state.get("vital_named",false):
				_nim_story_wait=true
				_set_phase(BattleModel.Phase.EVALUATE_RESULTS)
				_vital_identity_choices.call_deferred("name")
				return
			_set_phase(
				BattleModel.Phase.EVALUATE_RESULTS
				if (model.enemy_health <= 0 and not model.final_attack_pending and (not BattleVital.is_enemy(enemy) or model.final_attack_completed))
				or model.enemy_friendly or (BattleVital.is_enemy(enemy) and model.final_attack_completed and BattleVital.route(model)!="genocide") or ((enemy.enemy_id == &"nim" or BattleJherome.MERCY.enabled(model)) and model.final_attack_completed)
				else BattleModel.Phase.ENEMY_ATTACK
			)
		BattleModel.Phase.ENEMY_ATTACK: _set_phase(BattleModel.Phase.DODGE)
		BattleModel.Phase.DODGE:
			if BattleVital.is_enemy(enemy):
				if not model.enemy_state.get("opening_done",false):
					model.enemy_state["opening_done"]=true
					_set_phase(BattleModel.Phase.COMMAND_SELECTION)
					return
				if model.final_attack_active and model.alive():
					model.complete_final(enemy)
					model.final_attack_active=false
					_set_phase(BattleModel.Phase.EVALUATE_RESULTS)
					if BattleVital.route(model)!="genocide":
						_nim_story_wait=true
						_vital_identity_choices.call_deferred("consent" if BattleVital.route(model)=="neutral" else "final")
					return
			if enemy.enemy_id == &"nim" and not model.enemy_state.get("opening_done",false):
				model.enemy_state["opening_done"] = true
				_set_phase(BattleModel.Phase.COMMAND_SELECTION)
				return
			if enemy.enemy_id == &"jherome" and not model.enemy_state.get("opening_done",false):
				model.enemy_state["opening_done"] = true
				model.enemy_state["act_command_disabled"] = true
				model.enemy_state["command_lock"] = true
				model.log = ["You made your choice long ago. Jherome crosses out ACT." if model.enemy_state.get("route_variant","") == "genocide" else "Jherome raises his quill. A single stroke crosses ACT. No. Not this time."]
				StoryManager.update_variables({"jherome_surprise_combo_seen":true,"jherome_act_destroyed_seen":true})
				_personal.clear()
				for member in model.members: member.position = Vector2(70 + member.slot * 48,56)
				_set_phase(BattleModel.Phase.COMMAND_SELECTION)
				return
			if enemy.enemy_id == &"yael" and not model.final_attack_active:
				_yael_frozen.clear()
				for hazard in _tick_hazards:
					if hazard.get("shape","") in ["circle","arc_ring"] and _yael_frozen.size() < 96:
						_yael_frozen.append(hazard.duplicate(true))
			var nim_final := enemy.enemy_id == &"nim" and model.final_attack_active and model.alive()
			model.complete_final(enemy)
			model.final_attack_active = false
			if nim_final:
				_nim_story_wait = true
				_set_phase(BattleModel.Phase.EVALUATE_RESULTS)
				_finish_nim_ultimate.call_deferred()
				return
			_set_phase(BattleModel.Phase.EVALUATE_RESULTS)
		BattleModel.Phase.EVALUATE_RESULTS:
			if model.evaluate():
				if model.outcome == "killed":
					model.log = [enemy.death_text if not enemy.death_text.is_empty() else "%s falls silent." % enemy.display_name]
					_set_phase(BattleModel.Phase.DEATH)
				else:
					_finish_result()
			else:
				model.next_turn()
				_set_phase(BattleModel.Phase.COMMAND_SELECTION)

		BattleModel.Phase.DEATH: _finish_result()

func _finish_result() -> void:
	if enemy.enemy_id == &"nim" and model.outcome == "victory": model.outcome = "defeated"
	# Single host commit through the existing typed, saved and replicated story state.
	if model.outcome in ["peaceful", "victory", "killed", "defeated"] and not enemy.outcome_story_key.is_empty():
		var changes := {enemy.outcome_story_key: model.outcome}
		if not enemy.completion_story_key.is_empty(): changes[enemy.completion_story_key] = true
		StoryManager.update_variables(changes)
	_set_phase(BattleModel.Phase.END)
	battle_finished.emit(battle_id, model.outcome)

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

func apply_hit(peer_id: int, kind: String = "") -> bool:
	if not multiplayer.is_server() or not is_active(): return false
	var soul := model.member_for_peer(peer_id)
	if soul == null: return false
	var before := soul.health
	if BattleVital.enabled(attack_state) and BattleVital.component(attack_state,_elapsed).id=="heart_of_veyra" and kind=="vital_pulse" and BattleVital.linked_safe(model,soul): return false
	if not model.hit(peer_id,_incoming_hit_damage(kind,soul)): return false
	if soul.health<before and enemy.enemy_id==&"yhuan" and kind=="puppet_grasp" and soul.puppet_immunity<=0:
		soul.puppet_escape=Vector2.RIGHT if soul.position.x<144 else Vector2.LEFT
		soul.puppet_grab=0.85
		soul.puppet_immunity=3.5
	if soul.health<before and enemy.enemy_id==&"lance":
		if kind in ["fracture_thrust","winged_lunge"] and soul.fractured_guard>0: soul.fractured_guard=0
		elif kind=="fracture_thrust": soul.fractured_guard=4.0
		if kind=="shatter_wave": soul.fracture_slow=0.6
	if BattleVital.is_enemy(enemy) and soul.health<before: _vital.hit(model,kind)
	if enemy.enemy_id==&"nim":
		if soul.health<=0 and not attack_state.is_empty():
			attack_state.params["nim_downed"]=model.members.filter(func(m: BattleParticipant) -> bool: return m.health<=0).map(func(m: BattleParticipant) -> int: return m.peer_id)
			_attack_timeline.update_targets(attack_state.params)
		if kind!="nim_break": _nim.add_hit(model,kind)
	_soul_links.reconcile(_elapsed)
	if not model.alive(): _set_phase(BattleModel.Phase.EVALUATE_RESULTS)
	else: _publish()
	return true

func close_battle() -> bool:
	if not multiplayer.is_server() or model.phase != BattleModel.Phase.END: return false
	if enemy != null and enemy.enemy_id == &"jherome":
		model.enemy_state["act_command_disabled"] = false
		model.enemy_state["command_lock"] = false
	_set_phase(BattleModel.Phase.IDLE)
	return true

func _set_phase(phase: BattleModel.Phase) -> void:
	if model.phase==BattleModel.Phase.DODGE and phase!=BattleModel.Phase.DODGE:
		for member in model.members: member.gamble_status.finish_dodge()
	if phase in [BattleModel.Phase.IDLE,BattleModel.Phase.END]:
		for member in model.members:
			member.gamble.clear()
			member.gamble_status.clear()
		_audience = AudienceAttention.new()
		_momentum.reset()
		_yael_frozen.clear()
	if _vital_chambers and phase != BattleModel.Phase.DODGE:
		_personal.leave_identity(model.members)
		_vital_chambers=false
	if _nim_in_chambers and phase != BattleModel.Phase.DODGE:
		_personal.leave_identity(model.members)
		_nim_in_chambers = false
	_morph_repositions.clear()
	model.arena_geometry = {}
	model.soul_time_scale = 1.0
	model.flow_control_ratio = 1.0
	model.phase = phase
	_ve09_reset()
	if phase == BattleModel.Phase.DEATH: _ve09_death()
	elif phase == BattleModel.Phase.EVALUATE_RESULTS and not _nim_story_wait: _ve09_opening()
	if phase == BattleModel.Phase.ENEMY_ATTACK and model.final_attack_pending and model.enemy_state.get("route_variant","") == "genocide":
		model.rewrite_health_cap(8)
		model.log = ["Jherome writes 8 over the party's HP. Eight will be enough."]
	elif phase not in [BattleModel.Phase.ENEMY_ATTACK,BattleModel.Phase.DODGE]:
		model.current_hp_cap = 0
	_elapsed = 0.0
	_intents.clear()

	model.resonance_config = {"mode":0}
	for member in model.members:
		BattleSoulResonance.reset(member)
		member.puppet_grab = 0
		member.puppet_immunity = 0
		member.charm_remaining = 0
		member.bracing = false
		member.fractured_guard = 0
		member.fracture_slow = 0
		member.morph_grace = 0
		member.charm_immunity = 0
	if phase == BattleModel.Phase.DODGE:
		_nim.reset()
		_vital.reset()
		_nim_in_chambers = false
		if enemy.enemy_id == &"stanly": _audience.begin_attack(model)
		if enemy.enemy_id == &"renz": _momentum.begin_attack()
		attack_state = _create_attack_state()
		_vital_cue=""
		_creator_rules.reset()
		if BattleJherome.enabled(attack_state): _personal.configure(attack_state.params.creator_roster)
		_target_cursor = 0
		_resonance_cursor = 0
		_soul_links.configure(attack_state.params,model.members)
		_soul_links.reconcile(0)
		_attack_timeline.configure(String(attack_state.pattern_id), int(attack_state.seed), attack_state.params)
	else:
		model.final_attack_active = false
		attack_state = {}
		_personal.clear()
		_nim.reset()
		_vital.reset()
		_nim_in_chambers = false
		_creator_rules.reset()
		_soul_links.clear()
		_attack_timeline.clear()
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
		"personal_arenas": _personal.snapshot() if BattleJherome.enabled(attack_state) or BattleNim.enabled(attack_state) or BattleVital.enabled(attack_state) else [],
		"vital": {"state":model.enemy_state.duplicate(),"geometry":model.arena_geometry,"anchors":attack_state.get("params",{}).get("vital_anchors",[]),"personal":_personal.snapshot()} if BattleVital.is_enemy(enemy) else {},
		"nim": _nim.frame(model,attack_state,_elapsed) if enemy != null and enemy.enemy_id == &"nim" else {},
		"creator_echoes": _creator_rules.echoes.duplicate() if BattleJherome.enabled(attack_state) else {},
		"creator_controls":_creator_controls(),
		"invulnerable_peers":model.members.filter(func(m: BattleParticipant) -> bool: return model.phase == BattleModel.Phase.DODGE and m.health > 0 and m.hit_cooldown > 0).map(func(m: BattleParticipant) -> int: return m.peer_id),
		"momentum": _momentum.snapshot(model,attack_state,_elapsed),
		"fractured_peers": model.members.filter(func(m: BattleParticipant) -> bool: return m.fractured_guard > 0).map(func(m: BattleParticipant) -> int: return m.peer_id),
		"grabbed_peers": model.members.filter(func(m: BattleParticipant) -> bool: return m.puppet_grab > 0).map(func(m: BattleParticipant) -> int: return m.peer_id),
		"slowed_peers": model.members.filter(func(m: BattleParticipant) -> bool: return m.fracture_slow > 0).map(func(m: BattleParticipant) -> int: return m.peer_id),
		"braced_peers": model.members.filter(func(m: BattleParticipant) -> bool: return m.bracing).map(func(m: BattleParticipant) -> int: return m.peer_id),
		"audience": _audience.snapshot(model,attack_state,_elapsed),
		"charmed_peers": model.members.filter(func(m: BattleParticipant) -> bool: return m.charm_remaining > 0).map(func(m: BattleParticipant) -> int: return m.peer_id),
		"links": _soul_links.records.duplicate(true),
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

func _defend_hint() -> String:
	var charges := enemy.final_sequence.defend_hits if model.final_attack_active and enemy.final_sequence != null else enemy.defend_hits
	return "Timeout guard absorbs %d hit%s." % [charges,"" if charges == 1 else "s"] if charges >= 0 else "Timeout guard is temporary."
func _publish() -> void:
	_version += 1
	var members: Array[Dictionary] = []
	for member in model.members:
		if model.phase==BattleModel.Phase.COMMAND_SELECTION and member.gamble.has("symbols"): member.gamble["elapsed"]=maxf(0,_elapsed-float(member.gamble.get("started_at",_elapsed)))
		members.append(member.to_wire())
	_install_view({"active": model.phase != BattleModel.Phase.IDLE, "version": _version,
		"battle_id": battle_id, "phase": model.phase, "phase_name": BattleModel.PHASE_NAMES[model.phase],
		"turn": model.turn, "enemy": enemy.display_name, "enemy_path": enemy.resource_path, "enemy_health": model.enemy_health, "enemy_hit_serial":model.enemy_hit_serial,
		"defend_hint": _defend_hint(), "enemy_max_health": model.enemy_max_health,
		"final_attack_pending": model.final_attack_pending, "final_attack_active": model.final_attack_active,"final_attack_completed":model.final_attack_completed,
		"final_hp_cap":model.current_hp_cap, "members": members, "log": model.log.duplicate(), "ve09_line": _ve09_text(), "outcome": model.outcome,
		"momentum": _momentum.snapshot(model,attack_state,_elapsed), "audience": _audience.snapshot(model,attack_state,_elapsed), "remaining": maxf(0, _duration() - _elapsed), "attack": attack_state.duplicate(true), "act_options":
		model.available_act_options(enemy), "enemy_state": model.enemy_state.duplicate(true), "enemy_spareable": model.enemy_spareable, "mercy_available":not _mercy_act().is_empty(), "enemy_friendly": model.enemy_friendly})
	if multiplayer.is_server() and not world.offline_mode and not NetworkManager.is_disconnecting:
		for peer_id in NetworkManager.get_loaded_peers():
			if peer_id != 1: _receive_state.rpc_id(peer_id, view)

@rpc("authority", "call_remote", "reliable")
func _receive_state(state: Dictionary) -> void:
	if multiplayer.is_server() or int(state.version) <= _received_version: return
	var path := String(state.get("enemy_path", ""))
	if (enemy == null or enemy.resource_path != path) and path.begins_with("res://data/enemies/") and path.ends_with(".tres") and ".." not in path:
		var definition := load(path) as BattleEnemyDefinition
		if definition != null: enemy = definition
	_received_version = int(state.version)
	# The RPC decoder already owns a fresh snapshot on this client.
	_install_view(state)

func _install_view(state: Dictionary) -> void:
	var changed_phase: bool = view.get("phase", 0) != state.phase
	view = state
	var local_mode := 0
	for member in state.get("members",[]):
		if int(member.peer_id) == multiplayer.get_unique_id(): local_mode = int(member.get("resonance_mode",0))
	if local_mode != _local_resonance_mode or changed_phase:
		_phase_action_release = Input.is_action_pressed("action")
	_local_resonance_mode = local_mode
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
	_personal.remove_peer(peer_id)
	if not multiplayer.is_server() or not is_active(): return
	model.remove_peer(peer_id)
	_soul_links.reconcile(_elapsed)
	_update_positions()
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
	if enemy.enemy_id == &"jherome" and not model.enemy_state.get("opening_done",false):
		var seed_value := battle_id * 10007 + model.turn * 7919
		var p := BattleJherome.opening(enemy,model,seed_value)
		return {"attack_id":"%d:opening" % battle_id,"pattern_id":"boss_final_sequence","name":"SURPRISE COMBO","seed":seed_value,"start_time_msec":Time.get_ticks_msec(),"duration":p.duration,"params":p}
	var rotation := enemy.aggressive_attacks if not enemy.aggressive_attacks.is_empty() and float(model.enemy_health) <= model.enemy_max_health * enemy.aggressive_threshold else enemy.attacks
	if enemy.enemy_id == &"lance": rotation = BattleLance.pool(enemy,model)
	if enemy.enemy_id == &"yael": rotation = BattleYael.pool(enemy,model)
	if enemy.enemy_id == &"nim": rotation = BattleNim.pool(enemy,model)
	if BattleVital.is_enemy(enemy): rotation = BattleVital.pool(enemy,model)
	if not rotation.is_empty():
		var attack: BattleAttackDefinition = rotation[(model.turn - 1) % rotation.size()]
		if enemy.randomize_attacks:
			var candidates: Array[BattleAttackDefinition] = []
			for candidate in rotation:
				if candidate.pattern_id == _previous_attack_id: continue
				if model.turn <= enemy.opening_turns and not enemy.opening_attack_ids.is_empty() and candidate.pattern_id not in enemy.opening_attack_ids: continue
				candidates.append(candidate)
			if candidates.is_empty(): candidates.assign(rotation)
			var rng := RandomNumberGenerator.new()
			rng.seed = battle_id * 10007 + model.turn * 7919
			attack = candidates[rng.randi_range(0, candidates.size() - 1)]
		if enemy.enemy_id == &"nim":
			if not model.enemy_state.get("opening_done",false): attack = enemy.attacks[0]
			elif BattleNim.phase(model)>=2 and _previous_attack_id != &"nim_the_convergence" and (model.turn%3==0 or int(model.enemy_state.get("peace_step",0))==3 and not model.enemy_state.get("convergence_survived",false)): attack = enemy.attacks[4]
		if BattleVital.is_enemy(enemy) and not model.enemy_state.get("opening_done",false): attack=enemy.attacks[0]
		if BattleVital.is_enemy(enemy) and BattleVital.route(model)=="pacifist" and model.turn%3==0: attack=enemy.attacks[3 if model.turn%6 else 5]
		if model.final_attack_pending:
			attack = enemy.final_attack
			model.final_attack_pending = false
			model.final_attack_triggered = true
			model.final_attack_active = true
			if enemy.final_sequence != null:
				for member in model.members:
					if member.defending: member.defend_charges = enemy.final_sequence.defend_hits
		else:
			_previous_attack_id = attack.pattern_id
		if enemy.enemy_id == &"lance" and attack.pattern_id != &"cracked_guard": model.enemy_state["guard_actions"] = 0
		return {"attack_id": "%d:%d" % [battle_id, model.turn], "pattern_id": String(attack.pattern_id),
			"name": attack.display_name, "seed": battle_id * 10007 + model.turn * 7919,
			"start_time_msec": Time.get_ticks_msec(), "duration": _selected_attack_duration(attack), "params": _attack_parameters(attack)}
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
		"params": enemy.attack_parameters_for_turn(pattern_id, params, model.turn),
	}
func _puppet_final_parameters(pattern: String, base: Dictionary, turn: int) -> Dictionary:
	return BattleYhuan.component(pattern,enemy.attack_parameters_for_turn(pattern,base,turn),float(model.enemy_state.get("tension",35)))

func _yael_final_parameters(pattern: String, base: Dictionary, turn: int) -> Dictionary:
	return BattleYael.component(pattern,enemy.attack_parameters_for_turn(pattern,base,turn),float(model.enemy_state.get("awakening",0)))

func _attack_parameters(attack: BattleAttackDefinition) -> Dictionary:
	if model.final_attack_active and enemy.final_sequence != null:
		var sequence := BattleJherome.MERCY.sequence(enemy,model.members.size()) if BattleJherome.MERCY.enabled(model) else enemy.final_sequence
		var result := sequence.build(battle_id * 10007 + model.turn * 7919, model.turn, _puppet_final_parameters if enemy.enemy_id == &"yhuan" else _yael_final_parameters if enemy.enemy_id == &"yael" else enemy.attack_parameters_for_turn)
		if BattleVital.is_enemy(enemy): return BattleVital.prepare(result,model)
		if enemy.enemy_id == &"nim": return BattleNim.prepare(result,model)
		if enemy.final_sequence.creator_theme: return BattleJherome.prepare(result,model,true)
		if enemy.final_sequence.puppet_theme: return BattleYhuan.prepare(result,model,true)
		if enemy.final_sequence.void_theme:
			if not result.segments.is_empty(): result.segments[0].params["frozen_hazards"] = _yael_frozen.duplicate(true)
			return BattleYael.prepare("boss_final_sequence",result,model,true)
		if enemy.final_sequence.arena_morph_theme: return BattleLance.prepare("boss_final_sequence",result,model,true)
		if enemy.final_sequence.momentum_theme: result = _momentum.prepare(result,model,true)
		if enemy.final_sequence.audience_theme: return _audience.prepare(result,model,battle_id * 10007 + model.turn * 7919)
		return _prepare_link_targets(result) if enemy.final_sequence.link_theme else result
	if BattleVital.is_enemy(enemy):
		var p := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		p["active_duration"]=attack.duration
		return BattleVital.prepare(p,model)
	if enemy.enemy_id == &"nim":
		var p := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		p["active_duration"] = attack.duration
		return BattleNim.prepare(p,model,String(attack.pattern_id))
	if String(attack.pattern_id) in BattleJherome.PATTERNS:
		var p := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		if BattleJherome.MERCY.enabled(model): p = BattleJherome.MERCY.parameters(p,model)
		p["hard"] = false if BattleJherome.MERCY.enabled(model) else float(model.enemy_health) <= model.enemy_max_health * 0.7
		p = BattleJherome.prepare_pattern(String(attack.pattern_id),p,attack.duration)
		return BattleJherome.prepare(p,model)
	if String(attack.pattern_id) in BattleYhuan.PATTERNS:
		var p := _puppet_final_parameters(String(attack.pattern_id),attack.parameters,model.turn)
		p["active_duration"] = attack.duration
		return BattleYhuanPatterns.prepare(String(attack.pattern_id),BattleYhuan.prepare(p,model),attack.duration)
	if String(attack.pattern_id) in BattleYael.PATTERNS:
		var p := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		p["active_duration"] = attack.duration
		return BattleYaelPatterns.prepare(String(attack.pattern_id),BattleYael.prepare(String(attack.pattern_id),p,model),attack.duration)
	if String(attack.pattern_id) in BattleFracturePatterns.PATTERNS:
		var parameters := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		parameters["active_duration"] = attack.duration
		return BattleLance.prepare(String(attack.pattern_id),parameters,model)
	if String(attack.pattern_id) in BattleMomentumPatterns.PATTERNS:
		var prepared := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		prepared = BattleMomentumPatterns.prepare_targets(String(attack.pattern_id),prepared,battle_id * 10007 + model.turn * 7919)
		prepared["targets"] = []
		for _time in prepared.get("target_times",[]): prepared.targets.append(Vector2(-999,-999))
		return _momentum.prepare(prepared,model)
	if String(attack.pattern_id) in AudienceAttention.PATTERNS:
		return _audience.prepare(enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn),model,battle_id * 10007 + model.turn * 7919)
	if String(attack.pattern_id) in BattleSoulLinks.PATTERNS:
		return _prepare_link_targets(BattleSoulLinks.prepare(String(attack.pattern_id),enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn),battle_id * 10007 + model.turn * 7919,attack.duration))
	if String(attack.pattern_id) in BattleFlowField.PATTERNS:
		return BattleFlowField.prepare(String(attack.pattern_id), enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn), battle_id * 10007 + model.turn * 7919, attack.duration)
	if attack.pattern_id in [&"bass_drop", &"waveform", &"spotlight", &"tentacle_mix", &"eight_track_grid", &"resonance_rings", &"relay_rail", &"phase_break", &"orbital_interference", &"echo_cross", &"resonance_override", &"scanline", &"calibration_grid", &"loose_components", &"diagnostic_sweep", &"full_diagnostic"]:
		var parameters := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
		if enemy.major_boss: parameters = BattleAttackCadence.apply(String(attack.pattern_id),parameters,attack.duration,model.turn)
		if attack.pattern_id == &"relay_rail" and not parameters.has("wave_times"):
			parameters["overlapping_packets"] = true
			if not parameters.has("packet_hold"): parameters["packet_hold"] = 0.95
			var packet_interval := maxf(0.05,float(parameters.get("interval",0.55 if model.turn <= 3 else 0.46 if model.turn <= 7 else 0.38)))
			var times: Array[float] = []
			var packet_time := 1.6
			while packet_time + float(parameters.get("warning_time",1)) < attack.duration and times.size() < int(parameters.get("count",32)):
				var interrupted := false
				for step in parameters.get("resonance_steps",[]):
					# Clear the old-axis pulses before the authored axis-change grace window.
					if float(step.at) > 1 and packet_time < float(step.at) and packet_time + float(parameters.get("warning_time",1)) + float(parameters.get("packet_hold",0.95)) >= float(step.at): interrupted = true
				if not interrupted: times.append(packet_time)
				packet_time += packet_interval
			parameters["wave_times"] = times
		if parameters.has("target_times"):
			var points: Array[Vector2] = []
			for _time in parameters.target_times: points.append(Vector2(-999, -999))
			parameters["targets"] = points
		return parameters
	if attack.pattern_id == &"last_serving":
		var result := attack.parameters.duplicate(true)
		result["party_size"] = model.members.size()
		return enemy.attack_parameters_for_turn(String(attack.pattern_id),result,model.turn)
	var prepared := enemy.attack_parameters_for_turn(String(attack.pattern_id),attack.parameters,model.turn)
	return BattleAttackCadence.apply(String(attack.pattern_id),prepared,attack.duration,model.turn) if enemy.major_boss else prepared

func _prepare_link_targets(parameters: Dictionary) -> Dictionary:
	var roster: Array[Dictionary] = []
	for member in model.members:
		if member.health > 0: roster.append({"peer_id":member.peer_id,"slot":member.slot})
	parameters["link_roster"] = roster
	parameters["targets"] = []
	parameters["partner_targets"] = []
	parameters["target_groups"] = []
	for _time in parameters.get("target_times",[]):
		parameters.targets.append(Vector2(-999,-999))
		parameters.partner_targets.append(Vector2(-999,-999))
		parameters.target_groups.append([])
	for segment in parameters.get("segments",[]): segment.params["link_roster"] = roster
	return parameters

func _lock_due_targets() -> void:
	var times: Array = attack_state.get("params", {}).get("target_times", [])
	var changed := false
	while _target_cursor < times.size() and _elapsed >= float(times[_target_cursor]):
		var alive_members: Array[BattleParticipant] = []
		for member in model.members:
			if member.health > 0: alive_members.append(member)
		if not alive_members.is_empty():
			var target: BattleParticipant = alive_members[(_target_cursor + model.turn - 1) % alive_members.size()]
			var point := target.position
			if BattleJherome.enabled(attack_state):
				var component := BattleJherome.component(attack_state,float(times[_target_cursor]))
				if component.pattern == "creator_racetrack":
					var intent: Dictionary = _intents.get(target.peer_id,{})
					if not intent.is_empty() and Time.get_ticks_msec() - int(intent.time) <= 300: point += BattleJherome.CORRUPTION.transform(Vector2(intent.movement),_creator_control(target.peer_id)).limit_length(1) * soul_speed * (0.28 if component.params.get("hard",false) else 0.12)
			attack_state.params.targets[_target_cursor] = BattleArenaMorph.clamp_point(point,model.arena_geometry,14) if not model.arena_geometry.is_empty() else point.clamp(Vector2(18,18),BattleModel.ARENA_SIZE - Vector2(18,18))
			if attack_state.params.has("partner_targets"):
				attack_state.params.partner_targets[_target_cursor] = _soul_links.partner_point(target.peer_id).clamp(Vector2(18,18),Vector2(270,94))
				var group: Array[Vector2] = []
				for living in alive_members: group.append(living.position.clamp(Vector2(18,18),Vector2(270,94)))
				attack_state.params.target_groups[_target_cursor] = group
			changed = true
		_target_cursor += 1
	if changed:
		# One reliable snapshot per marker lock; retain cached child timelines.
		_attack_timeline.update_targets(attack_state.params)
		_publish()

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
			if int(hazard.get("for_peer",0)) > 0 and int(hazard.for_peer) != member.peer_id: continue
			if BattleSoulResonance.vulnerable(member, hazard) and BattleAttackPatterns.overlaps_soul(
				hazard,
				member.position,
				BattleModel.SOUL_RADIUS
			):
				if apply_hit(member.peer_id,String(hazard.get("kind",""))) and bool(hazard.get("hypnotic",false)) and member.charm_immunity <= 0:
					member.charm_remaining = 0.8
					member.charm_immunity = 2.0
					member.charm_target = Vector2(144,24)
				break

func _apply_due_resonance() -> void:
	var steps: Array = attack_state.get("params", {}).get("resonance_steps", [])
	while _resonance_cursor < steps.size() and _elapsed >= float(steps[_resonance_cursor].at):
		model.resonance_config = steps[_resonance_cursor].duplicate(true)
		for member in model.members:
			if member.health > 0: BattleSoulResonance.apply(member, model.resonance_config)
		_resonance_cursor += 1
		_update_positions()
		_publish()
func submit_battle_action() -> void:
	if BattleVital.enabled(view.get("attack",{})):
		if multiplayer.is_server(): _accept_vital_action(1,battle_id,model.turn)
		else: _vital_action.rpc_id(1,int(view.battle_id),int(view.turn))
		return
	if BattleJherome.enabled(view.get("attack",{})):
		var aim := _local_movement()
		if multiplayer.is_server(): _accept_creator_action(1,battle_id,model.turn,aim)
		else: _creator_action.rpc_id(1,int(view.battle_id),int(view.turn),aim)
		return
	if BattleYhuan.enabled(view.get("attack",{})):
		if multiplayer.is_server(): _accept_untangle(1,battle_id,model.turn)
		else: _untangle.rpc_id(1,int(view.battle_id),int(view.turn))
		return
	if BattleYael.enabled(view.get("attack",{})): return
	if BattleLance.enabled(view.get("attack",{})):
		if multiplayer.is_server(): _accept_fracture_anchor(1,battle_id,model.turn)
		else: _fracture_anchor.rpc_id(1,int(view.battle_id),int(view.turn))
		return
	if BattleMomentum.enabled(view.get("attack",{})):
		if multiplayer.is_server(): _accept_brace(1,battle_id,model.turn)
		else: _brace.rpc_id(1,int(view.battle_id),int(view.turn))
	elif AudienceAttention.enabled(view.get("attack",{})):
		if multiplayer.is_server(): _accept_audience_action(1,battle_id,model.turn)
		else: _audience_action.rpc_id(1,int(view.battle_id),int(view.turn))
	elif BattleIllusions.enabled(view.get("attack",{})):
		if multiplayer.is_server(): _accept_illusion_action(1,battle_id,model.turn)
		else: _illusion_action.rpc_id(1,int(view.battle_id),int(view.turn))
	else: submit_phase_toggle()

@rpc("any_peer","call_remote","reliable")
func _brace(id: int,turn: int) -> void:
	if multiplayer.is_server(): _accept_brace(multiplayer.get_remote_sender_id(),id,turn)
func _accept_brace(peer: int,id: int,turn: int) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or not BattleMomentum.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member := model.member_for_peer(peer)
	if member == null or member.health <= 0 or member.focus_action_cooldown > 0: return
	member.focus_action_cooldown = 0.25
	member.bracing = not member.bracing
	_publish()

@rpc("any_peer","call_remote","reliable")
func _audience_action(id: int,turn: int) -> void:
	if multiplayer.is_server(): _accept_audience_action(multiplayer.get_remote_sender_id(),id,turn)
func _accept_audience_action(peer: int,id: int,turn: int) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or not AudienceAttention.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member := model.member_for_peer(peer)
	if member == null or member.health <= 0 or member.focus_action_cooldown > 0: return
	member.focus_action_cooldown = 0.25
	var at_light := false
	for light in AudienceAttention.spotlights_at(attack_state,_elapsed):
		if member.position.distance_squared_to(light) <= 24 * 24: at_light = true; break
	if not at_light:
		member.focused = not member.focused
		_publish()
		return
	if _audience.steal(peer,_elapsed,attack_state,model):
		_attack_timeline.update_audience_schedule(attack_state.params)
		_update_positions()
		_publish()

@rpc("any_peer","call_remote","reliable")
func _illusion_action(id: int,turn: int) -> void:
	if multiplayer.is_server(): _accept_illusion_action(multiplayer.get_remote_sender_id(),id,turn)

func _accept_illusion_action(peer_id: int,id: int,turn: int) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or not BattleIllusions.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer_id): return
	var member := model.member_for_peer(peer_id)
	if member == null or member.health <= 0 or member.focus_action_cooldown > 0: return
	member.focus_action_cooldown = 0.25
	var broken: Array = attack_state.params.get("broken_anchors",[]).duplicate()
	var nearest: Dictionary = {}
	var distance := 28.0 * 28.0
	for anchor in BattleIllusions.anchors_at(attack_state,_elapsed):
		if anchor.id in broken: continue
		var squared := member.position.distance_squared_to(anchor.position)
		if squared <= distance: nearest = anchor; distance = squared
	if not nearest.is_empty():
		broken.append(nearest.id)
		attack_state.params["broken_anchors"] = broken
		_attack_timeline.update_illusion_anchors(broken)
	else: member.focused = not member.focused
	_publish()

func submit_phase_toggle() -> void:
	if not is_active() or int(view.phase) != BattleModel.Phase.DODGE or _local_resonance_mode != BattleSoulResonance.Mode.PHASE: return
	if multiplayer.is_server(): _accept_phase_toggle(1, battle_id, model.turn)
	else: _phase_toggle.rpc_id(1, int(view.battle_id), int(view.turn))
@rpc("any_peer", "call_remote", "reliable")
func _phase_toggle(id: int, turn: int) -> void:
	if multiplayer.is_server(): _accept_phase_toggle(multiplayer.get_remote_sender_id(), id, turn)
func _accept_phase_toggle(peer_id: int, id: int, turn: int) -> void:
	if not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or NetworkManager.is_disconnecting: return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer_id): return
	var member := model.member_for_peer(peer_id)
	if member == null or member.health <= 0 or member.resonance_mode != BattleSoulResonance.Mode.PHASE or member.phase_cooldown > 0: return
	member.phased = not member.phased
	member.phase_cooldown = 0.2
	_publish()

func _exit_tree() -> void:
	for member in model.members:
		member.gamble.clear()
		member.gamble_status.clear()
	_nim.reset()
	_vital.reset()
	_nim_story_wait = false
	_personal.clear()
	_creator_rules.reset()
	_creator_intro_wait = false
	model.current_hp_cap = 0
	model.final_attack_pending = false
	model.final_attack_active = false
	model.resonance_config = {"mode":0}
	attack_state.clear()
	_soul_links.clear()
	_attack_timeline.clear()
	_tick_hazards.clear()
	for member in model.members:
		BattleSoulResonance.reset(member)
		member.puppet_grab = 0
		member.puppet_immunity = 0
		member.charm_remaining = 0
		member.charm_immunity = 0
	_intents.clear()

func _input(event: InputEvent) -> void:
	if event.is_action_released("action"): _phase_action_release = false
	if not is_active() or int(view.phase) != BattleModel.Phase.DODGE or (_local_resonance_mode != BattleSoulResonance.Mode.PHASE and not BattleIllusions.enabled(view.get("attack",{})) and not BattleYhuan.enabled(view.get("attack",{}))): return
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return
	if event.is_action_pressed("action") and not event.is_echo():
		if not _phase_action_release: submit_battle_action()
		get_viewport().set_input_as_handled()

@rpc("any_peer","call_remote","reliable")
func _fracture_anchor(id: int, turn: int) -> void:
	if multiplayer.is_server(): _accept_fracture_anchor(multiplayer.get_remote_sender_id(),id,turn)
func _accept_fracture_anchor(peer: int, id: int, turn: int) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or not BattleLance.enabled(attack_state) or BattleYael.enabled(attack_state) or BattleYhuan.enabled(attack_state) or BattleJherome.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member := model.member_for_peer(peer)
	if member == null or member.health <= 0 or member.focus_action_cooldown > 0 or model.arena_geometry.is_empty(): return
	var positions := BattleLance.anchor_positions(model.arena_geometry)
	for index in range(positions.size()):
		if index in attack_state.params.get("anchors_used",[]) or member.position.distance_squared_to(positions[index]) > 24 * 24: continue
		attack_state.params.anchors_used.append(index)
		attack_state.params.anchor_used = true
		for step in attack_state.params.get("arena_steps",[]):
			if float(step.at) > _elapsed + 0.65 and not step.get("reposition",false) and step.preset in ["SMALL","NARROW_HORIZONTAL","NARROW_VERTICAL"]:
				var widened := BattleArenaMorph.morph_to("STANDARD",float(step.at),float(step.seconds))
				step.merge(widened,true)
				break
		BattleFracturePressure.stabilize(model.enemy_state)
		attack_state.params.pressure = model.enemy_state.pressure
		member.focus_action_cooldown = 3.0
		_attack_timeline.update_arena(model.arena_geometry,true)
		_publish()
		return

@rpc("any_peer","call_remote","reliable")
func _untangle(id: int, turn: int) -> void:
	if multiplayer.is_server(): _accept_untangle(multiplayer.get_remote_sender_id(),id,turn)
func _accept_untangle(peer: int, id: int, turn: int) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or not BattleYhuan.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member := model.member_for_peer(peer)
	if member == null or member.health <= 0 or member.focus_action_cooldown > 0 or model.arena_geometry.is_empty(): return
	if BattleYhuan.phase(attack_state,_elapsed) == "THE LAST STRING": return
	# One deliberate Action releases a caught Soul; directional movement always remains possible.
	if member.puppet_grab > 0:
		member.puppet_grab = 0
		member.focus_action_cooldown = 0.5
		_update_positions()
		return
	var positions := BattleYhuan.knot_positions(model.arena_geometry)
	for index in range(positions.size()):
		if index in attack_state.params.knots_used or member.position.distance_squared_to(positions[index]) > 24 * 24: continue
		attack_state.params.knots_used.append(index)
		model.enemy_state.tension = maxf(0,float(model.enemy_state.tension) - 10)
		attack_state.params.tension = model.enemy_state.tension
		attack_state.params.untangle_until = _elapsed + 3.0
		attack_state.params["suppressed_until"] = _elapsed + 3.0
		_attack_timeline.update_targets(attack_state.params)
		# Only the next contraction widens. Other layers and subsequent pulls remain.
		for step in attack_state.params.arena_steps:
			if float(step.at) > _elapsed + 0.8 and String(step.preset) in ["SMALL","TALL","NARROW_VERTICAL"]:
				step.merge(BattleArenaMorph.morph_to("STANDARD",float(step.at),float(step.seconds)),true)
				break
		member.focus_action_cooldown = 2.0
		_publish()
		return

func _tick_standard_dodge(delta: float) -> void:
	if AudienceAttention.enabled(attack_state) and _audience.tick(delta,_elapsed,attack_state,model):
		_attack_timeline.update_audience_schedule(attack_state.params)
		_publish()
	if BattleMomentum.enabled(attack_state) and _momentum.commit(_elapsed,attack_state,model):
		_attack_timeline.update_momentum(attack_state.params)
		_publish()
	if BattleLance.enabled(attack_state):
		model.arena_geometry = BattleArenaMorph.sample(attack_state.params.get("arena_steps",[]),_elapsed,bool(attack_state.params.get("anchor_used",false)))
		for step in attack_state.params.get("arena_steps",[]):
			if BattleYael.enabled(attack_state) and step.has("rotation") and _elapsed >= float(step.at) and not _morph_repositions.has("rotation:%s" % step.at):
				_morph_repositions["rotation:%s" % step.at] = true
				for soul in model.members: soul.morph_grace = maxf(soul.morph_grace,0.3)
			if not step.get("reposition",false) or _elapsed < float(step.at) + float(step.seconds) or _morph_repositions.has(step.at): continue
			_morph_repositions[step.at] = true
			for soul in model.members:
				if soul.health <= 0: continue
				soul.position = BattleArenaMorph.local_point(Vector2(0.82,0.22 + soul.slot * 0.18),model.arena_geometry,BattleModel.SOUL_RADIUS)
				soul.morph_grace = 0.35
		_attack_timeline.update_arena(model.arena_geometry,bool(attack_state.params.get("anchor_used",false)))
		for soul in model.members:
			var safe := BattleArenaMorph.clamp_point(soul.position,model.arena_geometry,BattleModel.SOUL_RADIUS)
			if not safe.is_equal_approx(soul.position):
				soul.position = safe
				soul.morph_grace = 0.18
	_apply_due_resonance()
	_soul_links.reconcile(_elapsed)
	_lock_due_targets()
	_tick_hazards = _attack_timeline.evaluate(_elapsed)
	if BattleMomentum.enabled(attack_state) and _momentum.tick(_elapsed,attack_state,model,_tick_hazards):
		_attack_timeline.update_momentum(attack_state.params)
		_tick_hazards = _attack_timeline.evaluate(_elapsed)
		_publish()
	for member in model.members:
		member.morph_grace = maxf(0,member.morph_grace - delta)
		member.fractured_guard = maxf(0,member.fractured_guard - delta)
		member.fracture_slow = maxf(0,member.fracture_slow - delta)
		member.hit_cooldown = maxf(0.0, member.hit_cooldown - delta)
		member.transition_grace = maxf(0.0, member.transition_grace - delta)
		member.phase_cooldown = maxf(0.0, member.phase_cooldown - delta)
		member.orbit_cooldown = maxf(0.0, member.orbit_cooldown - delta)
		member.focus_action_cooldown = maxf(0.0,member.focus_action_cooldown - delta)
		var intent: Vector2 = Vector2.ZERO
		var packet: Dictionary = _intents.get(member.peer_id, {})
		if not packet.is_empty() and Time.get_ticks_msec() - int(packet.time) <= 300: intent = packet.movement
		if BattleJherome.enabled(attack_state): intent = BattleJherome.CORRUPTION.transform(intent,_creator_control(member.peer_id))
		member.charm_remaining = maxf(0,member.charm_remaining - delta)
		member.charm_immunity = maxf(0,member.charm_immunity - delta)
		var drift := Vector2.ZERO
		if member.charm_remaining > 0: drift = member.position.direction_to(member.charm_target) * minf(18,soul_speed * 0.2)
		var impact_force := BattleMomentum.force_at(_tick_hazards,member.position) * (0.2 if member.bracing else 1.0) if BattleMomentum.enabled(attack_state) else Vector2.ZERO
		var void_force := Vector2.ZERO
		if BattleYael.enabled(attack_state):
			var field := BattleYael.environment(attack_state,_elapsed,member.position,model.arena_geometry)
			void_force = field.flow
			model.soul_time_scale = float(field.speed_scale)
			model.flow_control_ratio = 0.4
		if BattleYhuan.enabled(attack_state):
			member.puppet_grab = maxf(0,member.puppet_grab - delta * (3.0 if intent.dot(member.puppet_escape) > 0.4 else 1.0))
			member.puppet_immunity = maxf(0,member.puppet_immunity - delta)
			model.soul_time_scale = 0.72 if member.puppet_grab > 0 else 1.0
			model.flow_control_ratio = 0.3
			void_force = BattleYhuan.pull(attack_state,_elapsed,member,model.arena_geometry)
		model.move_soul(member.peer_id, intent, delta, soul_speed, void_force + BattleFlowField.sample(attack_state.get("params", BattleFlowField.EMPTY), _elapsed, member.position) + drift + impact_force)
		_check_attack_hits()

	if model.phase != BattleModel.Phase.DODGE:
		return
	var link_hits := _soul_links.tick(delta,_elapsed)
	if not link_hits.is_empty():
		for peer_id in link_hits.duplicate(): apply_hit(peer_id)
	_soul_links.reconcile(_elapsed)
	_update_positions()

func _start_creator_intro() -> void:
	if not is_inside_tree() or multiplayer == null or not multiplayer.is_server() or not is_active() or enemy.enemy_id != &"jherome": return
	var id := battle_id
	var intro := "res://data/dialogue/chapter5/jherome/meeting_genocide.json" if model.enemy_state.get("route_variant","") == "genocide" else enemy.battle_intro_dialogue
	if BattleJherome.MERCY.enabled(model): intro = enemy.battle_intro_dialogue
	if not DialogueManager.start_battle_intro(intro,self):
		model.outcome = "cancelled"
		_finish_result()
		return
	while is_inside_tree() and battle_id == id and is_active() and DialogueManager.current_view().get("active",false):
		await get_tree().process_frame
	if not is_inside_tree() or multiplayer == null or not is_active() or battle_id != id or NetworkManager.is_disconnecting: return
	_creator_intro_wait = false
	StoryManager.update_variables({"jherome_met":true})
	if not BattleJherome.MERCY.enabled(model): StoryManager.update_variables({"jherome_creator_truth_seen":true})
	_set_phase(BattleModel.Phase.COMMAND_SELECTION if BattleJherome.MERCY.enabled(model) else BattleModel.Phase.ENEMY_ATTACK)
func _tick_creator(delta: float) -> void:
	var component := BattleJherome.component(attack_state,_elapsed)
	if _creator_previous_pattern != "creator_trials" and component.pattern == "creator_trials":
		_tick_hazards.clear()
		for member in model.members:
			member.morph_grace = 0
			member.focused = false
	if _creator_previous_pattern == "creator_trials" and component.pattern != "creator_trials":
		for member in model.members:
			member.position = Vector2(70 + member.slot * 48,56)
			member.focused = false
	_creator_previous_pattern = String(component.pattern)
	if component.pattern != "creator_trials":
		_tick_standard_dodge(delta)
		if model.phase != BattleModel.Phase.DODGE: return
		if _creator_rules.tick(attack_state,_elapsed,model,_intents): _publish()
		var extras := _creator_rules.hazards(attack_state,_elapsed)
		for member in model.members:
			if member.health <= 0 or member.hit_cooldown > 0: continue
			for hazard in extras:
				if int(hazard.for_peer) == member.peer_id and BattleAttackPatterns.overlaps_soul(hazard,member.position,BattleModel.SOUL_RADIUS):
					apply_hit(member.peer_id,String(hazard.kind))
					break
		return
	# No normal movement, field, morph hazards or history echoes leak into personal modes.
	_creator_rules.echoes.clear()
	for member in model.members:
		member.hit_cooldown = maxf(0,member.hit_cooldown - delta)
		member.focus_action_cooldown = maxf(0,member.focus_action_cooldown - delta)
		var intent := Vector2.ZERO
		var input: Dictionary = _intents.get(member.peer_id,{})
		if not input.is_empty() and Time.get_ticks_msec() - int(input.time) <= 300: intent = input.movement
		intent = BattleJherome.CORRUPTION.transform(intent,_creator_control(member.peer_id))
		_personal.move(member,intent,delta,component.params,float(component.time),int(attack_state.seed),soul_speed)
		if member.health <= 0 or member.hit_cooldown > 0 or not _personal.states.has(member.peer_id): continue
		var s: Dictionary = _personal.states[member.peer_id]
		var soul_hit := false
		var body_hit := false
		for hazard in _personal.hazards(member.peer_id):
			soul_hit = soul_hit or BattleAttackPatterns.overlaps_soul(hazard,member.position,BattleModel.SOUL_RADIUS)
			if int(s.mode) == 2: body_hit = body_hit or BattleAttackPatterns.overlaps_soul(hazard,s.body,BattleModel.SOUL_RADIUS)
		if soul_hit or body_hit:
			apply_hit(member.peer_id,"divided_double" if soul_hit and body_hit else "personal_ink")
			if model.phase != BattleModel.Phase.DODGE: return
	_update_positions()
@rpc("any_peer","call_remote","reliable")
func _creator_action(id: int, turn: int, aim: Vector2) -> void:
	if multiplayer.is_server(): _accept_creator_action(multiplayer.get_remote_sender_id(),id,turn,aim)
func _accept_creator_action(peer: int, id: int, turn: int, aim: Vector2) -> void:
	if not aim.is_finite(): return
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase != BattleModel.Phase.DODGE or id != battle_id or turn != model.turn or not BattleJherome.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member := model.member_for_peer(peer)
	if member == null or member.health <= 0 or member.focus_action_cooldown > 0: return
	member.focus_action_cooldown = 0.12
	var component := BattleJherome.component(attack_state,_elapsed)
	aim = BattleJherome.CORRUPTION.transform(aim,_creator_control(peer))
	if component.pattern == "creator_trials":
		# Bundle directional input with Action; independent ENet channels cannot reorder the aim.
		if _personal.states.has(peer) and int(_personal.states[peer].mode) == 1 and aim.length() > 0.4:
			_personal.states[peer].facing = Vector2(signf(aim.x),0) if absf(aim.x) > absf(aim.y) else Vector2(0,signf(aim.y))
		_personal.action(peer)
	else: member.focused = not member.focused
	_update_positions()

func _creator_control(peer: int) -> Dictionary:
	var member := model.member_for_peer(peer)
	return BattleJherome.CORRUPTION.state(attack_state.get("params",{}),_elapsed,peer,member != null and member.health > 0 and model.phase == BattleModel.Phase.DODGE)
func _creator_controls() -> Dictionary:
	var result: Dictionary = {}
	if not BattleJherome.enabled(attack_state): return result
	for member in model.members: result[str(member.peer_id)] = _creator_control(member.peer_id)
	return result

func _creator_session_ended(_reason: String) -> void:
	for member in model.members:
		member.gamble.clear()
		member.gamble_status.clear()
	_nim.reset()
	_vital.reset()
	_nim_story_wait = false
	_nim_in_chambers = false
	_vital_chambers = false
	model.current_hp_cap = 0
	_personal.clear()
	_creator_rules.reset()
	_intents.clear()
	attack_state.clear()
	if is_inside_tree(): _install_view({"active":false,"phase":BattleModel.Phase.IDLE})

func _selected_attack_duration(attack: BattleAttackDefinition) -> float:
	if model.final_attack_active and enemy.final_sequence != null:
		return BattleJherome.MERCY.sequence(enemy,model.members.size()).duration() if BattleJherome.MERCY.enabled(model) else enemy.final_sequence.duration()
	return attack.duration


func _tick_nim(delta: float) -> void:
	var chambers := BattleNim.chambers(attack_state,_elapsed)
	if chambers != _nim_in_chambers:
		var origins: Dictionary = {}
		for member in model.members: origins[member.peer_id]=member.position
		if chambers: _personal.enter_identity(model.members)
		else: _personal.leave_identity(model.members)
		_nim_in_chambers = chambers
		for member in model.members:
			if not member.position.is_equal_approx(origins[member.peer_id]): member.morph_grace=0.9 if chambers else 0.35
	var changed := _nim.tick(attack_state,_elapsed,model)
	for member in model.members:
		member.hit_cooldown=maxf(0,member.hit_cooldown-delta)
		member.morph_grace=maxf(0,member.morph_grace-delta)
		if member.health<=0: continue
		var intent := Vector2.ZERO
		var packet: Dictionary = _intents.get(member.peer_id,{})
		if not packet.is_empty() and Time.get_ticks_msec()-int(packet.time)<=300: intent=packet.movement
		if chambers: _personal.move_identity(member,intent,delta,soul_speed)
		else:
			model.arena_geometry=BattleArenaMorph.sample([],0)
			var force := _nim.attraction(attack_state,_elapsed,model,member,soul_speed)
			model.move_soul(member.peer_id,intent,delta,soul_speed,Vector2.ZERO,force)
	if changed: _attack_timeline.update_targets(attack_state.params)
	_tick_hazards=_attack_timeline.evaluate(_elapsed)
	_check_attack_hits()
	if model.phase!=BattleModel.Phase.DODGE: return
	if float(model.enemy_state.get("convergence",0))>=100:
		_nim.break_spell(attack_state,_elapsed,model)
		_attack_timeline.update_targets(attack_state.params)
		_tick_hazards.clear()
		for member in model.members:
			if member.health>0: apply_hit(member.peer_id,"nim_break")
		changed=true
	if chambers:
		for member in model.members:
			if _personal.states.has(member.peer_id): _personal.states[member.peer_id]["health"]=member.health
	if changed and model.phase==BattleModel.Phase.DODGE: _publish()
	_update_positions()

func _nim_story_valid(id: int) -> bool:
	return is_inside_tree() and multiplayer != null and multiplayer.is_server() and not NetworkManager.is_disconnecting and battle_id==id and is_active() and enemy!=null and enemy.enemy_id==&"nim"

func _nim_say(file: String, id: int) -> bool:
	if not _nim_story_valid(id): return false
	if not DialogueManager.start_battle_story("res://data/dialogue/chapter5/nim/"+file,self): return false
	while _nim_story_valid(id) and DialogueManager.current_view().get("active",false): await get_tree().process_frame
	return _nim_story_valid(id)

func _finish_nim_ultimate() -> void:
	var id := battle_id
	if not await _nim_say("after_ultimate.json",id):
		_cancel_nim_story(id)
		return
	for slot in range(4):
		if not _nim_story_valid(id): return
		var member: BattleParticipant = null
		for candidate in model.members:
			if candidate.slot==slot: member=candidate
		var result := ""
		var source := "human"
		if member!=null and member.peer_id in world.loaded_peer_ids():
			StoryManager.set_player(member.player_id,"nim_identity_choice","")
			model.enemy_state["nim_choice_slot"]=slot
			model.log=["Nim waits for %s to answer for themselves." % PlayableCharacters.for_slot(slot).capitalize()]
			_publish()
			var options: Array = [{"id":"yes","text":"I could, if it were my own choice."},{"id":"no","text":"I could not choose that now."},{"id":"unsure","text":"I do not know yet."}]
			if not ChoiceManager.start_individual("nim_identity_%d_%d" % [id,slot],member.peer_id,"%s: knowing the risk, could you choose recombination? This is not your final decision." % PlayableCharacters.for_slot(slot).capitalize(),options,"nim_identity_choice"):
				_cancel_nim_story(id)
				return
			while _nim_story_valid(id) and ChoiceManager.is_choice_active(): await get_tree().process_frame
			if not _nim_story_valid(id): return
			result=String(StoryManager.get_player(member.player_id,"nim_identity_choice",""))
			if result.is_empty(): source="authored_disconnected"
		else: source="authored_absent"
		if source!="human":
			var authored := ["not_without_everyone","not_at_any_cost","need_to_know_more","not_ready"]
			result=authored[slot]
			if not await _nim_say("absent_%s.json" % PlayableCharacters.for_slot(slot),id):
				_cancel_nim_story(id)
				return
		if not StoryManager.update_variables({"nim_choice_%s" % PlayableCharacters.for_slot(slot):result,"nim_choice_%s_source" % PlayableCharacters.for_slot(slot):source}):
			_cancel_nim_story(id)
			return
	if not await _nim_say("after_choices.json",id):
		_cancel_nim_story(id)
		return
	model.enemy_state["nim_choices_complete"]=true
	StoryManager.update_variables({"nim_individual_choice_complete":true})
	_nim_story_wait=false
	_elapsed=0
	_publish()

func _cancel_nim_story(id: int) -> void:
	if not _nim_story_valid(id): return
	_nim_story_wait=false
	model.outcome="cancelled"
	_set_phase(BattleModel.Phase.END)
	battle_finished.emit(battle_id,model.outcome)

func _tick_vital(delta: float) -> void:
	var chambers := BattleVital.chambers(attack_state,_elapsed)
	if chambers!=_vital_chambers:
		var origins: Dictionary={}
		for member in model.members: origins[member.peer_id]=member.position
		if chambers: _personal.enter_identity(model.members)
		else: _personal.leave_identity(model.members)
		_vital_chambers=chambers
		for member in model.members:
			if not member.position.is_equal_approx(origins[member.peer_id]): member.morph_grace=0.9 if chambers else 0.35
	var changed:=_vital.tick(attack_state,_elapsed,delta,model)
	model.arena_geometry=_vital.geometry(attack_state,_elapsed)
	for member in model.members:
		member.hit_cooldown=maxf(0,member.hit_cooldown-delta)
		member.morph_grace=maxf(0,member.morph_grace-delta)
		if member.health<=0: continue
		var intent:=Vector2.ZERO
		var packet: Dictionary=_intents.get(member.peer_id,{})
		if not packet.is_empty() and Time.get_ticks_msec()-int(packet.time)<=300: intent=packet.movement
		if chambers: _personal.move_identity(member,intent,delta,soul_speed)
		else:
			var clamped:=BattleArenaMorph.clamp_point(member.position,model.arena_geometry,BattleModel.SOUL_RADIUS)
			if not clamped.is_equal_approx(member.position):
				member.position=clamped
				member.morph_grace=maxf(member.morph_grace,0.35)
			model.move_soul(member.peer_id,intent,delta,soul_speed,Vector2.ZERO,_vital.force(attack_state,_elapsed,model,member,soul_speed))
	if changed: _attack_timeline.update_targets(attack_state.params)
	_tick_hazards=_attack_timeline.evaluate(_elapsed)
	_check_attack_hits()
	if model.phase!=BattleModel.Phase.DODGE: return
	if _vital.break_identity(attack_state,_elapsed,model):
		_attack_timeline.update_targets(attack_state.params)
		_tick_hazards.clear()
		for member in model.members:
			if member.health>0: apply_hit(member.peer_id,"vital_break")
		changed=true
	var cue:=BattleVital.cue(attack_state,_elapsed)
	if cue!=_vital_cue:
		_vital_cue=cue
		model.log=[cue]
		changed=true
	if chambers:
		for member in model.members:
			if _personal.states.has(member.peer_id): _personal.states[member.peer_id]["health"]=member.health
	if changed and model.phase==BattleModel.Phase.DODGE: _publish()
	_update_positions()

@rpc("any_peer","call_remote","reliable")
func _vital_action(id: int, turn: int) -> void:
	if multiplayer.is_server(): _accept_vital_action(multiplayer.get_remote_sender_id(),id,turn)
func _accept_vital_action(peer: int, id: int, turn: int) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase!=BattleModel.Phase.DODGE or id!=battle_id or turn!=model.turn or not BattleVital.enabled(attack_state): return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member:=model.member_for_peer(peer)
	if member!=null and _vital.action(attack_state,_elapsed,model,member):
		_attack_timeline.update_targets(attack_state.params)
		_publish()
func _vital_story_valid(id: int) -> bool:
	return is_inside_tree() and multiplayer!=null and multiplayer.is_server() and not NetworkManager.is_disconnecting and battle_id==id and is_active() and BattleVital.is_enemy(enemy)
func _vital_say(file: String, id: int) -> bool:
	if not _vital_story_valid(id): return false
	if not DialogueManager.start_battle_story("res://data/dialogue/chapter5/vital/"+file+".json",self): return false
	while _vital_story_valid(id) and DialogueManager.current_view().get("active",false): await get_tree().process_frame
	return _vital_story_valid(id)
func _vital_identity_choices(kind: String) -> void:
	var id:=battle_id
	var introduction := "neutral_decision" if kind=="consent" else "name_affirmation" if kind=="name" else "final_affirmation"
	if not await _vital_say(introduction,id):
		_cancel_vital_story(id)
		return
	if kind == "consent":
		await _vital_merge_choices(id)
		return
	# Freeze ownership before awaiting. Late joiners never inherit another Soul's vote.
	var owners: Dictionary=_vital_owners.duplicate(true)
	var results: Dictionary={}
	var sources: Dictionary={}
	for slot in range(4):
		var character: String=BattleVital.IDENTITIES[slot]
		var result := "affirm"
		var source := "authored_absent"
		var owner: Dictionary=owners.get(slot,{})
		if not owner.is_empty() and int(owner.peer) in world.loaded_peer_ids():
			source="human"
			result=""
			while result.is_empty() and _vital_story_valid(id) and int(owner.peer) in world.loaded_peer_ids():
				StoryManager.set_player(String(owner.player),"vital_identity_choice","")
				var options: Array=[{"id":"affirm","text":"I am %s. I choose to stay myself." % character.capitalize()},{"id":"wait","text":"I need a moment."}]
				model.log=["%s must answer for themselves." % character.capitalize()]
				_publish()
				if not ChoiceManager.start_individual("vital_%d_%s_%d" % [id,kind,slot],int(owner.peer),"%s: your life is yours to choose." % character.capitalize(),options,"vital_identity_choice"):
					_cancel_vital_story(id)
					return
				while _vital_story_valid(id) and ChoiceManager.is_choice_active(): await get_tree().process_frame
				if not _vital_story_valid(id): return
				result=String(StoryManager.get_player(String(owner.player),"vital_identity_choice",""))
				if result=="wait": result=""
			if result.is_empty() or int(owner.peer) not in world.loaded_peer_ids():
				source="authored_disconnected"
				result="affirm"
		if not owner.is_empty() and int(owner.peer) not in world.loaded_peer_ids(): source="authored_disconnected"
		if source!="human":
			# The existing absent companions assert their independence. No inferred
			# consent to erasure from a missing client, timeout or Nim's earlier answer.
			if not await _vital_say("absent_"+character,id):
				_cancel_vital_story(id)
				return
		results[character]=result
		sources[character]=source
	if kind=="name": model.enemy_state["vital_named"]=true
	else: model.enemy_state["vital_affirmed"]=true
	_nim_story_wait=false
	_elapsed=0
	if kind=="name": _set_phase(BattleModel.Phase.ENEMY_ATTACK)
	else: _publish()
func _vital_merge_choices(id: int) -> void:
	var owners: Dictionary = _vital_owners.duplicate(true)
	var disconnected := false
	for slot in owners:
		if int(owners[slot].peer) not in world.loaded_peer_ids(): disconnected = true
	var answers: Dictionary = {}
	if not disconnected:
		if not ChoiceManager.start_identity_consent("vital_%d_merge" % id, owners):
			_cancel_vital_story(id)
			return
		while _vital_story_valid(id) and ChoiceManager.is_choice_active(): await get_tree().process_frame
		if not _vital_story_valid(id): return
		answers = ChoiceManager.consent_result().get("votes", {})
	var unanimous := not disconnected and not owners.is_empty()
	for slot in owners:
		if answers.get(str(owners[slot].peer), "") != "become": unanimous = false
	# Existing authored Echo companions follow explicit human consent. Solo has
	# exactly one confirmation; an absent human is never converted into an Echo yes.
	var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters/vital_absent_consent.json"))
	if unanimous:
		for slot in range(4):
			if owners.has(slot): continue
			var identity: String = BattleVital.IDENTITIES[slot]
			var answer: Dictionary = authored.get(identity, {})
			if answer.get("answer", "") != "become": unanimous = false; break
			if not await _vital_say(String(answer.get("dialogue", "")), id):
				_cancel_vital_story(id)
				return
	# Disconnect during an authored response revokes consent, before commitment.
	for slot in owners:
		if int(owners[slot].peer) not in world.loaded_peer_ids(): unanimous = false
	var values: Dictionary = {"vital_neutral_choice":"become" if unanimous else "remain"}
	for slot in range(4):
		var identity: String = BattleVital.IDENTITIES[slot]
		var owner: Dictionary = owners.get(slot, {})
		var connected: bool = not owner.is_empty() and int(owner.peer) in world.loaded_peer_ids()
		values["vital_consent_" + identity] = (String(answers.get(str(owner.peer), "not_needed")) if connected else "remain") if not owner.is_empty() else ("become" if unanimous else "remain")
		values["vital_consent_" + identity + "_source"] = "human" if connected else "authored_absent" if owner.is_empty() else "authored_disconnected"
		if connected: StoryManager.set_player(String(owner.player), "vital_identity_choice", String(values["vital_consent_" + identity]))
	if not StoryManager.update_variables(values):
		_cancel_vital_story(id)
		return
	model.enemy_state["vital_ending"] = "one_soul" if unanimous else "four_souls"
	model.enemy_state["vital_decision_complete"] = true
	_nim_story_wait = false
	_elapsed = 0
	_publish()

func _cancel_vital_story(id: int) -> void:
	if not _vital_story_valid(id): return
	_nim_story_wait=false
	model.outcome="cancelled"
	_set_phase(BattleModel.Phase.END)
	battle_finished.emit(battle_id,model.outcome)

func _incoming_hit_damage(kind: String, soul: BattleParticipant) -> int:
	if enemy.enemy_id==&"jherome":
		if model.current_hp_cap==8: return 3 if kind=="period_wave" else 2 if kind in ["divided_double","word_break"] else 1
		if BattleJherome.MERCY.enabled(model): return 2 if kind in ["period_wave","divided_double"] else 1
		return 3 if kind=="period_wave" else 2 if kind in ["divided_double","glyph","word_break"] else 1
	if enemy.enemy_id==&"lance" and kind in ["fracture_thrust","winged_lunge"] and soul.fractured_guard>0: return 2
	if BattleVital.is_enemy(enemy): return 2 if BattleVital.route(model)!="pacifist" and kind in ["vital_prediction","vital_memory_core","vital_dead_region","vital_break"] else 1
	if enemy.enemy_id==&"nim": return 4 if kind=="nim_shockwave" else 2 if kind in ["nim_break","nim_core","nim_overlap","nim_thread"] else 1
	return 1

# VE09. Only the host selects pages. The action log and combat rules stay intact.
const VE09_VOICES = {
 "leynard": [
  "ask_why",
  "I practiced this speech on a lamp. It blinked.",
  "Easy. Sit down. That's an order. ...Please.",
  "I thought we were past this.",
  "Could we walk back together?",
  "Tell Pella I'll be a little late.",
  "Leynard"
 ],
 "wilson": [
  "wait",
  "You waited. I've never got this far in a conversation.",
  "Hold still. I'm counting your breaths.",
  "I had my hands off the controls.",
  "Here. You can keep the pencil.",
  "There's a spare key under the mat.",
  "Wilson"
 ],
 "rjay": [
  "relay",
  "The echo just asked me to explain it again.",
  "Your signal keeps cutting out. Talk to me.",
  "I left the channel open for you.",
  "Call me when you get there.",
  "Can anybody hear me?",
  "Rjay"
 ],
 "emman": [
  "listen",
  "That little cough was hand six asking for a solo.",
  "You're losing the beat. Take mine for a bit.",
  "Every hand was up. All eight.",
  "Eight hands and I still needed yours.",
  "Leave the quiet seats open.",
  "Emman"
 ],
 "janella": [
  "still",
  "I can hear you trying very hard to be quiet.",
  "Breathe with me. I'll go first.",
  "I thought you were reaching for my hand.",
  "Meet me by the water tomorrow?",
  "The boat's caught on something...",
  "Janella"
 ],
 "jhanell": [
  "name",
  "I heard you. I liked hearing you say it.",
  "Stay with my voice. Let the rest go by.",
  "I let the thread go slack for you.",
  "I'll remember how you said your name.",
  "I can't quite finish the song.",
  "Jhanell"
 ],
 "james": [
  "laugh",
  "My copy laughed first. Contractually obliged.",
  "Hey. Look at the real me. Right here.",
  "That one was the real me.",
  "Keep the bookmark. He's terrible at goodbyes.",
  "I never got to the last page.",
  "James"
 ],
 "stanly": [
  "compliment",
  "Could you say that again toward the cheap seats?",
  "House lights up. I need to see their face.",
  "I came down here because I trusted you.",
  "Could you wait by the little door?",
  "I can see the front row now.",
  "Stanly"
 ],
 "renz": [
  "challenge",
  "Best of three. Unless I lose. Then five.",
  "Time out. I know what a bad landing looks like.",
  "I thought we'd shaken on it.",
  "Walk a lap with me? You set the pace.",
  "Did anybody see how far I got?",
  "Renz"
 ],
 "lance": [
  "help",
  "A second Lance would help. He could do paperwork.",
  "Lean here. I've got room on this shoulder.",
  "You waited until I put it down.",
  "I'll take Tuesday off. I mean it.",
  "Stay clear of the left brace.",
  "Lance"
 ],
 "yael": [
  "bedtime_story",
  "Skip to the part where everybody lies down.",
  "You look awful. Here. Good side of the pillow.",
  "I closed my eyes for one second.",
  "Wake me when you get home. Just so I know.",
  "Leave the little light on.",
  "Yael"
 ],
 "yhuan": [
  "listen",
  "I tapped twice. You heard both?",
  "My hand's free. You can hold it.",
  "I thought that was you reaching back.",
  "Can I be the one who waves first?",
  "I was going to wave.",
  "Yhuan"
 ],
 "jherome": [
  "ask_why",
  "I've rewritten that answer so many times.",
  "The ink is shaking. That's my hand.",
  "I should have known better than to write in ink.",
  "I want to hear how you tell it.",
  "Leave the next page loose.",
  "Jherome"
 ],
 "nim": [
  "remember",
  "He used to save the good bit of a story for me.",
  "I know that look. Please don't be brave for me.",
  "I thought you were letting me step aside.",
  "May I learn your names all over again?",
  "",
  "Nim"
 ],
 "vital_pacifist": [
  "remember_your_life",
  "Was that your laugh? Can I hear it again?",
  "Stay with me. One breath each.",
  "",
  "Save me a seat. Anywhere near you.",
  "",
  "Vital"
 ],
 "vital_neutral": [
  "share_memory",
  "You got to be there. I'm glad somebody did.",
  "I can feel that too. I'm scared too.",
  "",
  "",
  "",
  "Vital"
 ],
 "vital_genocide": [
  "remember",
  "I remember the spaces where they stood.",
  "You're still breathing. Listen to it.",
  "",
  "",
  "I wanted a morning.",
  "Vital"
 ]
}
var _ve09_seen := {}
var _ve09_pages: Array[String] = []
var _ve09_index := -1
var _ve09_until := 0.0

func _ve09_reset() -> void:
	_ve09_pages.clear()
	_ve09_index = -1
	_ve09_until = 0.0

func _ve09_memory(who: String, fallback: String) -> String:
	match who:
		"leynard":
			if StoryManager.get_global("ve07_will_mind","") == "b": return "The lamp filed a complaint. In Morse code."
			if StoryManager.get_global("ve07_will_mind","") == "a": return "I saw both signatures on that repair slip."
			if StoryManager.get_global("ve03_pella","") == "a": return "Pella sent me a bun. Why was it wearing a shoe?"
			if StoryManager.get_global("ve03_pella","") == "b": return "Pella moved her stool. Says you showed her the hills."
			if StoryManager.get_global("leynard_food_shared",false): return "I liked it better when we were sharing lunch."
		"wilson":
			if StoryManager.get_global("leynard_boss_outcome","") == "killed": return "I keep leaving gaps for Leynard to interrupt."
		"emman":
			if StoryManager.get_global("emman_squeak_heard",false): return "That squeak has requested a solo."
		"jhanell":
			if StoryManager.get_global("janella_boss_outcome","") == "killed": return "Say hers too. Please. Janella."
		"stanly":
			if StoryManager.get_global("ve04_seen_leynard",false) and StoryManager.get_global("leynard_boss_outcome","") != "killed": return "Even Leynard would take an encore for that."
			if StoryManager.get_global("ve03_james","") == "a": return "James tried to get in with a library card."
		"renz":
			if StoryManager.get_global("ve03_stanly","") == "a": return "No clapping early. Stanly warned me."
		"lance":
			if StoryManager.get_global("ve03_renz","") == "a": return "Renz told me you tied him at sitting down."
		"yhuan":
			if StoryManager.get_global("ve03_yael","") == "b": return "You kept watch for him. Could you stay here too?"
		"vital_pacifist":
			if StoryManager.get_global("ve07_tomorrow",false): return "I keep thinking about breakfast. Is that silly?"
	return fallback

func _ve09_reply(kind: String) -> String:
	for m in model.members:
		if m.health <= 0: continue
		var key := String(m.character_id).to_lower()
		var replies := {
			"will":["I'll go first. Slowly.","I saw them lower their guard."],
			"heart":["Take your time. We're still here.","I saw them reach for us."],
			"mind":["We can put our hands down too.","We had another way."],
			"spark":["Okay. Do we shake hands? Is there a form?","I thought we were done."]
		}
		if replies.has(key):
			return key.capitalize()+": "+String(replies[key][["peace","hurt"].find(kind)])
	return ""

func _ve09_show(line: String) -> void:
	if not line.is_empty(): _ve09_pages.append(line)

func _ve09_seconds(line: String) -> float:
	return clampf(0.65 + line.length() * 0.043, 1.65, 3.5)

func _ve09_text() -> String:
	if _ve09_index < 0 or _ve09_index >= _ve09_pages.size(): return ""
	return _ve09_pages[_ve09_index]

func _ve09_tick() -> bool:
	if _ve09_pages.is_empty() or _elapsed < _ve09_until: return false
	_ve09_index += 1
	if _ve09_index == _ve09_pages.size():
		_ve09_reset()
		if model.phase != BattleModel.Phase.DEATH: return false
		_elapsed = 0.0
	else:
		_ve09_until = _elapsed + _ve09_seconds(_ve09_text())
	_publish()
	return true

func _ve09_death() -> void:
	var row: Array = VE09_VOICES.get(String(enemy.enemy_id),[])
	if row.is_empty() or row[5] == "": return
	_ve09_show(String(row[6])+": "+String(row[5]))
	_ve09_index = 0
	_ve09_until = _ve09_seconds(_ve09_text())

func _ve09_after(offered: bool, serial: int) -> void:
	var who := String(enemy.enemy_id)
	var row: Array = VE09_VOICES.get(who,[])
	if row.is_empty() or model.enemy_health <= 0 or not model.alive(): return
	var prefix := String(row[6])+": "
	var struck := model.enemy_hit_serial > serial
	var urgent := false
	for m in model.members:
		if m.health > 0 and m.health * 4 <= m.max_health: urgent = true
	if model.enemy_friendly and row[4] != "":
		if _ve09_seen.has("hurt") or (offered and struck):
			_ve09_show(prefix+String(VE09_REPAIR.get(who,"Give me a moment.")))
		_ve09_show(prefix+String(row[4]))
		if not struck and not _ve09_seen.has("hurt") and who != "vital_pacifist": _ve09_show(_ve09_reply("peace"))
	elif offered and struck and row[3] != "" and not _ve09_seen.has("hurt"):
		_ve09_seen["hurt"] = true
		_ve09_show(prefix+String(row[3]))
		_ve09_show(_ve09_reply("hurt"))
	elif urgent and not _ve09_seen.has("low"):
		_ve09_seen["low"] = true
		_ve09_show(prefix+String(row[2]))
	elif not struck and not _ve09_seen.has("hurt") and not _ve09_seen.has("act") and model.ve09_accepted.has(String(row[0])):
		_ve09_seen["act"] = true
		_ve09_show(prefix+_ve09_memory(who,String(row[1])))
	elif not offered and not _mercy_act().is_empty() and not _ve09_seen.has("offer"):
		_ve09_seen["offer"] = true
		_ve09_show(String(row[6])+" hesitates. You have time to choose MERCY.")
	if not _ve09_pages.is_empty():
		_ve09_until = maxf(_ve09_base_duration(),clampf(0.4 + " ".join(model.log).length()*0.03,1.3,4.5))

func _ve09_opening() -> void:
	if _ve09_seen.has("offer") or model.enemy_friendly or model.enemy_health <= 0 or not model.alive(): return
	if _mercy_act().is_empty(): return
	var pose: String = VE09_POSES.get(String(enemy.enemy_id),"")
	if pose.is_empty(): return
	_ve09_seen["offer"] = true
	_ve09_show(pose+" MERCY is open.")
	_ve09_index = 0
	_ve09_until = _ve09_seconds(_ve09_text())

const VE09_POSES = {
	"leynard":"Leynard takes one paw off the rail.",
	"wilson":"Wilson turns the console toward you.",
	"rjay":"Rjay lets the switch spring back.",
	"emman":"Eight hands wait for your cue.",
	"janella":"Janella opens her palm.",
	"jhanell":"Jhanell leaves the knot untied.",
	"james":"Even the copies stand still.",
	"stanly":"Stanly steps out of the spotlight.",
	"renz":"Renz breaks his stance first.",
	"lance":"The point of the lance touches stone.",
	"yael":"One eye opens. Just checking.",
	"yhuan":"Yhuan reaches out on his own.",
	"jherome":"The quill stops above your name.",
	"nim":"Nim steps out of your way."
}

const VE09_REPAIR = {
	"leynard":"Give me a minute to unclench my paws.",
	"wilson":"I'm leaving the safety on. You understand.",
	"rjay":"Say it again. I need to hear it twice.",
	"emman":"Give me a count of four. I'll come in after you.",
	"janella":"Let's walk back on opposite banks for a bit.",
	"jhanell":"I can listen from here.",
	"james":"The copy's going first this time.",
	"stanly":"I'll stay up here. I can hear you fine.",
	"renz":"I want to shake on it again.",
	"lance":"I'm keeping both hands on this until I'm sure.",
	"yael":"I'll keep one eye open. For a while.",
	"yhuan":"Let me reach first this time.",
	"jherome":"I won't cross out what just happened.",
	"nim":"Let me be afraid for a moment."
}

func _mercy_act() -> StringName:
	if enemy==null: return &""
	for act in enemy.act_options:
		if act!=null and act.makes_friendly and model.is_act_available(act): return act.act_id
	return &""
func _has_gamble() -> bool:
	for member in model.members:
		if member.gamble.has("symbols"): return true
	return false
func submit_gamble_spin() -> void:
	if not is_active(): return
	if multiplayer.is_server(): _accept_gamble(1,battle_id,model.turn,true)
	else: _gamble_request.rpc_id(1,int(view.battle_id),int(view.turn),true)
func cancel_gamble_ready() -> void:
	if not is_active(): return
	if multiplayer.is_server(): _accept_gamble(1,battle_id,model.turn,false)
	else: _gamble_request.rpc_id(1,int(view.battle_id),int(view.turn),false)
@rpc("any_peer","call_remote","reliable")
func _gamble_request(id: int, turn: int, spin: bool) -> void:
	if multiplayer.is_server(): _accept_gamble(multiplayer.get_remote_sender_id(),id,turn,spin)
func _accept_gamble(peer: int, id: int, turn: int, spin: bool) -> void:
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_active() or model.phase!=BattleModel.Phase.COMMAND_SELECTION or id!=battle_id or turn!=model.turn: return
	if not world.offline_mode and not NetworkManager.is_peer_world_loaded(peer): return
	var member:=model.member_for_peer(peer)
	if member==null or member.health<=0 or member.command!=BattleModel.Command.GAMBLE or member.gamble.has("symbols"): return
	if not spin:
		member.command=-1
		member.gamble.clear()
	else:
		member.gamble=BattleModel.GAMBLE.roll(BattleModel.GAMBLE.seed_for(battle_id,model.turn,member.slot) ^ _gamble_salt,member)
		member.gamble["started_at"]=_elapsed
		member.gamble["elapsed"]=0.0
		member.gamble["duration"]=BattleModel.GAMBLE.CONFIG.spin_seconds
		member.gamble["presentation_done"]=false
	_publish()
func _tick_gamble() -> bool:
	var changed:=false
	for member in model.members:
		if member.command!=BattleModel.Command.GAMBLE or not member.gamble.has("symbols") or member.gamble.get("presentation_done",false): continue
		member.gamble["elapsed"]=maxf(0,_elapsed-float(member.gamble.started_at))
		if float(member.gamble.elapsed)>=float(member.gamble.duration):
			member.gamble.presentation_done=true
			changed=true
	if model.commands_ready():
		_resolve()
		return true
	if changed: _publish()
	return false
