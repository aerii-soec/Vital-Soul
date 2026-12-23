class_name CutsceneDirector
extends Node
## Small host-led sequence runner. Presentation events are sent once, never each frame.
var active := false
var checkpoint_guard := false
var _serial := 0
var _received_serial := -1
var _waiting_serial := -1
var _event_index := 0
var _received_event_index := -1
var _pending_events: Array[Dictionary] = []
var _ticket := 0
var _epoch := -1
var _camera_origin := Vector2(320, 180)
var _tweens: Dictionary = {}
var _motions: Dictionary = {}
var _origins: Dictionary = {}
var _party_origin: Dictionary = {}
var _effects: Dictionary = {}
var _quiet := false
var _black := false
var _epilogue: Dictionary = {}
var _release_frame := -1
var _release_gate := false
@onready var world: Node = get_parent()

func _ready() -> void:
	set_process(false)
	add_to_group("world_sequence_input")
	NetworkManager.peer_world_ready.connect(_peer_ready)
	_bind.call_deferred()

func _bind() -> void:
	if not is_inside_tree(): return
	world.transitions.transition_started.connect(_transition_started)

func _transition_started(_id: int) -> void:
	if blocks_checkpoint(): abort()
	_kill_tweens()
	_origins.clear()
	_party_origin.clear()
	_effects.clear()
	_epoch = -1

func blocks_checkpoint() -> bool:
	return active or checkpoint_guard

func blocks_input() -> bool:
	if blocks_checkpoint() or Engine.get_physics_frames() <= _release_frame: return true
	if _release_gate:
		for action in ["move_up", "move_down", "move_left", "move_right", "interact", "action"]:
			if Input.is_action_pressed(action): return true
		_release_gate = false
	return false

func _valid(ticket: int) -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(world) and is_instance_valid(world.current_room) and world.room_epoch == _epoch and ticket == _ticket and not NetworkManager.is_disconnecting

func reserve_checkpoint() -> bool:
	if not is_inside_tree() or not multiplayer.is_server() or active or not is_instance_valid(world.current_room): return false
	_epoch = world.room_epoch
	_origins.clear()
	_party_origin = world.player_arrivals()
	_camera_origin = world.current_room.get_node("Camera2D").position
	checkpoint_guard = true
	_publish()
	return true

func run(steps: Array[Dictionary]) -> bool:
	if not is_inside_tree() or not multiplayer.is_server() or active or not is_instance_valid(world.current_room): return false
	if world.transitions.busy or SaveManager.is_loading_campaign(): return false
	_ticket += 1
	var ticket := _ticket
	_epoch = world.room_epoch
	active = true
	checkpoint_guard = true
	_origins.clear()
	_party_origin = world.player_arrivals()
	_camera_origin = world.current_room.get_node("Camera2D").position
	_effects.clear()
	_publish()
	# Stage the opening under black, then reveal before dialogue or visible action.
	if not await _entry_fade(true,ticket): return false
	var entry_hidden := true
	for step in steps:
		if not _valid(ticket): return false
		var kind := String(step.get("kind", ""))
		if entry_hidden:
			if kind == "fade":
				entry_hidden = false # Explicit authored fades take over presentation.
			elif kind not in ["quiet", "party", "camera", "effect", "face", "flags"]:
				if not await _entry_fade(false,ticket): return false
				entry_hidden = false
		var ok := true
		match kind:
			"wait": ok = await pause(float(step.get("seconds", 0.5)), ticket)
			"move": ok = await move_actor(String(step.actor), String(step.marker), float(step.get("seconds", 0.8)), ticket)
			"face":
				_send_event("face", {"actor": step.actor, "direction": step.direction})
			"party":
				var positions := {}
				var index := 0
				for player in world.players.get_children():
					if player.is_queued_for_deletion() or player.peer_id not in world.loaded_peer_ids(): continue
					var marker := world.current_room.get_node_or_null("CinematicMarkers/Party%d" % index) as Marker2D
					if marker == null: ok = false; break
					positions[str(player.peer_id)] = {"position": marker.global_position, "facing": Vector2.UP}
					index += 1
				if ok:
					world.apply_arrivals(positions)
					_send_event("party", {"arrivals": positions})
			"camera": _send_event("camera", {"position": step.position})
			"effect":
				_effects[String(step.actor)] = int(step.get("level", 1))
				_send_event("effect", {"actor": step.actor, "level": step.get("level", 1)})
			"quiet": _send_event("quiet", {"enabled": bool(step.get("enabled", true))})
			"epilogue": _send_event("epilogue", step.get("beat", {}))
			"dialogue": ok = await say(String(step.file), ticket)
			"choice":
				ok = ChoiceManager.start_majority(String(step.id), String(step.prompt), step.options, String(step.key))
				while ok and ChoiceManager.is_choice_active():
					ok = await pause(0.05, ticket)
			"flags": ok = StoryManager.update_variables(step.values)
			"fade":
				_send_event("fade", {"out": bool(step.get("out", true))})
				ok = await pause(0.25, ticket)
			_:
				push_error("Unknown cutscene step: " + String(step.get("kind", "")))
				ok = false
		if not ok:
			if _valid(ticket): abort()
			return false
	if entry_hidden and not await _entry_fade(false,ticket): return false
	return _valid(ticket)

