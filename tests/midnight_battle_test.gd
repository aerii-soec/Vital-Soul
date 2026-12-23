extends SceneTree
## Run with --script res://tests/midnight_battle_test.gd -- --touch-controls.
## Add --capture-ui for viewport PNGs in user://midnight. No live network or saves.
const SIZES := [
	Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(800, 360),
	Vector2i(854, 480), Vector2i(1600, 720), Vector2i(2340, 1080),
	Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(1280, 800),
	Vector2i(720, 1280), Vector2i(768, 1024),
]
class Room extends Node:
	var room_id: StringName = &"HearthbeatRegulator"
class LocalWorld extends Node:
	var current_room := Room.new()
	var offline_mode := true

var world := LocalWorld.new()
var battle: Node
var controller: Node
var arena: Control
var ui: Control
var joystick: Control
var failures := 0
var cases := 0
var _capture := false
var _label := ""
var _checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, reason: String) -> void:
	_checks += 1
	if not ok:
		failures += 1
		if failures <= 30: push_error("%s | %s" % [_label, reason])

func settle(frames := 4) -> void:
	for i in frames: await process_frame

func capture(tag: String) -> void:
	if not _capture: return
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("user://midnight/%s-%s.png" % [_label, tag])
	check(result == OK, "Save viewport")

