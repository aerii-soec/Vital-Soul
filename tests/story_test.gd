extends SceneTree
var failures: int = 0
var changes: Array[Dictionary] = []
func _initialize() -> void:
	call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func wait_for_step(dialogue: Node) -> void:
	while Time.get_ticks_msec() - dialogue._last_step_ms < 220:
		await create_timer(0.05).timeout
func run_checks() -> void:
	var story: Node = root.get_node("StoryManager")
	var dialogue: Node = root.get_node("DialogueManager")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.open_offline_test_room()
	story.variable_changed.connect(func(scope: String, key: String, old_value: Variant, new_value: Variant, player_id: String) -> void:
		changes.append({"scope": scope, "key": key, "old": old_value, "new": new_value, "player_id": player_id}))
	var identity: String = story.player_id_for_peer(1)
	check(identity == "offline_local", "Offline player has stable campaign identity")
	check(story.get_global("chapter") is int and story.get_global("chapter") == 1, "Integer defaults")
	check(story.set_global("met_mira", true), "Boolean global write")
	check(changes.size() == 1 and changes[0].old == false and changes[0].new == true, "Change signal has old/new values")
	story.set_global("met_mira", true)
	check(changes.size() == 1, "Unchanged write emits no change")
	check(story.set_global("chapter", 2) and story.set_global("route", "basement"), "Integer and string writes")
	check(not story.set_global("chapter", "two") and not story.set_global("ratio", 1.5), "Invalid type/fraction rejected")
	check(story.set_player(identity, "inspected_trash_count", 3), "Per-player counter")
	check(story.set_player(identity, "talked_to_guard", true), "Per-player flag")
	check(not story.set_player("unknown", "stole_key", true), "Unknown player cannot receive writes")
	check(story.get_player("unknown", "stole_key") == false, "Safe default for absent player")
	var copy: Dictionary = story.snapshot()
	copy.global.met_mira = false
	copy.players[identity].inspected_trash_count = 99
	check(story.get_global("met_mira") and story.get_player(identity, "inspected_trash_count") == 3, "Snapshots cannot mutate authoritative state")
	check(not story.update_variables({"basement_open": true}, {"inspected_trash_count": "wrong"}, identity) and not story.get_global("basement_open"), "Mixed batch validates atomically")
	check(story.check_condition({"all": [{"key": "global.met_mira", "op": "==", "value": true}, {"key": "player.inspected_trash_count", "op": ">=", "value": 3}]}, identity), "Global/player compound condition")
	check(not story.check_condition({"key": "invalid", "op": "==", "value": true}), "Invalid condition rejected")
	story.reset_campaign()
	check(dialogue.start_shared("res://data/dialogue/guard.json"), "Example shared dialogue starts")
	check(story.get_player(identity, "talked_to_guard"), "NPC line writes centrally to initiator flags")
	await wait_for_step(dialogue)
	dialogue.request_step()
	check(dialogue.shared_view.node_id == "question" and dialogue.shared_view.choices.size() == 3, "Story-gated choice initially hidden")
	story.set_global("basement_open", true)
	check(dialogue.shared_view.choices.size() == 4, "External StoryManager write refreshes dialogue condition")
	await wait_for_step(dialogue)
	dialogue.request_step("mira")
	check(story.get_global("met_mira") and story.get_global("chapter") == 2 and story.get_global("chapter") is int and story.get_global("route") == "basement", "Dialogue commits typed global batch")
	await wait_for_step(dialogue)
	dialogue.request_step()
	check(not dialogue.shared_view.active, "Example dialogue completes")
	dialogue.reset()
	check(story.get_global("chapter") == 2, "Dialogue reset does not own campaign state")
	check(dialogue.start_private("res://data/dialogue/guard.json"), "Private example starts")
	await wait_for_step(dialogue)
	dialogue.request_step()
	await wait_for_step(dialogue)
	dialogue.request_step("insult")
	check(not story.get_player(identity, "insulted_guard"), "Private writes cannot change campaign flags")
	dialogue.reset()
	main.return_to_menu()
	check(story.get_global("chapter") == 1 and not story.get_player(identity, "talked_to_guard"), "Campaign reset restores defaults")
	# Let the dummy mixer release the looping track before the tree exits.
	for player in root.get_node("AudioManager").get_children():
		if player is AudioStreamPlayer: player.stop()
	await process_frame
	await create_timer(0.22).timeout
	print("PASS: StoryManager types, scopes, signals, atomic writes, conditions and dialogue integration" if failures == 0 else "FAIL: story tests")
	quit(0 if failures == 0 else 1)
