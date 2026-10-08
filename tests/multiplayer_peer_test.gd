extends SceneTree
## One real ENet participant. Controlled by the PowerShell integration runner.

var role: String = ""
var directory: String = ""
var port: int = 0
var main: Node
var manager: Node
var elapsed: float = 0.0
var exiting: bool = false
var last_start_result: bool = false
var smoothed_frames: int = 0
var _previous_body: Dictionary = {}
var _previous_visual: Dictionary = {}
var dialogue: Node
var dialogue_events: Array[String] = []
var story_write_accepted: bool = false
var transition_attempt: bool = false
var battle_attempt: bool = false
var battle_events: Array[String] = []

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--test-role="):
			role = argument.trim_prefix("--test-role=")
		elif argument.begins_with("--test-dir="):
			directory = argument.trim_prefix("--test-dir=")
		elif argument.begins_with("--test-port="):
			port = argument.trim_prefix("--test-port=").to_int()
	call_deferred("start")

func start() -> void:
	manager = root.get_node("NetworkManager")
	dialogue = root.get_node("DialogueManager")
	dialogue.event_requested.connect(func(event: String, _id: String, scope: String) -> void: dialogue_events.append(scope + ":" + event))
	main = load("res://scenes/main.tscn").instantiate()
	main.name = "Main"
	root.add_child(main)
	manager.game_started.connect(func() -> void:
		main.get_node("World/NetworkWorld/Battle/Controller").battle_finished.connect(func(_id: int, result: String) -> void: battle_events.append(result)))
	if role == "host":
		manager.host_session(port, "Host")
	else:
		manager.join_session("127.0.0.1", port, "Client " + role.trim_prefix("c"))

func _process(delta: float) -> bool:
	if main == null or exiting:
		return false
	observe_smoothing()
	elapsed += delta
	if elapsed < 0.05:
		return false
	elapsed = 0.0
	var command_path := directory.path_join(role + ".command")
	if FileAccess.file_exists(command_path):
		var command := FileAccess.get_file_as_string(command_path).strip_edges()
		DirAccess.remove_absolute(command_path)
		execute(command)
	write_snapshot()
	return false

