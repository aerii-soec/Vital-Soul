extends Node
## Host owns shared graph/variables. Clients send only versioned UI intent.
signal presentation_changed(view: Dictionary)
signal dialogue_finished(dialogue_id: String, scope: String, cancelled: bool)
signal event_requested(event_name: String, dialogue_id: String, scope: String)
signal story_variables_changed

var story_variables: Dictionary:
	get: return StoryManager.get_globals()
var private_variables: Dictionary = {}
var shared_view: Dictionary = {"active": false}
var _shared: DialogueSession
var _private: DialogueSession
var _next_session: int = 0
var _serial: int = 0
var _received_serial: int = -1
var _last_step_ms: int = -1000
var _block_until_frame: int = -1
var _wait_for_release: bool = false
var _committing_story: bool = false

func _ready() -> void:
	NetworkManager.session_ended.connect(func(_reason: String) -> void: reset())
	NetworkManager.session_started.connect(reset)
	NetworkManager.peer_world_ready.connect(_on_world_ready)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	StoryManager.state_changed.connect(_on_story_changed)

func is_host() -> bool:
	return not NetworkManager.is_session_active() or multiplayer.is_server()

func party_size() -> int:
	return maxi(1, NetworkManager.get_loaded_peers().size()) if NetworkManager.is_session_active() else 1

# Dialogue-only presence. A remote profile cannot supply an absent speaker.
func _shared_context() -> Dictionary:
	var context: Dictionary = StoryManager.dialogue_context(_shared.story_player_id)
	for identity in ["will", "mind", "heart", "spark"]:
		context["global.present_" + identity] = false
	if NetworkManager.is_session_active():
		for peer in NetworkManager.get_loaded_peers():
			var record := NetworkManager.get_player(peer)
			if record != null:
				context["global.present_" + String(record.character_id)] = true
	else:
		context["global.present_" + SaveManager.get_selected_character()] = true
	return context

func current_view() -> Dictionary:
	if shared_view.get("active", false):
		var view := shared_view.duplicate(true)
		view["scope"] = "shared"
		view["can_control"] = int(view.driver_peer) == multiplayer.get_unique_id()
		return view
	if _private != null:
		var view := _private.snapshot()
		view["scope"] = "private"
		view["can_control"] = true
		return view
	return {"active": false}

func start_shared(path: String, driver_peer: int = 1) -> bool:
	return _start_shared(path,driver_peer,null)
func start_battle_intro(path: String, battle: Node) -> bool:
	if not is_host() or battle == null or not battle.is_in_group("battle_input") or not battle.is_active(): return false
	if battle.enemy == null or battle.enemy.enemy_id != &"jherome" or int(battle.view.phase) != BattleModel.Phase.START or BattleJherome.CORRUPTION.route(StoryManager.snapshot().get("global",{})) not in ["neutral","genocide","pacifist"]: return false
	return _start_shared(path,1,battle)
func start_battle_story(path: String, battle: Node) -> bool:
	if not is_host() or battle==null or not battle.is_in_group("battle_input") or not battle.is_active(): return false
	if BattleVital.is_enemy(battle.enemy):
		if int(battle.view.phase)!=BattleModel.Phase.EVALUATE_RESULTS or not battle._nim_story_wait: return false
		if StoryManager.get_global("campaign_route","")!=battle.model.enemy_state.get("vital_route","") or not path.begins_with("res://data/dialogue/chapter5/vital/"): return false
		return _start_shared(path,1,battle)
	if battle.enemy==null or battle.enemy.enemy_id!=&"nim" or int(battle.view.phase)!=BattleModel.Phase.EVALUATE_RESULTS: return false
	if not battle.model.final_attack_completed or not battle.model.enemy_state.get("nim_exhausted",false): return false
	if CampaignRoutes.classify(StoryManager.get_globals()).route!="neutral" or not path.begins_with("res://data/dialogue/chapter5/nim/"): return false
	return _start_shared(path,1,battle)
