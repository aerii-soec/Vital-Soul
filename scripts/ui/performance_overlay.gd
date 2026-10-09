extends CanvasLayer
## Developer-only cached statistics; no gameplay mutation, packet inspection or ping.
@onready var root: Control = $Root
@onready var stats: Label = $Root/SafeArea/Panel/Margin/Stats
@onready var timer: Timer = $Refresh

func _ready() -> void:
	SaveManager.profile_saved.connect(_refresh_setting)
	SaveManager.profile_loaded.connect(_refresh_setting)
	timer.timeout.connect(_update_stats)
	_refresh_setting()

func _refresh_setting() -> void:
	var enabled := OS.is_debug_build() and ("--performance-overlay" in OS.get_cmdline_user_args() or bool(SaveManager.get_setting("debug_performance", false)))
	root.visible = enabled
	if enabled:
		_update_stats()
		if timer.is_stopped(): timer.start()
	else: timer.stop()

func _update_stats() -> void:
	var world := get_tree().get_first_node_in_group("active_game_world")
	var room := "Menu"
	var party := NetworkManager.players.size()
	if is_instance_valid(world):
		var current: RoomController = world.get("current_room")
		if is_instance_valid(current): room = String(current.room_id)
		if not NetworkManager.is_session_active(): party = 1
	else:
		var navigation := get_tree().get_first_node_in_group("gameplay_navigation")
		if navigation != null:
			var container := navigation.get_node_or_null("World")
			if container != null and container.get_child_count() > 0 and container.get_child(0) is RoomController:
				room = String((container.get_child(0) as RoomController).room_id)
				party = 1
	var mode := "offline"
	if NetworkManager.is_session_active(): mode = "relay" if NetworkManager.transport_kind == "relay" else "direct"
	var battle_active := false
	var hazards := 0
	for controller in get_tree().get_nodes_in_group("battle_input"):
		if controller.is_active():
			battle_active = true
			var arena: Control = controller.get_parent().get_node("Screen/SafeArea/Layout/BattleArena")
			hazards = arena.get_active_hazard_count()
	var fps := Engine.get_frames_per_second()
	var interval := "--" if fps <= 0 else "%.1f" % (1000.0 / float(fps))
	var text := "FPS %d | interval %s ms\nCPU process %.2f ms\nPlayers %d | %s\nRoom %s\nBattle %s | hazards %d\nSceneTree nodes %d" % [fps, interval, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, party, mode, room, "yes" if battle_active else "no", hazards, get_tree().get_node_count()]
	if stats.text != text: stats.text = text