func _entry_fade(out: bool, ticket: int) -> bool:
	_send_event("fade", {"out": out})
	return await pause(maxf(0.01,float(world.transitions.fade.duration)) + 0.03,ticket)

func pause(seconds: float, ticket: int) -> bool:
	await get_tree().create_timer(maxf(0.01, seconds), false).timeout
	return _valid(ticket)

func say(file: String, ticket: int) -> bool:
	var definition := DialogueDefinition.from_file(file)
	if not definition.error.is_empty() or not DialogueManager.start_shared(file, 1): return false
	while _valid(ticket) and DialogueManager.shared_view.get("active", false):
		if not await pause(0.05, ticket): return false
	return _valid(ticket)

func move_actor(path: String, marker_path: String, seconds: float, ticket: int) -> bool:
	var actor := world.current_room.get_node_or_null(path) as Node2D
	var marker := world.current_room.get_node_or_null(marker_path) as Marker2D
	if actor == null or marker == null: return false
	if not _origins.has(path): _origins[path] = actor.position
	_motions[path] = {"start": actor.position, "target": actor.get_parent().to_local(marker.global_position), "duration": seconds, "started": Time.get_ticks_msec()}
	_send_event("move", {"actor": path, "start": actor.position, "target": _motions[path].target, "seconds": seconds})
	if not await pause(seconds, ticket): return false
	_motions.erase(path)
	_send_event("face", {"actor": path, "direction": Vector2.DOWN})
	return true

func finish(keep_checkpoint: bool = false) -> void:
	if not is_inside_tree(): return
	_ticket += 1
	active = false
	checkpoint_guard = keep_checkpoint
	if not keep_checkpoint and multiplayer!=null and multiplayer.is_server():
		for path in _effects: _send_event("effect", {"actor":path,"level":0})
		_effects.clear()
	_kill_tweens()
	_send_event("camera", {"position": _camera_origin})
	_send_event("quiet", {"enabled": false})
	_send_event("fade", {"out": false})
	_publish()

func abort() -> void:
	if not is_inside_tree(): return
	var was_locked := active or checkpoint_guard
	_ticket += 1
	_kill_tweens()
	if was_locked and multiplayer.is_server() and is_instance_valid(world.current_room) and world.room_epoch == _epoch:
		for path in _origins:
			var actor := world.current_room.get_node_or_null(String(path)) as Node2D
			if actor != null:
				actor.position = _origins[path]
				_send_event("face", {"actor": path, "direction": Vector2.DOWN})
		world.apply_arrivals(_party_origin)
		_send_event("camera", {"position": _camera_origin})
		for path in _effects: _send_event("effect", {"actor": path, "level": 0})
	active = false
	checkpoint_guard = false
	_effects.clear()
	_quiet = false
	_black = false
	if multiplayer.is_server(): _publish()
	AudioManager.set_cinematic_quiet(false)
	world.transitions.fade.release()
	_refresh_input()

