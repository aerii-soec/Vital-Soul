extends SceneTree
var failures: int = 0
var completed: Array[String] = []
func _initialize() -> void:
	call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func settle(world: Node) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while world.transitions.busy and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not world.transitions.busy, "Transition completes within deadline")
	await physics_frame
	await physics_frame
	await physics_frame
func use_exit(world: Node, exit_id: String, position: Vector2, facing: Vector2) -> void:
	var player: Node = world.players.get_node("1")
	player.position = position
	player.last_facing_direction = facing
	player._update_facing_visuals()
	await physics_frame
	await physics_frame
	world.request_interaction(StringName(exit_id))
	check(world.transitions.busy, "Validated exit starts party transition")
	await settle(world)
func run_checks() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.open_room_transition_test()
	await process_frame
	await process_frame
	await physics_frame
	await physics_frame
	var world: Node = main.get_node("World/OfflineWorld")
	world.transitions.transition_finished.connect(func(id: StringName, _entry: StringName) -> void: completed.append(String(id)))
	var player: Node = world.players.get_node("1")
	var identity: int = player.get_instance_id()
	var story: Node = root.get_node("StoryManager")
	story.set_global("chapter", 4)
	story.set_player("offline_local", "insulted_guard", true)
	check(not world.transitions.begin(&"missing", &"default") and not world.transitions.begin(&"Hall", &"missing"), "Invalid room/entry rejected without fade")
	world.current_room.get_node("Objects/Door").active = true
	world.current_room.get_node("Objects/Switch").active = true
	world.current_room.get_node("Objects/Collectible").active = true
	await use_exit(world, "north_exit", Vector2(320, 90), Vector2.UP)
	check(world.current_room.room_id == &"Hall" and world.current_entry == &"south_entry", "North exit arrives at Hall south entry")
	check(player.position == Vector2(260, 272), "Party slot offset uses named marker")
	check(player.get_instance_id() == identity and world.players.get_child_count() == 1 and world.rooms.get_child_count() == 1, "Room replacement preserves Player node without duplicates")
	check(story.get_global("chapter") == 4 and story.get_player("offline_local", "insulted_guard"), "Story state preserved")
	await use_exit(world, "north_exit", Vector2(320, 90), Vector2.UP)
	check(world.current_room.room_id == &"Lookout", "Three test rooms are connected")
	await use_exit(world, "south_exit", Vector2(320, 270), Vector2.DOWN)
	check(world.current_room.room_id == &"Hall" and world.current_entry == &"north_entry", "Reverse exit uses north entry")
	await use_exit(world, "south_exit", Vector2(320, 270), Vector2.DOWN)
	check(world.current_room.room_id == &"TestRoom", "Round trip returns to initial room")
	check(world.current_room.get_node("Objects/Door").active and world.current_room.get_node("Objects/Collectible").active, "Visited room states survive replacement")
	check(player.get_instance_id() == identity, "Player identity preserved across all room changes")
	check(not world.transitions.fade.get_node("Cover").visible and main.get_node("TouchControls").gameplay_enabled, "Fade and touch controls restored")
	# Room generation rejects delayed requests from a previous visit.
	world.request_interaction(&"north_exit", 0, 0)
	check(not world.transitions.busy, "Stale room-generation interaction rejected")
	check(world.transitions.begin(&"Hall", &"default"), "Default entry supported")
	Input.action_press("move_right")
	await settle(world)
	var arrival: Vector2 = player.position
	await create_timer(0.15).timeout
	check(player.position == arrival, "Held movement does not spill across fade")
	Input.action_release("move_right")
	await physics_frame
	await physics_frame
	check(not player.input_source.is_input_blocked(), "Input resumes after release")
	check(completed == ["Hall", "Lookout", "Hall", "TestRoom", "Hall"], "Completion signals fire once for each loaded room")
	main.return_to_menu()
	check(main.get_node("World").get_child_count() == 0, "Return during/after transitions cleans up World")
	# Let the dummy mixer release the looping track before the tree exits.
	for voice in root.get_node("AudioManager").get_children():
		if voice is AudioStreamPlayer: voice.stop()
	await process_frame
	await create_timer(0.22).timeout
	print("PASS: room exits, markers, fade, persistent Player/story, round trip and input guards" if failures == 0 else "FAIL: room transition tests")
	quit(0 if failures == 0 else 1)
