extends Control

const PLAYER_ROW: PackedScene = preload("res://scenes/ui/lobby_player_row.tscn")
@onready var rows: VBoxContainer = $SafeArea/Panel/Contents/RosterScroll/Players
@onready var count_label: Label = $SafeArea/Panel/Contents/Header/Count
@onready var status_label: Label = $SafeArea/Panel/Contents/Status
@onready var hint: Label = $SafeArea/Panel/Contents/Hint
@onready var ready_button: Button = $SafeArea/Panel/Contents/Buttons/Ready
@onready var start_button: Button = $SafeArea/Panel/Contents/Buttons/Start
@onready var back_button: Button = $SafeArea/Panel/Contents/Buttons/Back
@onready var room_label: Label = $SafeArea/Panel/Contents/Header/Title
@onready var copy_button: Button = $SafeArea/Panel/Contents/Header/CopyCode

func _ready() -> void:
	NetworkManager.lobby_changed.connect(refresh)
	NetworkManager.status_changed.connect(_status_changed)
	ready_button.pressed.connect(_toggle_ready)
	start_button.pressed.connect(NetworkManager.start_game)
	back_button.pressed.connect(NetworkManager.disconnect_session)
	copy_button.pressed.connect(func() -> void: DisplayServer.clipboard_set(NetworkManager.room_code))
	_status_changed(NetworkManager.status)
	refresh()
	_focus_back.call_deferred()

func refresh() -> void:
	if not is_inside_tree():
		return
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var local_id := multiplayer.get_unique_id()
	for player in NetworkManager.players:
		var row := PLAYER_ROW.instantiate()
		rows.add_child(row)
		row.configure(player, player.peer_id == local_id)
	count_label.text = "%d / 4 players" % NetworkManager.players.size()
	room_label.text = "Lobby" if NetworkManager.room_code.is_empty() else "Room " + NetworkManager.room_code
	copy_button.visible = not NetworkManager.room_code.is_empty()
	var is_host := NetworkManager.state == NetworkManager.SessionState.HOST
	start_button.visible = is_host
	start_button.disabled = not NetworkManager.can_start_game()
	ready_button.visible = not is_host
	var local_player := NetworkManager.get_player(local_id)
	ready_button.disabled = local_player == null or NetworkManager.is_disconnecting
	ready_button.text = "Not Ready" if local_player != null and local_player.is_ready else "Ready"
	back_button.disabled = NetworkManager.is_disconnecting
	if NetworkManager.state == NetworkManager.SessionState.CONNECTING:
		hint.text = "Connecting... You can cancel and return to the menu."
	elif is_host:
		hint.text = "All players ready. You can start." if NetworkManager.can_start_game() else "Waiting for every player to be ready."
	else:
		hint.text = "Choose Ready when you are ready. Only the host starts the game."

func _toggle_ready() -> void:
	var player := NetworkManager.get_player(multiplayer.get_unique_id())
	if player != null:
		NetworkManager.set_local_ready(not player.is_ready)

func handle_back() -> void:
	NetworkManager.disconnect_session()

func _status_changed(message: String) -> void:
	status_label.text = message
	refresh()
func _focus_back() -> void:
	if is_inside_tree():
		back_button.grab_focus()