func _snapshot() -> Dictionary:
	var actors := {}
	if is_instance_valid(world.current_room):
		for path in _origins:
			var actor := world.current_room.get_node_or_null(String(path)) as Node2D
			if actor != null: actors[path] = actor.position
	var motions := {}
	for path in _motions:
		var motion: Dictionary = _motions[path].duplicate()
		motion["seconds"] = maxf(0, float(motion.duration) - (Time.get_ticks_msec() - int(motion.started)) / 1000.0)
		motions[path] = motion
	return {"epoch": _epoch, "event_index": _event_index, "quiet": _quiet, "black": _black, "active": active, "guard": checkpoint_guard, "actors": actors, "motions": motions, "effects": _effects.duplicate(),
		"epilogue": _epilogue.duplicate(true),
		"camera": world.current_room.get_node("Camera2D").position if is_instance_valid(world.current_room) else _camera_origin,
		"arrivals": world.player_arrivals() if active else {}}

func _publish() -> void:
	_serial += 1
	_receive(_serial, _snapshot())
	if not world.offline_mode and not NetworkManager.is_disconnecting:
		for peer in world.loaded_peer_ids():
			if peer != 1: _receive.rpc_id(peer, _serial, _snapshot())

func _peer_ready(peer: int) -> void:
	if not is_inside_tree() or not multiplayer.is_server() or peer == 1 or _epoch < 0 or not blocks_checkpoint(): return
	_receive.rpc_id(peer, _serial, _snapshot())

@rpc("authority", "call_remote", "reliable")
func _receive(serial: int, state: Dictionary) -> void:
	if serial < _received_serial: return
	_received_serial = serial
	active = bool(state.active)
	checkpoint_guard = bool(state.guard)
	_refresh_input() # Lock immediately, even while the matching RoomSpawner payload loads.
	if multiplayer.is_server(): return
	_waiting_serial = serial
	if not active and not checkpoint_guard and world.room_epoch > int(state.epoch):
		_waiting_serial = -1
		_pending_events.clear()
		return
	var deadline := Time.get_ticks_msec() + 8000
	while is_inside_tree() and serial == _received_serial and (not is_instance_valid(world.current_room) or world.room_epoch != int(state.epoch)):
		if Time.get_ticks_msec() > deadline:
			if _waiting_serial == serial:
				_waiting_serial = -1
				_pending_events.clear()
				if NetworkManager.is_session_active() and not NetworkManager.is_disconnecting: _request_snapshot.rpc_id(1)
			return
		await get_tree().process_frame
	if not is_inside_tree() or serial != _received_serial: return
	_epoch = int(state.epoch)
	_received_event_index = int(state.event_index)
	_kill_tweens()
	for path in state.actors:
		var actor := world.current_room.get_node_or_null(String(path)) as Node2D
		if actor != null: actor.position = state.actors[path]
	for path in state.motions:
		var actor := world.current_room.get_node_or_null(String(path)) as Node2D
		if actor != null:
			_present("move", {"actor": path, "start": actor.position, "target": state.motions[path].target, "seconds": state.motions[path].seconds})
	_present("epilogue", state.get("epilogue", {}))
	_present("camera", {"position": state.camera})
	_present("quiet", {"enabled": bool(state.quiet)})
	if state.black or active: _present("fade", {"out": bool(state.black)})
	for path in state.effects: _present("effect", {"actor": path, "level": state.effects[path]})
	if not state.arrivals.is_empty(): world.apply_arrivals(state.arrivals)
	if not active:
		AudioManager.set_cinematic_quiet(false)
		world.transitions.fade.release()
	_waiting_serial = -1
	var pending := _pending_events.duplicate()
	_pending_events.clear()
	for event in pending:
		if int(event.serial) >= _received_serial and int(event.epoch) == world.room_epoch and int(event.index) > _received_event_index:
			_received_event_index = int(event.index)
			_present(String(event.kind), event.values)

@rpc("any_peer", "call_remote", "reliable")
func _request_snapshot() -> void:
	if not is_inside_tree() or not multiplayer.is_server() or NetworkManager.is_disconnecting: return
	var sender := multiplayer.get_remote_sender_id()
	if sender in world.loaded_peer_ids(): _peer_ready(sender)

func _send_event(kind: String, values: Dictionary) -> void:
	_event_index += 1
	_present(kind, values)
	if not world.offline_mode and not NetworkManager.is_disconnecting:
		for peer in world.loaded_peer_ids():
			if peer != 1: _event.rpc_id(peer, _serial, _event_index, _epoch, kind, values)

