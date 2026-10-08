extends VBoxContainer
## Command presentation. Requests always go through the authoritative controller.
@onready var controller: Node = get_node("../../../../Controller")
@onready var commands: HBoxContainer = $Controls/Commands
var _state: Dictionary = {"active": false}
var _gate: bool = true
var _shown_phase: int = -1
var _received_at: int = 0
func _ready() -> void:
	for index in range(commands.get_child_count()): commands.get_child(index).pressed.connect(_choose.bind(index))
	$Controls/Continue.pressed.connect(func() -> void:
		if not _gate: controller.close_battle())
	$Controls/Menu.pressed.connect(func() -> void: get_tree().call_group("gameplay_navigation", "return_to_menu"))
func present(state: Dictionary) -> void:
	_state = state
	_received_at = Time.get_ticks_msec()
	if not state.get("active", false): return
	var phase: int = state.phase
	if phase != _shown_phase:
		_gate = true
		_shown_phase = phase
	var local: Dictionary = {}
	var status: Array[String] = []
	for member in state.members:
		if int(member.peer_id) == multiplayer.get_unique_id(): local = member
		var short_name: String = String(member.name).left(10)
		if String(member.name).length() > 10: short_name += "…"
		status.append("%s: %d HP%s" % [short_name, member.health, " ✓" if member.command >= 0 else ""])
	$Roster.text = "  ·  ".join(status)
	var can_choose := phase == BattleModel.Phase.COMMAND_SELECTION and not local.is_empty() and int(local.health) > 0 and int(local.command) == -1
	for index in range(commands.get_child_count()):
		commands.get_child(index).disabled = not can_choose or (index == BattleModel.Command.ITEM and int(local.get("items", 0)) <= 0)
	commands.visible = phase != BattleModel.Phase.END
	$Controls/Continue.visible = phase == BattleModel.Phase.END
	$Controls/Continue.disabled = not multiplayer.is_server()
	$Log.text = "Spectating this encounter." if local.is_empty() else "Practice dodge: no hazards yet." if phase == BattleModel.Phase.DODGE else " / ".join(state.log)
	if phase == BattleModel.Phase.END: $Log.text = "%s · %s" % [String(state.outcome).capitalize(), "Host chooses Continue." if not multiplayer.is_server() else "Continue returns to the room."]
	var focused := get_viewport().gui_get_focus_owner()
	if phase == BattleModel.Phase.DODGE:
		if focused != null and is_ancestor_of(focused): focused.release_focus()
	elif can_choose and (focused == null or not is_ancestor_of(focused)):
		commands.get_child(0).grab_focus.call_deferred()
	elif phase == BattleModel.Phase.END and multiplayer.is_server(): $Controls/Continue.grab_focus.call_deferred()
func _process(_delta: float) -> void:
	if _gate:
		var pressed := false
		for action in ["interact", "action", "ui_accept"]:
			if Input.is_action_pressed(action): pressed = true
		if not pressed: _gate = false
	if _state.get("active", false):
		var remaining := maxf(0, float(_state.remaining) - (Time.get_ticks_msec() - _received_at) / 1000.0)
		$Phase.text = "%s · HP %d · Turn %d · %s %.1fs" % [_state.enemy, _state.enemy_health, _state.turn, String(_state.phase_name).replace("_", " "), remaining] if int(_state.phase) != BattleModel.Phase.END else "%s · Battle ended" % _state.enemy
func _choose(command: int) -> void:
	if not _gate: controller.submit_command(command)
func _unhandled_input(event: InputEvent) -> void:
	if not _state.get("active", false): return
	if event.is_action_pressed("interact") or event.is_action_pressed("action"):
		var focused := get_viewport().gui_get_focus_owner()
		if not _gate and focused is Button and focused.get_parent() == commands and not focused.disabled: focused.pressed.emit()
		get_viewport().set_input_as_handled()