func touch(id: int, point: Vector2, down: bool, cancelled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	event.canceled = cancelled
	root.push_input(event, true)

func drag(id: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	root.push_input(event, true)

func start(enemy: String, location: StringName, count := 1) -> void:
	if controller.is_active(): controller._set_phase(BattleModel.Phase.IDLE)
	world.current_room.room_id = location
	controller.enemy = load("res://data/enemies/" + enemy + ".tres")
	var roster: Array[Dictionary] = []
	for i in count:
		roster.append({"peer_id": i + 1, "slot": i, "name": PlayableCharacters.for_slot(i).capitalize(), "player_id": str(i + 1)})
	controller.battle_id += 1
	controller.model.initialize(roster, controller.enemy)
	controller.model.enemy_state.opening_done = true
	controller._set_phase(BattleModel.Phase.START)
	controller.set_physics_process(false)
	await settle(2)
	command()
	await settle()
	check(battle.backdrop.room_id == location and battle.backdrop._art != null, "Room illustration loaded")

func command() -> void:
	controller._set_phase(BattleModel.Phase.COMMAND_SELECTION)
	controller._elapsed = 4.3
	controller._publish()
	controller.set_physics_process(false)

func dodge() -> void:
	controller._set_phase(BattleModel.Phase.DODGE)
	controller.set_physics_process(false)
	# Freeze the view at one sample to compare identical incoming shots.
	arena._attack_sync_time_msec = 0

func screen_arena() -> Rect2:
	var bounds: Rect2 = arena._arena_rect()
	bounds.position += arena.global_position
	return root.get_final_transform() * bounds

func sample() -> Array:
	var proxy: Node2D = arena.souls.get_child(0)
	return [screen_arena(), battle.portrait.visual.global_position, ui.get_global_rect(),
		ui.get_node("Controls").get_global_rect(), proxy.global_position, proxy.destination,
		arena._to_screen(Vector2(102, 82)), controller.model.members[0].position]

func compare(reference: Array, action: String) -> void:
	var current := sample()
	for i in reference.size():
		check(current[i] == reference[i], "%s displaced item %d, %s to %s" % [action, i, reference[i], current[i]])

func check_control(button: Button) -> void:
	var rect := button.get_global_rect()
	check(ui.get_global_rect().encloses(rect), button.text + " within footer " + str(rect))
	check(rect.size.y >= 44 and rect.size.x >= 44, "Comfortable " + button.text)
	var font := button.get_theme_font("font")
	var pixels := button.get_theme_font_size("font_size")
	var width := rect.size.x - button.get_theme_stylebox("normal").get_minimum_size().x
	var measured := font.get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, width, pixels)
	check(measured.y <= rect.size.y - 3, "%s needs %s, button %s" % [button.text, measured, rect.size])
	for word in button.text.split(" "):
		check(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x <= width, "Split word " + word)

func check_layout() -> void:
	var bounds := screen_arena()
	var expected := root.get_final_transform() * root.get_visible_rect().get_center()
	check(absf(expected.x - bounds.get_center().x) <= 0.51, "Centered arena " + str(bounds))
	check(is_equal_approx(battle.portrait.visual.global_position.x, root.get_visible_rect().size.x * 0.5), "Centered portrait")
	check(root.get_visible_rect().encloses(ui.get_global_rect()), "Footer fits screen")
	check(arena.get_global_rect().end.y < ui.global_position.y, "Arena clears footer")
	check(arena._to_screen(Vector2.ZERO).is_equal_approx(arena._arena_rect().position), "First logical pixel")
	check(arena._to_screen(BattleModel.ARENA_SIZE).is_equal_approx(arena._arena_rect().end), "Last logical pixel")
	check(is_equal_approx(bounds.size.aspect(), BattleModel.ARENA_SIZE.aspect()), "Uniform projection")
	var log_box: Label = ui.get_node("Log")
	check(log_box.get_global_rect().end.y <= ui.get_node("Controls").global_position.y, "Log does not overlap commands")
	check(log_box.get_minimum_size().y <= log_box.size.y, "Every log line fits")
	if ui.commands.visible:
		check(ui.commands.get_child_count() == 4, "Four battle commands")
		var labels := PackedStringArray()
		for button: Button in ui.commands.get_children():
			check_control(button)
			labels.append(button.text)
		check(" ".join(labels) == "FIGHT ACT GAMBLE MERCY", "Battle command order")
	if ui.act_menu.visible:
		for button: Button in ui.act_menu.get_children(): check_control(button)
	check_control(ui.get_node("Controls/Menu"))


func drag_checks(tag: String) -> void:
	var rect := joystick.get_global_rect()
	var play := arena.get_global_transform() * Rect2((arena.size - arena.max_extent()) * 0.5, arena.max_extent())
	check(rect.size.x >= 64, "Stick usable " + str(rect.size))
	check(not rect.intersects(play.grow(4)) and not rect.intersects(ui.get_global_rect()), "Stick clears arena and commands")
	check(battle.layout.get_global_rect().encloses(rect), "Stick inside safe area")
	var origin := rect.get_center()
	var reference := sample()
	joystick.hide()
	await settle(2)
	compare(reference, "hide")
	await capture(tag + "-off")
	joystick.show()
	await settle(2)
	compare(reference, "show")
	await capture(tag + "-on")
	touch(0, origin, true)
	check(joystick.touch_index == 0, "Joystick receives touch")
	drag(0, origin + Vector2(1, 0))
	check(battle.get_dodge_touch_vector().is_zero_approx(), "Dead zone")
	for i in 8:
		var direction := Vector2.RIGHT.rotated(i * TAU / 8)
		drag(0, origin + direction * rect.size.x)
		check(direction.is_equal_approx(battle.get_dodge_touch_vector()), "Drag direction " + str(i))
		compare(reference, "drag")
	touch(0, origin, false)
	check(battle.get_dodge_touch_vector().is_zero_approx(), "Release")
	compare(reference, "release")
	touch(1, origin + Vector2(21, 0), true)
	touch(1, origin, false, true)
	check(joystick.touch_index == -1 and joystick.movement_vector.is_zero_approx(), "Cancelled touch")
	touch(2, origin + Vector2(20, 0), true)
	joystick.hide()
	check(joystick.touch_index == -1 and joystick.movement_vector.is_zero_approx(), "Hidden while held")
	joystick.show()
	touch(3, origin + Vector2(20, 0), true)
	root.focus_exited.emit()
	root.focus_entered.emit()
	check(joystick.touch_index == -1 and battle.get_dodge_touch_vector().is_zero_approx(), "Interrupted touch")
	battle._apply_creator_controls({"swap": true}, [])
	check(joystick.get_global_rect().get_center().x != origin.x, "Switched sides")
	compare(reference, "swap")
	battle._apply_creator_controls({}, [])
	check(rect == joystick.get_global_rect(), "Restored side")
	compare(reference, "restore")
	cases += 1

func size_case(size: Vector2i, cutout := false) -> void:
	_label = "%dx%d%s" % [size.x, size.y, "-notch" if cutout else ""]
	root.size = size
	await settle(5)
	var safe: MarginContainer = battle.get_node("Screen/SafeArea")
	var insets := Vector4i(44, 7, 4, 12) if cutout else Vector4i.ZERO
	var i := 0
	for side in ["left", "top", "right", "bottom"]:
		safe.add_theme_constant_override("margin_" + side, safe.padding + insets[i])
		i += 1
	safe.safe_area_changed.emit()
	await settle()
	for turn in 2:
		if controller.model.phase != BattleModel.Phase.COMMAND_SELECTION:
			controller.model.turn += 1
			command()
			await settle()
		check(not joystick.visible, "No joystick at command selection")
		check_layout()
		var before := screen_arena()
		var footer := ui.get_global_rect()
		if turn == 0:
			await capture("command")
			ui._open_act_menu()
			await settle()
			check_layout()
			await capture("act")
			ui._close_act_menu()
			await settle()
			check(before == screen_arena(), "Opening ACT leaves arena stationary")
		dodge()
		await settle(12)
		if "--touch-controls" in OS.get_cmdline_user_args(): check(joystick.visible, "Touch-enabled dodge")
		joystick.show()
		check_layout()
		check(before == screen_arena(), "Normal command and dodge dimensions match")
		check(footer == ui.get_global_rect(), "Footer unchanged")
		if turn == 0:
			print("[UI] ", _label, " window=", root.size, " viewport=", root.get_visible_rect().size, " arena=", before, " center=", before.get_center(), " stick=", joystick.size)
		await drag_checks("turn%d" % turn)

func secondary_touch() -> void:
	_label = "second finger"
	await start("renz", &"RenzCourt", 4)
	dodge()
	await settle(6)
	joystick.show()
	var point := joystick.get_global_rect().get_center() + Vector2(20, 0)
	var action: Button = ui.get_node("Controls/PhaseAction")
	check(action.is_visible_in_tree(), "Brace is available")
	var click := action.get_global_rect().get_center()
	var member: BattleParticipant = controller.model.members[0]
	var previous := member.bracing
	touch(0, point, true)
	check(battle.get_dodge_touch_vector().x > 0, "First thumb moving")
	touch(1, click, true)
	touch(1, click, false)
	await settle(2)
	check(battle.get_dodge_touch_vector().x > 0, "Action does not steal movement")
	check(member.bracing != previous, "Second thumb toggles brace")
	touch(0, point, false)
	check(battle.get_dodge_touch_vector().is_zero_approx(), "Second finger release")

func command_checks() -> void:
	_label = "commands"
	await start("leynard", &"HearthbeatRegulator")
	var model: BattleModel = controller.model
	var status: Control = ui.status
	var menu: Button = ui.get_node("Controls/Menu")
	var buttons: Array = ui.commands.get_children()
	var mercy: Button = buttons[BattleModel.Command.DEFEND]
	check(mercy.disabled, "MERCY starts locked")
	var original := menu.get_global_rect()
	for pair in [[5.2, MidnightUI.GOLD], [4.9, MidnightUI.ORANGE], [2.9, MidnightUI.RED]]:
		controller._elapsed = controller._duration() - float(pair[0])
		ui._update_phase_label()
		check(status._time == "%.1fs" % pair[0] and status._time_color == pair[1], "Host countdown " + str(pair[0]))
		check(original == menu.get_global_rect(), "Timer leaves controls still")
	var initial := model.enemy_health
	buttons[BattleModel.Command.FIGHT].pressed.emit()
	check(model.enemy_health < initial and status._hp == model.enemy_health, "Immediate FIGHT damage")
	check(status.ratio == 1.0, "Gauge animates separately")
	await create_timer(0.22).timeout
	check(is_equal_approx(status.ratio, float(model.enemy_health) / model.enemy_max_health), "Enemy gauge settles")

	await start("leynard", &"HearthbeatRegulator")
	buttons[BattleModel.Command.ACT].pressed.emit()
	await settle()
	check(ui.act_menu.visible, "ACT opens")
	ui.act_menu.get_child(0).pressed.emit()
	check(model.members[0].act_id == &"ask_why" and not ui.act_menu.visible, "ACT reaches the host")

	await start("leynard", &"HearthbeatRegulator")
	model.enemy_state.trusted = true
	model.enemy_state.final_survived = true
	model.final_attack_completed = true
	model.enemy_spareable = true
	controller._publish()
	await settle()
	check(not mercy.disabled, "MERCY follows encounter conditions")
	mercy.pressed.emit()
	check(model.members[0].act_id == &"spare" and model.enemy_friendly, "MERCY submits the authored ACT")

	await start("leynard", &"HearthbeatRegulator")
	var gamble: Control = battle.get_node("Screen/GambleOverlay")
	var member := model.members[0]
	var roll: Button = buttons[BattleModel.Command.GAMBLE]
	roll.pressed.emit()
	await settle()
	check(gamble.visible and gamble.spin.has_focus(), "GAMBLE opens on Spin")
	check(gamble.spin.size.y >= 44 and gamble.back.size.y >= 44, "GAMBLE touch targets")
	gamble.back.pressed.emit()
	check(not gamble.visible and member.command == -1, "GAMBLE can be cancelled before rolling")
	roll.pressed.emit()
	await settle()
	gamble.spin.pressed.emit()
	var locked := member.gamble.duplicate(true)
	gamble.spin.pressed.emit()
	gamble.back.pressed.emit()
	check(locked.has("symbols") and locked == member.gamble, "No reroll or cancellation after Spin")
	controller._elapsed += float(locked.duration)
	controller._tick_gamble()
	await settle()
	check(gamble.outcome.text == locked.outcome and member.gamble.resolved, "Host and reels agree")
	await start("leynard", &"HearthbeatRegulator")
	controller._elapsed = controller._duration()
	controller._physics_process(1.0 / 60.0)
	check(model.members[0].defending and model.phase == BattleModel.Phase.RESOLVE_PLAYER_ACTIONS, "Timeout guard")

	await start("vital_pacifist", &"PulseHeart")
	check(status._hide_hp and buttons[BattleModel.Command.FIGHT].disabled, "Pacifist Vital conceals HP and locks FIGHT")

func _run() -> void:
	_capture = "--capture-ui" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if _capture: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://midnight"))
	root.borderless = true
	root.add_child(world)
	world.add_child(world.current_room)
	root.get_node("AudioManager").enter_room(world, null, null)
	# This rendering fixture does not own a session or a music timeline.
	root.get_node("AudioManager")._ending = "layout_test"
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	world.add_child(battle)
	controller = battle.controller
	# Advance only the exact frames requested by the checks below.
	controller.state_changed.connect(func(_view: Dictionary) -> void: controller.set_physics_process(false))
	arena = battle.arena
	ui = battle.ui
	joystick = battle.joystick
	await start("leynard", &"HearthbeatRegulator")
	for size in SIZES: await size_case(size)
	await size_case(Vector2i(2400, 1080), true)
	await size_case(Vector2i(1280, 720), true)
	await size_case(Vector2i(1280, 720))
	await secondary_touch()
	await command_checks()
	controller._set_phase(BattleModel.Phase.IDLE)
	world.queue_free()
	await settle()
	print("PASS" if failures == 0 else "FAIL", ": ", _checks, " UI assertions, ", cases, " joystick cycles, ", failures, " failures")
	quit(0 if failures == 0 else 1)
