extends SceneTree
## Menu navigation, real solo start, settings persistence and responsive layout.

var failures: int = 0
var manager: Node

func _initialize() -> void:
	call_deferred("run_checks")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func inside_viewport(control: Control) -> bool:
	return Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(control.get_global_rect())

func run_checks() -> void:
	manager = root.get_node("NetworkManager")
	root.size = Vector2i(640, 360)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var menu: Control = main.get_node("Screens/Root/MainMenu")
	check(main.get_node("World").get_child_count() == 0, "Gameplay loaded before Play")
	main.get_node("TouchControls").debug_show_controls = true
	check(not main.get_node("TouchControls").controls.visible, "Touch controls overlap MainMenu")
	menu.get_node("SafeArea/Center/Pages/Menu/Play").pressed.emit()
	check(menu.internet.visible and not menu.menu.visible, "Multiplayer page navigation failed")
	menu.internet.get_node("Local").pressed.emit()
	check(menu.play.visible and not menu.internet.visible, "Local / IP navigation failed")
	menu.get_node("SafeArea/Center/Pages/Play/Back").pressed.emit()
	menu.get_node("SafeArea/Center/Pages/Menu/Settings").pressed.emit()
	check(menu.settings.visible, "Settings navigation failed")
	var temporary_preferences := "user://lobby-ui-test-%d.cfg" % Time.get_ticks_usec()
	menu.preferences_path = temporary_preferences
	var previous_debug: bool = menu.debug_touch.button_pressed
	menu.debug_touch.button_pressed = not previous_debug
	check(FileAccess.file_exists(temporary_preferences), "Settings did not save")
	var second_menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	second_menu.preferences_path = temporary_preferences
	root.add_child(second_menu)
	await process_frame
	check(second_menu.debug_touch.button_pressed != previous_debug, "Touch debug setting did not persist")
	second_menu.queue_free()
	await process_frame
	menu.debug_touch.button_pressed = previous_debug
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_preferences))
	for resolution in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		root.size = resolution
		for page in [menu.menu, menu.internet, menu.play, menu.settings]:
			menu.show_page(page)
			for i in 5: await process_frame
			check(inside_viewport(page), "Menu page extends outside " + str(resolution))
			if page == menu.settings:
				check(inside_viewport(menu.settings.get_node("Back")), "Settings Back out of reach")
			if page == menu.menu:
				check(menu.menu.get_node("Play").theme_type_variation == &"CommandChosen", "Menu focus missing")
			for button in page.find_children("*", "Button", true, false):
				if button.is_visible_in_tree():
					check(button.size.y >= 44, "Menu button is too small for touch")
	root.size = Vector2i(640, 360)
	var port := 28000 + int(Time.get_ticks_usec() % 10000)
	check(manager.host_session(port, "Solo Host") == OK, "Solo lobby could not host")
	await process_frame
	await process_frame
	var lobby: Control = main.get_node("Screens/Root/Lobby")
	check(lobby.rows.get_child_count() == 1, "Solo host absent from lobby")
	check(lobby.start_button.visible and not lobby.start_button.disabled, "Solo host cannot start")
	check(not lobby.ready_button.visible, "Host should already be ready")
	check(not main.get_node("TouchControls").controls.visible, "Touch controls overlap Lobby")
	var record_script: Script = load("res://scripts/data/lobby_player.gd")
	check(record_script.clean_name(" \nTest\r ") == "Test", "Name sanitizer kept control characters")
	for index in range(1, 4):
		manager.players.append(record_script.new(index + 1, "Long player name %d" % index, index))
	manager.lobby_changed.emit()
	for resolution in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		root.size = resolution
		await process_frame
		await process_frame
		check(lobby.rows.get_child_count() == 4, "Four-player lobby rows missing")
		check(inside_viewport(lobby.back_button) and inside_viewport(lobby.start_button), "Lobby buttons extend outside " + str(resolution))
		check(lobby.back_button.size.y >= 48 and lobby.start_button.size.y >= 48, "Lobby touch targets too small")
	# Simulate larger safe-area padding; the roster scrolls rather than overflowing.
	var safe_area: MarginContainer = lobby.get_node("SafeArea")
	root.size = Vector2i(640, 360)
	await process_frame
	for edge in ["top", "bottom"]:
		safe_area.add_theme_constant_override("margin_" + edge, 36)
	await process_frame
	await process_frame
	check(inside_viewport(lobby.back_button), "Safe-area insets overflowed lobby controls")
	while manager.players.size() > 1:
		manager.players.pop_back()
	manager.lobby_changed.emit()
	lobby.start_button.pressed.emit()
	await process_frame
	await physics_frame
	check(manager.match_started and manager.simulation_started, "Solo start handshake failed")
	check(main.has_node("World/NetworkWorld/Players/1"), "Solo host Player was not spawned")
	check(not main.has_node("Screens/Root/Lobby"), "Lobby remained over gameplay")
	check(main.get_node("World/NetworkWorld/Players/1").display_name == "Solo Host", "Player lost lobby name")
	main.get_node("NetworkPanel/Root/SafeArea/Layout/Top/Menu").pressed.emit()
	await process_frame
	var runtime = main.get_node("MobileRuntime")
	check(runtime.root.visible, "Menu unavailable after starting")
	var leave: Button = runtime._menu_actions.back()
	check(leave.is_visible_in_tree() and leave.text == "Return to Menu", "Return to Menu missing")
	leave.pressed.emit()
	await process_frame
	check(manager.state == 0 and manager.players.is_empty(), "Return to Menu kept network state")
	check(main.has_node("Screens/Root/MainMenu") and main.get_node("World").get_child_count() == 0, "Return to Menu left gameplay behind")
	main.queue_free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if failures == 0:
		print("PASS: MainMenu navigation, Settings persistence, landscape/safe-area layouts, solo lobby start, names and clean menu return.")
	quit(0 if failures == 0 else 1)
