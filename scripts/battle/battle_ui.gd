extends VBoxContainer
## Command presentation. Requests always go through the authoritative controller.
@onready var controller: Node = get_node("../../../../Controller")
@onready var commands: HBoxContainer = $Controls/Commands
@onready var act_menu: Container = $ActMenu
var _act_menu_open: bool = false
var _state: Dictionary = {"active": false}
var _gate: bool = true
var _shown_phase: int = -1
var _received_at: int = 0
var _clock: Timer
func _ready() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	_clock = Timer.new()
	_clock.wait_time = 0.1
	_clock.timeout.connect(_update_phase_label)
	add_child(_clock)
	for index in range(commands.get_child_count()):
		commands.get_child(index).add_to_group("semantic_audio")
		commands.get_child(index).pressed.connect(_choose.bind(index))
	$Controls/Continue.pressed.connect(func() -> void:
		if not _gate: controller.close_battle())
	$Controls/Menu.pressed.connect(func() -> void: get_tree().call_group("local_input_gate", "open_menu"))
func present(state: Dictionary) -> void:
	_state = state
	_received_at = Time.get_ticks_msec()

	if not state.get("active", false):
		_clock.stop()
		set_process(false)
		set_process_unhandled_input(false)
		return
	set_process_unhandled_input(true)

	var phase: int = state.phase

	if phase != _shown_phase:
		_gate = true
		_shown_phase = phase
	set_process(_gate)
	if phase == BattleModel.Phase.END: _clock.stop()
	elif _clock.is_stopped(): _clock.start()
	_update_phase_label()

	var local: Dictionary = {}
	var status: Array[String] = []

	for member in state.members:
		if int(member.peer_id) == multiplayer.get_unique_id():
			local = member

		var short_name: String = String(member.name).left(10)

		if String(member.name).length() > 10:
			short_name += "…"

		status.append(
			"%s: %d HP%s" % [
				short_name,
				member.health,
				" ✓" if member.command >= 0 else ""
			]
		)

	$Roster.text = "  ·  ".join(status)

	var can_choose := (
		phase == BattleModel.Phase.COMMAND_SELECTION
		and not local.is_empty()
		and int(local.health) > 0
		and int(local.command) == -1
	)

	if (
		int(state.phase) != BattleModel.Phase.COMMAND_SELECTION
		or not can_choose
	):
		_act_menu_open = false
		act_menu.visible = false

	for index in range(commands.get_child_count()):
		commands.get_child(index).disabled = (
			not can_choose
			or (
				index == BattleModel.Command.ITEM
				and int(local.get("items", 0)) <= 0
			)
		)

	commands.visible = (
		phase != BattleModel.Phase.END and phase != BattleModel.Phase.DODGE
		and not _act_menu_open
	)

	$Controls/Continue.visible = (
		phase == BattleModel.Phase.END
	)

	$Controls/Continue.disabled = (
		not multiplayer.is_server()
	)

	$Log.text = (
		"Spectating this encounter."
		if local.is_empty()
		else "Dodge the lights. DEFEND prevents damage this turn."
		if phase == BattleModel.Phase.DODGE
		else " / ".join(state.log)
	)

	# STEP 12.25
	if (
		bool(state.get("enemy_spareable", false))
		and phase != BattleModel.Phase.END
	):
		$Log.text += (
			"\n* %s no longer wants to fight."
			% String(state.get("enemy", "Enemy"))
		)

	if phase == BattleModel.Phase.END:
		$Log.text = "%s · %s" % [
			String(state.outcome).capitalize(),
			"Host chooses Continue."
			if not multiplayer.is_server()
			else "Continue returns to the room."
		]

	var focused := get_viewport().gui_get_focus_owner()

	if phase == BattleModel.Phase.DODGE:
		if focused != null and is_ancestor_of(focused):
			focused.release_focus()

	elif can_choose and (
		focused == null
		or not is_ancestor_of(focused)
	):
		commands.get_child(0).grab_focus.call_deferred()

	elif (
		phase == BattleModel.Phase.END
		and multiplayer.is_server()
	):
		$Controls/Continue.grab_focus.call_deferred()
func _process(_delta: float) -> void:
	if _gate:
		var pressed := false
		for action in ["interact", "action", "ui_accept"]:
			if Input.is_action_pressed(action): pressed = true
		if not pressed:
			_gate = false
			set_process(false)

func _update_phase_label() -> void:
	if not _state.get("active", false): return
	var remaining := maxf(0, float(_state.remaining) - (Time.get_ticks_msec() - _received_at) / 1000.0)
	var text := "%s · HP %d · Turn %d · %s %.1fs" % [_state.enemy, _state.enemy_health, _state.turn, String(_state.phase_name).replace("_", " "), remaining] if int(_state.phase) != BattleModel.Phase.END else "%s · Battle ended" % _state.enemy
	if $Phase.text != text: $Phase.text = text
func _choose(command: int) -> void:
	if _gate:
		return

	if command == BattleModel.Command.ACT:
		AudioManager.play_event(&"ui_confirm")
		_open_act_menu()
		return

	AudioManager.play_event(&"battle_command")
	controller.submit_command(command)
func _unhandled_input(event: InputEvent) -> void:
	if not _state.get("active", false): return
	if event.is_action_pressed("interact") or event.is_action_pressed("action"):
		var focused := get_viewport().gui_get_focus_owner()
		if not _gate and focused is Button and focused.get_parent() in [commands, act_menu] and not focused.disabled: focused.pressed.emit()
		get_viewport().set_input_as_handled()
func _open_act_menu() -> void:
	_act_menu_open = true

	for child in act_menu.get_children():
		act_menu.remove_child(child)
		child.queue_free()

	var options: Array = _state.get(
		"act_options",
		[]
	)

	for option in options:
		var button := Button.new()
		button.add_to_group("semantic_audio")

		button.text = String(
			option.get("name", "ACT")
		)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 14)

		button.custom_minimum_size = Vector2(
			100,
			44
		)

		button.disabled = not bool(
			option.get("enabled", false)
		)

		var act_id := StringName(
			option.get("id", "")
		)

		button.pressed.connect(
			_choose_act.bind(act_id)
		)

		act_menu.add_child(button)

	var back := Button.new()

	back.text = "Back"
	back.custom_minimum_size = Vector2(
		80,
		44
	)

	back.pressed.connect(
		_close_act_menu
	)

	act_menu.add_child(back)

	commands.visible = false
	act_menu.visible = true

	if act_menu.get_child_count() > 0:
		act_menu.get_child(0).grab_focus.call_deferred()
func _close_act_menu() -> void:
	_act_menu_open = false

	act_menu.visible = false
	commands.visible = true

	var act_button := commands.get_child(
		BattleModel.Command.ACT
	)

	if act_button is Button:
		act_button.grab_focus.call_deferred()
func _choose_act(
	act_id: StringName
) -> void:
	if _gate:
		return

	_act_menu_open = false
	act_menu.visible = false
	commands.visible = true

	AudioManager.play_event(&"battle_act")
	controller.submit_act(act_id)
