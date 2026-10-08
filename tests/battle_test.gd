extends SceneTree
var failures: int = 0
var phases: Array[int] = []
var finished: Array[String] = []
func _initialize() -> void:
	call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func wait_phase(controller: Node, phase: int) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while int(controller.view.phase) != phase and Time.get_ticks_msec() < deadline:
		await process_frame
	var ok: bool = int(controller.view.phase) == phase
	check(ok, "Phase reached: " + BattleModel.PHASE_NAMES[phase])
	return ok
func run_checks() -> void:
	var enemy: BattleEnemyDefinition = load("res://data/enemies/dummy.tres")
	for count in range(1, 5):
		var model := BattleModel.new()
		var records: Array[Dictionary] = []
		for index in range(count): records.append({"peer_id": index + 1, "player_id": "p%d" % index, "name": "Player", "slot": index})
		check(model.initialize(records, enemy) and model.members.size() == count, "Model supports %d players" % count)
		model.phase = BattleModel.Phase.COMMAND_SELECTION
		check(not model.choose(99, 0) and not model.choose(1, 99), "Invalid participant/command rejected")
		for member in model.members: check(model.choose(member.peer_id, BattleModel.Command.FIGHT), "Each participant chooses once")
		check(not model.choose(1, BattleModel.Command.ACT) and model.commands_ready(), "Duplicate command cannot replace choice")
		model.resolve_actions()
		check(model.enemy_health == 6 - count, "Fight damage resolved by model")
		model.phase = BattleModel.Phase.DODGE
		var before: Vector2 = model.members[0].position
		model.move_soul(1, Vector2.ONE, 0.1, 90)
		check(is_equal_approx(before.distance_to(model.members[0].position), 9.0), "Dodge diagonals normalized")
		model.move_soul(1, Vector2(100, 100), 100, 90)
		check(model.members[0].position == BattleModel.ARENA_SIZE - Vector2.ONE * 5, "Soul clamped to arena")
		check(model.hit(1) and not model.hit(1), "Damage invulnerability prevents duplicate hits")
		model.next_turn()
		model.phase = BattleModel.Phase.COMMAND_SELECTION
		check(model.choose(1, BattleModel.Command.ITEM), "Injured participant can choose item")
		for member in model.members:
			if member.peer_id != 1: model.choose(member.peer_id, BattleModel.Command.ACT)
		model.resolve_actions()
		check(model.members[0].health == 3 and model.members[0].items == 0, "Practice item heals one and consumes stock")
		model.next_turn()
		model.phase = BattleModel.Phase.COMMAND_SELECTION
		for member in model.members: model.choose(member.peer_id, BattleModel.Command.DEFEND)
		model.resolve_actions()
		model.phase = BattleModel.Phase.DODGE
		check(model.hit(1) and model.members[0].health == 3, "Defend protects for current dodge phase")
		model.next_turn()
		check(not model.members[0].defending, "Defense resets next turn")
	var practice := BattleModel.new()
	practice.initialize([{"peer_id": 1, "player_id": "local", "name": "Player", "slot": 0}], enemy)
	practice.phase = BattleModel.Phase.COMMAND_SELECTION
	check(practice.choose(1, BattleModel.Command.ITEM), "Practice ITEM can be tested at full health")
	practice.resolve_actions()
	check(practice.members[0].health == 3 and practice.members[0].items == 0, "Item never exceeds maximum health")
	practice.next_turn()
	practice.phase = BattleModel.Phase.COMMAND_SELECTION
	check(not practice.choose(1, BattleModel.Command.ITEM), "Empty item stock rejected")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.open_room_transition_test()
	await process_frame
	await process_frame
	await physics_frame
	await physics_frame
	var world: Node = main.get_node("World/OfflineWorld")
	var controller: Node = world.battle.controller
	controller.dodge_duration = 0.5
	controller.command_timeout = 1.0
	controller.state_changed.connect(func(state: Dictionary) -> void: phases.append(int(state.phase)))
	controller.battle_finished.connect(func(_id: int, outcome: String) -> void: finished.append(outcome))
	var player: Node = world.players.get_node("1")
	var actor_instance: int = player.get_instance_id()
	player.position = Vector2(100, 178)
	player.last_facing_direction = Vector2.UP
	player._update_facing_visuals()
	await physics_frame
	await physics_frame
	world.request_interaction(&"dummy_encounter")
	check(controller.is_active() and world.battle.get_node("Screen").visible, "Validated Dummy interaction starts battle/UI")
	check(not world.transitions.begin(&"Hall", &"default"), "Room transitions blocked during battle")
	check(not root.get_node("DialogueManager").start_shared("res://data/dialogue/guide.json"), "Shared dialogue cannot overlap battle")
	var start_position: Vector2 = player.position
	var campaign: Dictionary = root.get_node("StoryManager").snapshot()
	await wait_phase(controller, BattleModel.Phase.COMMAND_SELECTION)
	var ui: Node = world.battle.ui
	var layout_state: Dictionary = controller.view.duplicate(true)
	layout_state.members.clear()
	for slot in range(4):
		layout_state.members.append({"peer_id": slot + 1, "name": "LongPlayerName1234567", "health": 3, "items": 1, "command": -1})
	ui.present(layout_state)
	for viewport_size in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		root.content_scale_size = viewport_size
		root.size = viewport_size
		await process_frame
		await process_frame
		check(ui.get_global_rect().end.y <= viewport_size.y, "Battle controls fit aspect %s" % viewport_size)
		for button in ui.commands.get_children(): check(button.size.y >= 44, "Mobile command button height")
	ui.present(controller.view)
	controller._accept_command(2, controller.battle_id, controller.model.turn, 0)
	check(controller.model.members[0].command == -1, "Controller derives actual participant identity")
	ui.commands.get_child(0).pressed.emit()
	await wait_phase(controller, BattleModel.Phase.DODGE)
	Input.action_press("move_right")
	await create_timer(0.18).timeout
	Input.action_release("move_right")
	check(controller.model.members[0].position.x > 70 and player.position == start_position, "Only battle Soul moves; world avatar frozen")
	check(controller.apply_hit(1) and controller.model.members[0].health == 2, "Host-only hit hook")
	await wait_phase(controller, BattleModel.Phase.COMMAND_SELECTION)
	controller.submit_command(BattleModel.Command.ITEM)
	await wait_phase(controller, BattleModel.Phase.DODGE)
	check(controller.model.members[0].health == 3 and controller.model.members[0].items == 0, "Real controller resolves ITEM")
	await wait_phase(controller, BattleModel.Phase.COMMAND_SELECTION)
	controller.submit_command(BattleModel.Command.DEFEND)
	await wait_phase(controller, BattleModel.Phase.DODGE)
	controller.apply_hit(1)
	check(controller.model.members[0].health == 3, "Real controller resolves DEFEND")
	await wait_phase(controller, BattleModel.Phase.COMMAND_SELECTION)
	# Shorten the practice target for the final victory while leaving rules intact.
	controller.model.enemy_health = 1
	controller.submit_command(BattleModel.Command.FIGHT)
	await wait_phase(controller, BattleModel.Phase.END)
	check(finished == ["victory"], "Victory callback fires once")
	for phase in [1, 2, 3, 4, 5, 6, 7]: check(phase in phases, "Battle flow includes " + BattleModel.PHASE_NAMES[phase])
	check(controller.close_battle() and not controller.is_active(), "Host returns to world after battle")
	check(not ui._state.get("active", false), "Hidden battle UI does not intercept world input")
	check(player.get_instance_id() == actor_instance and root.get_node("StoryManager").snapshot() == campaign, "World Player and campaign state preserved")
	await physics_frame
	await physics_frame
	await physics_frame
	check(controller.begin(), "Repeated encounter can start")
	controller.command_timeout = 0.15
	await wait_phase(controller, BattleModel.Phase.DODGE)
	check(controller.model.members[0].defending, "Command timeout defaults to DEFEND")
	controller.model.members[0].defending = false
	for hit in range(3):
		controller.model.members[0].hit_cooldown = 0
		controller.apply_hit(1)
	await wait_phase(controller, BattleModel.Phase.END)
	check(finished == ["victory", "defeat"], "Party defeat is evaluated once")
	main.return_to_menu()
	check(main.get_node("World").get_child_count() == 0, "Battle teardown follows menu/session lifecycle")
	print("PASS: 1-4 battle model, phases, commands, dodge, UI, victory/defeat and preservation" if failures == 0 else "FAIL: battle foundation tests")
	quit(0 if failures == 0 else 1)