func execute(command: String) -> void:
	var tokens := command.split(" ")
	match tokens[0]:
		"BATTLE_BEGIN":
			battle_attempt = main.get_node("World/NetworkWorld/Battle/Controller").begin()
		"BATTLE_COMMAND":
			main.get_node("World/NetworkWorld/Battle/Controller").submit_command(int(tokens[1]))
		"BATTLE_RAW":
			var battle := main.get_node("World/NetworkWorld/Battle/Controller")
			battle._command.rpc_id(1, int(tokens[1]), int(tokens[2]), int(tokens[3]))
			battle._command.rpc_id(1, int(tokens[1]), int(tokens[2]), int(tokens[3]))
		"BATTLE_HIT":
			battle_attempt = main.get_node("World/NetworkWorld/Battle/Controller").apply_hit(int(tokens[1]))
		"BATTLE_CLOSE":
			battle_attempt = main.get_node("World/NetworkWorld/Battle/Controller").close_battle()
		"BATTLE_DODGE_TIME":
			main.get_node("World/NetworkWorld/Battle/Controller").dodge_duration = float(tokens[1])
		"BATTLE_TOUCH":
			var joystick: Control = main.get_node("World/NetworkWorld/Battle").joystick
			joystick.visible = true
			var direction := Vector2(float(tokens[1]), float(tokens[2]))
			var event := InputEventScreenTouch.new()
			event.index = 55
			event.position = joystick.global_position + joystick.size * 0.5 + direction * 36
			event.pressed = not direction.is_zero_approx()
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		"FADE_DURATION":
			main.get_node("World/NetworkWorld/Transitions/RoomFade").duration = float(tokens[1])
		"TRANSITION_LOCAL":
			transition_attempt = main.get_node("World/NetworkWorld").transitions.begin(StringName(tokens[1]), StringName(tokens[2]))
		"EXIT_STALE":
			var world := main.get_node_or_null("World/NetworkWorld")
			if world != null: world.request_interaction(StringName(tokens[1]), int(tokens[2]), int(tokens[3]))
		"STORY_GLOBAL":
			story_write_accepted = root.get_node("StoryManager").set_global(tokens[1], story_value(tokens[2], tokens[3]))
		"STORY_PLAYER":
			story_write_accepted = root.get_node("StoryManager").set_player(tokens[1], tokens[2], story_value(tokens[3], tokens[4]))
		"DIALOGUE_STEP":
			dialogue.request_step(tokens[1] if tokens.size() > 1 else "")
		"DIALOGUE_CANCEL":
			dialogue.request_step("", true)
		"DIALOGUE_RAW":
			var choice := tokens[3] if tokens.size() > 3 else ""
			if role == "host":
				dialogue._apply_request(1, int(tokens[1]), int(tokens[2]), choice)
			else:
				# Two identical messages exercise versioning even if both arrive together.
				dialogue._request_step.rpc_id(1, int(tokens[1]), int(tokens[2]), choice, false)
				dialogue._request_step.rpc_id(1, int(tokens[1]), int(tokens[2]), choice, false)
		"DIALOGUE_PRIVATE":
			dialogue.start_private("res://data/dialogue/guide.json")
		"STORY_WRITE":
			story_write_accepted = dialogue.set_story_variable(tokens[1], tokens[2])
		"RAW_MOVEMENT":
			var input := main.get_node_or_null("World/NetworkWorld/Players/%d/NetworkInput" % get_multiplayer().get_unique_id())
			if input != null:
				input.submit_input.rpc_id(1, Vector2.RIGHT)
		"MOVE":
			for action in ["move_left", "move_right", "move_up", "move_down"]:
				Input.action_release(action)
			var movement := Vector2(float(tokens[1]), float(tokens[2]))
			if movement.x < 0: Input.action_press("move_left", -movement.x)
			if movement.x > 0: Input.action_press("move_right", movement.x)
			if movement.y < 0: Input.action_press("move_up", -movement.y)
			if movement.y > 0: Input.action_press("move_down", movement.y)
		"TOUCH":
			var overlay := main.get_node("TouchControls")
			overlay.debug_show_controls = true
			var direction := Vector2(float(tokens[1]), float(tokens[2]))
			var center: Vector2 = overlay.joystick.global_position + overlay.joystick.size * 0.5
			var event := InputEventScreenTouch.new()
			event.index = 10
			event.position = center + direction * 44.0
			event.pressed = not direction.is_zero_approx()
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		"PLACE":
			if role == "host":
				var target := main.get_node_or_null("World/NetworkWorld/Players/" + tokens[1]) as Node2D
				if target != null:
					target.position = Vector2(float(tokens[2]), float(tokens[3]))
		"FACE":
			if role == "host":
				var target := main.get_node_or_null("World/NetworkWorld/Players/" + tokens[1]) as PlayerController
				if target != null:
					target.last_facing_direction = Vector2(float(tokens[2]), float(tokens[3])).normalized()
					target._update_facing_visuals()
		"INTERACT_REV":
			var world := main.get_node_or_null("World/NetworkWorld")
			if world != null:
				world.request_interaction(StringName(tokens[1]), int(tokens[2]))
		"READ_SIGN":
			var target := main.get_node_or_null("World/NetworkWorld/Players/%d/Interactor" % get_multiplayer().get_unique_id())
			if target != null:
				target.try_interact()
		"CLOSE_SIGN":
			main.get_node("InteractionFeedback").close_message()
		"INTERACT":
			var world := main.get_node_or_null("World/NetworkWorld")
			if world != null:
				world.request_interaction(StringName(tokens[1]))
		"INTERACT_KEY":
			Input.action_press("interact")
			await physics_frame
			await physics_frame
			Input.action_release("interact")
		"RESET_SMOOTH":
			smoothed_frames = 0
			_previous_body.clear()
			_previous_visual.clear()
		"READY":
			manager.set_local_ready(tokens[1] == "1")
		"START":
			last_start_result = manager.start_game()
		"BACK":
			var lobby := main.get_node_or_null("Screens/Root/Lobby")
			if lobby != null:
				lobby.back_button.pressed.emit()
			else:
				main.get_node("NetworkPanel/ReturnToMenu").pressed.emit()
		"DISCONNECT":
			manager.disconnect_session()
		"JOIN":
			manager.join_session("127.0.0.1", port, "Client " + role.trim_prefix("c"))
		"HOST":
			manager.host_session(port, "Host")
		"DUPLICATE":
			var world := main.get_node_or_null("World/NetworkWorld")
			if world != null:
				world.spawn_player(1)
				for peer_id in get_multiplayer().get_peers():
					world.spawn_player(peer_id)
		"SPOOF":
			var target := main.get_node_or_null("World/NetworkWorld/Players/1/NetworkInput")
			if target != null:
				target.submit_input.rpc_id(1, Vector2.UP)
		"STALE":
			var target := main.get_node_or_null("World/NetworkWorld/Players/%d/NetworkInput" % get_multiplayer().get_unique_id())
			if target != null:
				target.set_physics_process(false)
		"RESUME":
			var target := main.get_node_or_null("World/NetworkWorld/Players/%d/NetworkInput" % get_multiplayer().get_unique_id())
			if target != null:
				target.set_physics_process(true)
		"QUIT":
			exiting = true
			manager.disconnect_session()
			await create_timer(0.25).timeout
			quit()

