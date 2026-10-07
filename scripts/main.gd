extends Node2D
## Navigation/composition. Lobby state and ENet lifecycle stay in NetworkManager.

const MAIN_MENU: PackedScene = preload("res://scenes/menus/main_menu.tscn")
const LOBBY: PackedScene = preload("res://scenes/menus/lobby.tscn")
const OFFLINE_ROOM: PackedScene = preload("res://scenes/world/test_room.tscn")
const NETWORK_WORLD: PackedScene = preload("res://scenes/world/network_world.tscn")
var _quitting: bool = false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	NetworkManager.session_started.connect(_show_lobby)
	NetworkManager.session_ended.connect(_show_menu)
	NetworkManager.game_started.connect(_start_network_world)
	DialogueManager.presentation_changed.connect(_on_dialogue_changed)
	$NetworkPanel.return_to_menu.connect(return_to_menu)
	_show_menu("")
	_start_from_arguments.call_deferred()

func _show_menu(_reason: String) -> void:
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

func _show_lobby() -> void:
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
	if NetworkManager.is_session_active():
		NetworkManager.disconnect_session()
	else:
		_show_menu("")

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

func _on_dialogue_changed(view: Dictionary) -> void:
	$TouchControls.set_gameplay_enabled(not view.get("active", false) and $World.get_child_count() > 0)

func _start_from_arguments() -> void:
	var arguments := OS.get_cmdline_user_args()
	var port := NetworkManager.DEFAULT_PORT
	var player_name := "Player"
	for argument in arguments:
		if argument.begins_with("--port="):
			port = argument.trim_prefix("--port=").to_int()
		elif argument.begins_with("--name="):
			player_name = argument.trim_prefix("--name=")
	if "--offline-test" in arguments:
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

func _quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	NetworkManager.disconnect_session()
	while NetworkManager.is_session_active():
		await get_tree().process_frame
	get_tree().quit()