func _start_shared(path: String, driver_peer: int, allowed_battle: Node) -> bool:
	if ChoiceManager.is_choice_active(): return false
	for battle in get_tree().get_nodes_in_group("battle_input"):
		if battle.is_active() and battle != allowed_battle: return false
	if not is_host() or _shared != null or NetworkManager.is_disconnecting:
		return false
	if NetworkManager.is_session_active() and (not NetworkManager.simulation_started or not NetworkManager.is_peer_world_loaded(driver_peer)):
		return false
	var definition := DialogueDefinition.from_file(path)
	if not definition.error.is_empty():
		push_warning(definition.error)
		return false
	if _private != null:
		_complete_private(true)
	_next_session += 1
	_shared = DialogueSession.new()
	_shared.definition = definition
	_shared.session_id = _next_session
	_shared.driver_peer = driver_peer
	_shared.story_player_id = StoryManager.player_id_for_peer(driver_peer)
	_last_step_ms = Time.get_ticks_msec()
	_shared.enter(definition.start, _shared_context(), party_size())
	if not _commit_story_writes():
		_complete_shared(true)
		return false
	if _shared.finished:
		_complete_shared(_shared.invalid)
	else:
		_publish()
	return true

func start_private(path: String) -> bool:
	for battle in get_tree().get_nodes_in_group("battle_input"):
		if battle.is_active(): return false
	if _private != null or shared_view.get("active", false):
		return false
	var definition := DialogueDefinition.from_file(path)
	if not definition.error.is_empty():
		push_warning(definition.error)
		return false
	_next_session += 1
	_private = DialogueSession.new()
	_private.definition = definition
	_private.session_id = _next_session
	_private.enter(definition.start, private_variables, party_size())
	_last_step_ms = Time.get_ticks_msec()
	if _private.finished:
		_complete_private(_private.invalid)
	else:
		_notify()
	return true

func request_step(choice_id: String = "", cancel: bool = false) -> void:
	var view := current_view()
	if not view.get("active", false) or not view.can_control:
		return
	if view.scope == "private":
		if Time.get_ticks_msec() - _last_step_ms < 180: return
		_last_step_ms = Time.get_ticks_msec()
		if cancel:
			_complete_private(true)
		elif _private.advance(choice_id, private_variables, party_size()):
			if _private.finished: _complete_private(_private.invalid)
			else: _notify()
	elif is_host():
		_apply_request(multiplayer.get_unique_id(), view.session_id, view.revision, choice_id, cancel)
	else:
		_request_step.rpc_id(1, int(view.session_id), int(view.revision), choice_id, cancel)

@rpc("any_peer", "call_remote", "reliable")
func _request_step(session_id: int, revision: int, choice_id: String, cancel: bool) -> void:
	if multiplayer.is_server():
		_apply_request(multiplayer.get_remote_sender_id(), session_id, revision, choice_id, cancel)

func _apply_request(peer_id: int, session_id: int, revision: int, choice_id: String, cancel: bool = false) -> void:
	if not is_host() or _shared == null or NetworkManager.is_disconnecting:
		return
	if NetworkManager.is_session_active() and not NetworkManager.is_peer_world_loaded(peer_id): return
	if peer_id != _shared.driver_peer or session_id != _shared.session_id or revision != _shared.revision: return
	if Time.get_ticks_msec() - _last_step_ms < 180: return
	if cancel:
		for battle in get_tree().get_nodes_in_group("battle_input"):
			if battle.is_active() and battle.enemy != null and ((battle.enemy.enemy_id == &"jherome" and int(battle.view.phase) == BattleModel.Phase.START) or battle.enemy.enemy_id == &"nim" or BattleVital.is_enemy(battle.enemy)): return
		for sequence in get_tree().get_nodes_in_group("world_sequence_input"):
			if sequence.active: return # Story cinematics do not offer a skip/cancel route.
		_last_step_ms = Time.get_ticks_msec()
		_complete_shared(true)
	elif _shared.advance(choice_id, _shared_context(), party_size()):
		_last_step_ms = Time.get_ticks_msec()
		if not _commit_story_writes():
			_complete_shared(true)
			return
		if _shared.finished: _complete_shared(_shared.invalid)
		else: _publish()

