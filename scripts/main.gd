extends Node2D
## Navigation/composition. Lobby state and ENet lifecycle stay in NetworkManager.

const MAIN_MENU: PackedScene = preload("res://scenes/menus/main_menu.tscn")
const LOBBY: PackedScene = preload("res://scenes/menus/lobby.tscn")
const OFFLINE_ROOM: PackedScene = preload("res://scenes/world/test_room.tscn")
const NETWORK_WORLD: PackedScene = preload("res://scenes/world/arrival_world.tscn")
const TRANSITION_TEST: PackedScene = preload("res://scenes/world/offline_world.tscn")
var _quitting: bool = false

func _ready() -> void:
	add_to_group("gameplay_navigation")
	get_tree().auto_accept_quit = false
	NetworkManager.session_started.connect(_show_lobby)
	NetworkManager.session_ended.connect(_show_menu)
	NetworkManager.game_started.connect(_start_network_world)
	DialogueManager.presentation_changed.connect(_on_dialogue_changed)
	ChoiceManager.presentation_changed.connect(
		_on_choice_changed
	)
	$NetworkPanel.return_to_menu.connect(return_to_menu)
	_show_menu("")
	_start_from_arguments.call_deferred()
func _on_choice_changed(
	_view: Dictionary
) -> void:
	refresh_gameplay_controls()
func _show_menu(_reason: String) -> void:
	AudioManager.show_menu()
	DialogueManager.reset()
	StoryManager.reset_campaign()
	$InteractionFeedback.close_message()
	_clear_children($World)
	$NetworkPanel.hide()
	$TouchControls.set_gameplay_enabled(false)
	var screen := MAIN_MENU.instantiate()
	screen.quit_requested.connect(_quit_game)
	screen.touch_debug_changed.connect(_set_touch_debug)
	_show_screen(screen)
	if not _reason.is_empty() and _reason != "Disconnected":
		$InteractionFeedback.show_notice(_reason)

func _show_lobby() -> void:
	AudioManager.show_menu()
	DialogueManager.reset()
	$InteractionFeedback.close_message()
	_clear_children($World)
	$NetworkPanel.hide()
	$TouchControls.set_gameplay_enabled(false)
	_show_screen(LOBBY.instantiate())

func _show_screen(screen: Control) -> void:
	_clear_children($Screens/Root)
	$Screens/Root.add_child(screen)

func _start_network_world() -> void:
	_clear_children($Screens/Root)
	_replace_world(NETWORK_WORLD, "NetworkWorld")
	$NetworkPanel.show()
	$TouchControls.set_gameplay_enabled(true)

func open_offline_test_room() -> void:
	if NetworkManager.is_session_active():
		return
	_clear_children($Screens/Root)
	_replace_world(OFFLINE_ROOM, "TestRoom")
	$NetworkPanel.show()
	$TouchControls.set_gameplay_enabled(true)

func return_to_menu() -> void:
	SaveManager.save_at_lifecycle_boundary()

	if NetworkManager.is_session_active():
		NetworkManager.disconnect_session()
	else:
		_show_menu("")

func open_room_transition_test() -> void:
	if NetworkManager.is_session_active(): return
	_clear_children($Screens/Root)
	_replace_world(TRANSITION_TEST, "OfflineWorld")
	$NetworkPanel.show()
	$TouchControls.set_gameplay_enabled(true)

func _replace_world(scene: PackedScene, node_name: String) -> void:
	_clear_children($World)
	var world := scene.instantiate()
	world.name = node_name
	$World.add_child(world)

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _set_touch_debug(enabled: bool) -> void:
	$TouchControls.debug_show_controls = enabled

func _on_dialogue_changed(_view: Dictionary) -> void:
	refresh_gameplay_controls()

func refresh_gameplay_controls() -> void:
	var blocked: bool = DialogueManager.current_view().get("active", false)
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): blocked = true
	for flow in get_tree().get_nodes_in_group("arrival_flow") + get_tree().get_nodes_in_group("world_sequence_input"):
		if flow.blocks_input(): blocked = true
	if ChoiceManager.current_view().get(
		"active",
		false
	):
		blocked = true
	for battle in get_tree().get_nodes_in_group("battle_input"):
		if battle.is_active(): blocked = true
	for transition in get_tree().get_nodes_in_group("room_transition_input"):
		if transition.busy: blocked = true
	$TouchControls.set_gameplay_enabled(not blocked and $World.get_child_count() > 0)

func _start_from_arguments() -> void:
	if not OS.is_debug_build(): return
	var arguments := OS.get_cmdline_user_args()
	var port := NetworkManager.DEFAULT_PORT
	var player_name := "Player"
	for argument in arguments:
		if argument.begins_with("--port="):
			port = argument.trim_prefix("--port=").to_int()
		elif argument.begins_with("--name="):
			player_name = argument.trim_prefix("--name=")
	if "--battle-test" in arguments:
		open_room_transition_test()
		_start_battle_test.call_deferred()
	elif "--room-transitions-test" in arguments:
		open_room_transition_test()
	elif "--offline-test" in arguments:
		open_offline_test_room()
	elif "--host" in arguments:
		NetworkManager.host_session(port, player_name)
	else:
		for argument in arguments:
			if argument.begins_with("--join="):
				NetworkManager.join_session(argument.trim_prefix("--join="), port, player_name)
				break

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_quit_game()

func _start_battle_test() -> void:
	await get_tree().process_frame
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null: world.battle.controller.begin()

func _quit_game() -> void:
	if _quitting:
		return

	_quitting = true

	SaveManager.save_at_lifecycle_boundary()

	NetworkManager.disconnect_session()

	while NetworkManager.is_session_active():
		await get_tree().process_frame

	get_tree().quit()