func write_snapshot() -> void:
	var roster: Dictionary = {}
	var container := main.get_node_or_null("World/NetworkWorld/Players")
	if container != null:
		for player in container.get_children():
			roster[str(player.peer_id)] = {
				"instance_id": player.get_instance_id(),
				"position": [player.position.x, player.position.y],
				"facing": [player.last_facing_direction.x, player.last_facing_direction.y],
				"moving": player.movement_state,
				"authority": player.get_multiplayer_authority(),
				"input_authority": player.get_node("NetworkInput").get_multiplayer_authority(),
				"sync_authority": player.get_node("StateSynchronizer").get_multiplayer_authority(),
				"animation": String(player.animated_sprite.animation),
			"name": player.display_name,
			"rendered_position": [player.get_node("RemoteSmoothing").get_render_position().x, player.get_node("RemoteSmoothing").get_render_position().y],
			"indicator_visible": player.get_node("InteractionIndicator").visible,
			"target_id": String(player.get_node("Interactor").current_target.interaction_id) if is_instance_valid(player.get_node("Interactor").current_target) else ""
			}
	var lobby_roster: Dictionary = {}
	for record in manager.players:
		lobby_roster[str(record.peer_id)] = {
			"name": record.display_name, "ready": record.is_ready,
			"host": record.is_host, "registered": record.is_registered, "slot": record.slot
		}
	var lobby_rows: Array = []
	var lobby := main.get_node_or_null("Screens/Root/Lobby")
	if lobby != null:
		for row in lobby.rows.get_children():
			lobby_rows.append({"name": row.get_node("Name").text,
				"ready": row.get_node("Ready").text, "host": row.get_node("Host").text})
	var world_state: Dictionary = {}
	var world := main.get_node_or_null("World/NetworkWorld")
	if world != null and is_instance_valid(world.current_room):
		var room: Node = world.current_room
		world_state = {"room_id": String(room.room_id), "entry": String(world.current_entry), "epoch": world.room_epoch,
			"busy": world.transitions.busy, "phase": world.transitions.phase,
			"fade_visible": world.transitions.fade.get_node("Cover").visible,
			"room_authority": room.get_multiplayer_authority(), "room_count": world.rooms.get_child_count()}
		if room.has_node("Objects/Door"):
			world_state.merge({
			"door_open": room.get_node("Objects/Door").active,
			"switch_active": room.get_node("Objects/Switch").active,
			"collected": room.get_node("Objects/Collectible").active,
			"door_collision_disabled": room.get_node("Objects/Door/Blocker/CollisionShape2D").disabled,
			"collectible_visible": room.get_node("Objects/Collectible").visible,
			"room_authority": room.get_multiplayer_authority(),
			"room_count": world.rooms.get_child_count(),
		"door_revision": room.get_node("Objects/Door").revision,
		"switch_revision": room.get_node("Objects/Switch").revision,
		"pickup_revision": room.get_node("Objects/Collectible").revision
		})
	var snapshot := {
		"battle": battle_snapshot(world), "battle_attempt": battle_attempt, "battle_events": battle_events,
		"transition_attempt": transition_attempt,
		"campaign": root.get_node("StoryManager").snapshot(),
		"story_player_id": manager.get_story_player_id(get_multiplayer().get_unique_id()),
		"dialogue": dialogue.current_view(), "story": dialogue.story_variables,
		"private_story": dialogue.private_variables, "dialogue_events": dialogue_events,
		"dialogue_visible": main.get_node("DialogueBox/Root").visible,
		"story_write_accepted": story_write_accepted,
		"state": manager.state,
		"status": manager.status,
		"local_id": get_multiplayer().get_unique_id(),
		"players": roster,
		"world_children": main.get_node("World").get_child_count(),
		"offline_player": main.has_node("World/TestRoom/Player"),
		"in_menu": main.has_node("Screens/Root/MainMenu"),
		"in_lobby": lobby != null,
		"lobby": lobby_roster, "lobby_rows": lobby_rows,
		"can_start": manager.can_start_game(), "last_start_result": last_start_result,
		"game_started": manager.match_started, "simulation_started": manager.simulation_started,
		"world": world_state, "smoothed_frames": smoothed_frames,
		"sign_open": main.get_node("InteractionFeedback").panel.visible
	}
	var file := FileAccess.open(directory.path_join(role + ".json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(snapshot))

func battle_snapshot(world: Node) -> Dictionary:
	if world == null: return {"active": false}
	var controller: Node = world.battle.controller
	var state: Dictionary = controller.view.duplicate(true)
	if state.has("members"):
		for member in state.members:
			var point: Vector2 = member.position
			member.position = [point.x, point.y]
	var positions: Dictionary = {}
	for id in controller.soul_frame.get("positions", {}):
		var point: Vector2 = controller.soul_frame.positions[id]
		positions[id] = [point.x, point.y]
	state["positions"] = positions
	state["visible"] = world.battle.get_node("Screen").visible
	return state

func story_value(kind: String, value: String) -> Variant:
	match kind:
		"bool": return value == "true"
		"int": return value.to_int()
	return value
func observe_smoothing() -> void:
	if role == "host":
		return
	var container := main.get_node_or_null("World/NetworkWorld/Players")
	if container == null:
		return
	for player in container.get_children():
		var id: int = player.peer_id
		var body: Vector2 = player.position
		var visual: Vector2 = player.get_node("RemoteSmoothing").get_render_position()
		if _previous_body.has(id) and body.distance_to(_previous_body[id]) < 0.01 and visual.distance_to(_previous_visual[id]) > 0.05:
			smoothed_frames += 1
		_previous_body[id] = body
		_previous_visual[id] = visual