func set_story_variable(key: String, value: Variant) -> bool:
	# Compatibility entry point. Campaign state is owned only by StoryManager.
	return StoryManager.set_global(key, value)

func _commit_story_writes() -> bool:
	_committing_story = true
	var accepted := StoryManager.apply_dialogue_writes(_shared.pending_writes, _shared.story_player_id)
	_shared.pending_writes.clear()
	_committing_story = false
	return accepted

func _on_story_changed(_revision: int) -> void:
	story_variables_changed.emit()
	if is_host() and _shared != null and not _committing_story:
		_publish()

func _complete_shared(cancelled: bool) -> void:
	var finished := _shared
	_shared = null
	_publish()
	_emit_completion(finished, "shared", cancelled)

func _complete_private(cancelled: bool) -> void:
	var finished := _private
	_private = null
	_notify()
	_emit_completion(finished, "private", cancelled)

func _emit_completion(session: DialogueSession, scope: String, cancelled: bool) -> void:
	# Named events are signals, never arbitrary script methods from JSON.
	dialogue_finished.emit(session.definition.id, scope, cancelled)
	if not cancelled:
		for event in session.definition.finish_events:
			event_requested.emit(event, session.definition.id, scope)

func _publish() -> void:
	_serial += 1
	if _shared != null: _shared.refresh_choices(_shared_context(), party_size())
	shared_view = _shared.snapshot() if _shared != null else {"active": false}
	_notify()
	if NetworkManager.is_session_active() and multiplayer.is_server() and not NetworkManager.is_disconnecting:
		for peer_id in NetworkManager.get_loaded_peers():
			if peer_id != 1:
				_receive_state.rpc_id(peer_id, _serial, shared_view)

@rpc("authority", "call_remote", "reliable")
func _receive_state(serial: int, view: Dictionary) -> void:
	if multiplayer.is_server() or serial < _received_serial: return
	_received_serial = serial
	shared_view = view.duplicate(true)
	# Shared dialogue takes precedence; a private session is cancelled, not resumed.
	if shared_view.get("active", false) and _private != null:
		_complete_private(true)
	_notify()

func _on_world_ready(peer_id: int) -> void:
	if multiplayer.is_server() and peer_id != 1:
		if _shared != null and not _shared.beat.choices.is_empty():
			_publish()
		else:
			_receive_state.rpc_id(peer_id, _serial, shared_view)

func _on_peer_left(peer_id: int) -> void:
	if not multiplayer.is_server() or _shared == null: return
	var driver_left := _shared.driver_peer == peer_id
	if driver_left:
		_shared.driver_peer = 1
		_shared.revision += 1
	if driver_left or not _shared.beat.choices.is_empty(): _publish()

func _notify() -> void:
	_block_until_frame = Engine.get_physics_frames() + 2
	_wait_for_release = true
	get_tree().call_group("local_touch_controls", "release_controls")
	presentation_changed.emit(current_view())

func blocks_player_input() -> bool:
	if shared_view.get("active", false) or _private != null or Engine.get_physics_frames() <= _block_until_frame:
		return true
	if _wait_for_release:
		for action in ["interact", "action", "cancel", "pause", "move_up", "move_down", "move_left", "move_right"]:
			if Input.is_action_pressed(action): return true
		_wait_for_release = false
	return false

func is_peer_blocked(peer_id: int) -> bool:
	# Shared lock is enforced in simulation, even if a client sends movement anyway.
	return shared_view.get("active", false) or (peer_id == multiplayer.get_unique_id() and blocks_player_input())

func reset() -> void:
	var shared := _shared
	var private := _private
	_shared = null
	_private = null
	shared_view = {"active": false}
	private_variables.clear()
	_received_serial = -1
	_notify()
	if shared != null: _emit_completion(shared, "shared", true)
	if private != null: _emit_completion(private, "private", true)
