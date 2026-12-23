extends SceneTree
var failures: int = 0
var manager: Node
var events: Array[String] = []

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func tick() -> void:
	await create_timer(0.22).timeout

func run_checks() -> void:
	manager = root.get_node("DialogueManager")
	var definition := DialogueDefinition.from_file("res://data/dialogue/guide.json")
	check(definition.error.is_empty(), "Sample graph validates")
	for count in [1, 2, 3, 4]:
		var session := DialogueSession.new()
		session.definition = definition
		var variables: Dictionary = {}
		session.enter(definition.start, variables, count)
		check(session.beat.id == ("four" if count == 4 else "three" if count == 3 else "hello"), "Player-count branch: %d" % count)
		check(session.advance("", variables, count), "Continue enters choice beat")
		check(session.choices.size() == (2 if count == 1 else 3), "Conditional choices filter by player count")
		check(not session.advance("invented", variables, count), "Forged choice rejected")
		check(session.advance("road", variables, count) and variables.get("asked_about_road", false), "Choice writes variable and branches")
		session.advance("", variables, count)
		session.advance("", variables, count)
		check(session.finished and variables.get("met_guide", false), "End node writes story variable")
		session = DialogueSession.new()
		session.definition = definition
		session.enter(definition.start, variables, count)
		check(session.beat.id == "welcome_back", "Story conditional changes repeat conversation")
	check(DialogueDefinition.matches({"all": [{"key": "player_count", "op": ">=", "value": 3}, {"not": {"key": "story.done", "op": "==", "value": true}}]}, {}, 4), "Compound conditions")
	var changing_party := DialogueSession.new()
	changing_party.definition = definition
	changing_party.enter("question", {}, 3)
	var before_revision := changing_party.revision
	changing_party.refresh_choices({}, 1)
	check(changing_party.choices.size() == 2 and changing_party.revision > before_revision, "Party changes refresh choices without repeating node writes")
	var invalid := DialogueDefinition.new()
	invalid._parse({"id": "bad", "start": "a", "nodes": [{"id": "a", "next": "missing"}]})
	check(not invalid.error.is_empty(), "Missing graph link rejected")
	var looping := DialogueDefinition.new()
	looping._parse({"id": "loop", "start": "a", "nodes": [{"id": "a", "type": "branch", "next": "a", "else": "a"}]})
	var loop_session := DialogueSession.new()
	loop_session.definition = looping
	loop_session.enter("a", {}, 1)
	check(loop_session.finished and loop_session.invalid, "Branch cycle stops without hanging")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.open_offline_test_room()
	await physics_frame
	await physics_frame
	await physics_frame
	manager.event_requested.connect(func(event: String, _id: String, scope: String) -> void: events.append(scope + ":" + event))
	var player: Node = main.get_node("World/TestRoom/Player")
	player.position = Vector2(320, 136)
	player.last_facing_direction = Vector2.UP
	player._update_facing_visuals()
	await physics_frame
	await physics_frame
	var interactor: Node = player.get_node("Interactor")
	Input.action_press("interact")
	interactor.try_interact()
	check(manager.shared_view.get("active", false), "Real NPC interaction opens shared dialogue")
	check(main.get_node("DialogueBox/Root").visible, "DialogueBox shown")
	check(not main.get_node("TouchControls").gameplay_enabled, "Gameplay touch controls hidden during dialogue")
	await tick()
	main.get_node("DialogueBox")._advance()
	check(manager.shared_view.node_id == "hello", "Held opening Interact cannot advance the first line")
	Input.action_release("interact")
	var initial: Vector2 = player.position
	Input.action_press("move_right")
	await tick()
	check(player.position == initial, "Movement blocked while reading")
	Input.action_release("move_right")
	await tick()
	# Actual tap on text advances the UI once.
	var tap := InputEventScreenTouch.new()
	tap.position = main.get_node("DialogueBox").panel.get_global_rect().get_center()
	tap.pressed = true
	root.push_input(tap, true)
	tap.pressed = false
	root.push_input(tap, true)
	check(manager.shared_view.node_id == "question", "Tap continues to choices")
	await tick()
	var box: Node = main.get_node("DialogueBox")
	check(box.choices.get_child_count() == 2, "Touch choices generated for solo player")
	for viewport_size in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		root.content_scale_size = viewport_size
		root.size = viewport_size
		await process_frame
		await process_frame
		check(box.panel.size.x <= viewport_size.x and box.panel.size.y <= viewport_size.y, "Panel fits aspect %s" % viewport_size)
		for button in box.choices.get_children():
			check(button.size.y >= 44, "Touch choice height at least 44 logical pixels")
	box.choices.get_child(0).pressed.emit()
	check(manager.shared_view.node_id == "road", "UI choice branches")
	await tick()
	manager.request_step()
	await tick()
	Input.action_press("interact")
	manager.request_step()
	check(not manager.shared_view.active and manager.story_variables.get("met_guide", false), "Shared completion publishes story variables")
	check(events == ["shared:guide_conversation_finished", "shared:start_choice_test"], "Authored completion events fire once, in order")
	await tick()
	interactor.try_interact()
	check(not manager.shared_view.active and player.input_source.is_input_blocked(), "Held Interact cannot reopen dialogue")
	Input.action_release("interact")
	await tick()
	# The guide now opens three debug choices and one last line before returning control.
	if OS.is_debug_build():
		var choice: Node = root.get_node("ChoiceManager")
		for answer in ["take", "forest", "open"]:
			check(choice.is_choice_active(), "Guide choice ready " + answer)
			choice.submit(answer)
			await tick()
		check(manager.shared_view.get("node_id") == "complete", "Guide sequence returns to dialogue")
		box._advance()
		await tick()
	check(not player.input_source.is_input_blocked(), "Gameplay resumes after release")
	check(manager.start_private("res://data/dialogue/guide.json"), "Private session can start")
	check(manager.current_view().scope == "private" and manager.current_view().node_id == "hello", "Private variables isolated from shared story")
	await tick()
	manager.request_step("", true)
	check(events.size() == 2, "Cancelled dialogue does not emit completion event")
	await tick()
	check(manager.start_shared("res://data/dialogue/guide.json"), "Shared repeat starts")
	check(manager.shared_view.node_id == "welcome_back", "Shared repeat uses authoritative variable")
	main.return_to_menu()
	check(not manager.current_view().active and not manager.story_variables.has("met_guide"), "Returning to menu clears dialogue and session variables")
	# Release the active looping stream before stopping the dummy audio driver.
	for player_node in root.get_node("AudioManager").get_children():
		if player_node is AudioStreamPlayer: player_node.stop()
	await process_frame
	await tick()
	print("PASS: dialogue graph, NPC/UI, touch sizing, locks, scope and events" if failures == 0 else "FAIL: dialogue tests")
	quit(0 if failures == 0 else 1)