@rpc("authority", "call_remote", "reliable")
func _event(serial: int, index: int, epoch: int, kind: String, values: Dictionary) -> void:
	if serial < _received_serial or index <= _received_event_index: return
	if _waiting_serial >= 0:
		_pending_events.append({"serial": serial, "index": index, "epoch": epoch, "kind": kind, "values": values})
		return
	if world.room_epoch > epoch: return
	var deadline := Time.get_ticks_msec() + 8000
	while is_inside_tree() and serial >= _received_serial and (not is_instance_valid(world.current_room) or world.room_epoch != epoch):
		if Time.get_ticks_msec() > deadline: return
		await get_tree().process_frame
	if not is_inside_tree() or serial < _received_serial or index <= _received_event_index or not is_instance_valid(world.current_room) or world.room_epoch != epoch: return
	_received_event_index = index
	_present(kind, values)

func _present(kind: String, values: Dictionary) -> void:
	if not is_inside_tree() or not is_instance_valid(world.current_room): return
	var path := String(values.get("actor", ""))
	var actor: Node2D = world.current_room.get_node_or_null(path) as Node2D if not path.is_empty() else null
	match kind:
		"epilogue":
			_epilogue = values.duplicate(true)
			get_tree().call_group("campaign_ending", "present_beat", _epilogue)
		"move":
			if actor == null: return
			if _tweens.has(actor): _tweens[actor].kill()
			actor.position = values.start
			_face(actor, (values.target - values.start).normalized(), true)
			var tween := create_tween()
			tween.tween_property(actor, "position", values.target, maxf(0.01, float(values.seconds)))
			_tweens[actor] = tween
		"face":
			if actor != null: _face(actor, values.direction, false)
		"party": world.apply_arrivals(values.arrivals)
		"camera": world.current_room.get_node("Camera2D").position = Vector2(values.position).round()
		"quiet":
			_quiet = bool(values.enabled)
			AudioManager.set_cinematic_quiet(_quiet)
		"fade":
			_black = bool(values.out)
			if values.out: world.transitions.fade.fade_out()
			else: world.transitions.fade.fade_in()
		"effect":
			if actor != null and actor.has_method("pulse"): actor.pulse(int(values.level))
			elif actor != null and actor.has_method("flash") and int(values.level) > 0: actor.flash()

func _face(actor: Node2D, direction: Vector2, moving: bool) -> void:
	var sprite := actor.get_node_or_null("Visual/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null: return
	var suffix := "up" if direction.y < 0 else "down"
	if absf(direction.x) > absf(direction.y): suffix = "left" if direction.x < 0 else "right"
	var animation := StringName(("walk_" if moving else "idle_") + suffix)
	if sprite.sprite_frames.has_animation(animation): sprite.play(animation)
	elif sprite.sprite_frames.has_animation(&"idle_down"): sprite.play(&"idle_down")
	if absf(direction.x) > 0.1: sprite.flip_h = direction.x < 0
	var idle := actor.get_node_or_null("IdleAnimation") as AnimationPlayer
	if idle != null:
		if moving: idle.stop()
		else: idle.play(&"idle_breathing")

func _refresh_input() -> void:
	get_tree().call_group("local_touch_controls", "release_controls")
	get_tree().call_group("local_network_input", "stop_local_input")
	get_tree().call_group("interaction_feedback", "close_message")
	if not active and not checkpoint_guard:
		_release_frame = Engine.get_physics_frames() + 2
		_release_gate = true
		set_process(true)
	get_tree().call_group("gameplay_navigation", "refresh_gameplay_controls")
	for player in world.players.get_children():
		player.get_node("InteractionIndicator").hide()

func _process(_delta: float) -> void:
	if blocks_checkpoint():
		set_process(false)
	elif not blocks_input():
		set_process(false)
		get_tree().call_group("gameplay_navigation", "refresh_gameplay_controls")

func _kill_tweens() -> void:
	for tween in _tweens.values():
		if is_instance_valid(tween): tween.kill()
	_tweens.clear()
	_motions.clear()

func _exit_tree() -> void:
	_ticket += 1
	_kill_tweens()
	AudioManager.set_cinematic_quiet(false)
