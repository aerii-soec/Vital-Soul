extends Control
## Command presentation. Requests always go through the authoritative controller.
@onready var controller: Node = get_node("../../../../Controller")
@onready var commands: HBoxContainer = $Controls/Commands
@onready var act_menu: HBoxContainer = $Controls/ActMenu
var _act_menu_open: bool = false
var _act_capacity := 4
var _act_first := 0
var _compact_commands := false
var _redaction_overlay: Control
var _state: Dictionary = {"active": false}
var _gate: bool = true
var _shown_phase: int = -1
var _received_at: int = 0
var _clock: Timer
var _feedback_battle := -1
var _previous_hp := -1
var _previous_cap := 0
var _hp_delta := 0
var _hp_timer := Timer.new()
const RETRO_BUTTON := preload("res://scripts/ui/midnight_button.gd")
const UI = preload("res://scripts/ui/midnight_ui.gd")
const ARENA := preload("res://scripts/battle/battle_arena.gd")
const STATUS := preload("res://scripts/battle/battle_status.gd")
@onready var status: Control = $"../Status"
var _pages := MidnightPages.new()
var _local: Dictionary = {}
var _log_message := ""
var _target_ratio := 1.0
var _health_tween: Tween
var _ratio := 1.0:
	set(value):
		_ratio = value
		queue_redraw()


func _ready() -> void:
	_hp_timer.one_shot = true
	_hp_timer.wait_time = 0.65
	add_child(_hp_timer)
	_hp_timer.timeout.connect(_refresh_roster)
	$Soul.destination = $Soul.position
	$Phase.add_theme_color_override("font_color", UI.GOLD)
	$More.pressed.connect(_next_page)
	$More.tooltip_text = "Read the next page"
	resized.connect(_resize)
	_resize()
	_redaction_overlay = Control.new()
	_redaction_overlay.set_script(preload("res://scripts/ui/command_redaction.gd"))
	_redaction_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	commands.get_child(BattleModel.Command.ACT).add_child(_redaction_overlay)
	_redaction_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_redaction_overlay.show_redaction(false)
	set_process(false)
	set_process_unhandled_input(false)
	_clock = Timer.new()
	_clock.wait_time = 0.1
	_clock.timeout.connect(_update_phase_label)
	add_child(_clock)
	for index in range(commands.get_child_count()):
		commands.get_child(index).add_to_group("semantic_audio")
		commands.get_child(index).pressed.connect(_choose.bind(index))
	$Controls/PhaseAction.pressed.connect(func() -> void:
		if not _gate: controller.submit_battle_action())
	$Controls/Continue.pressed.connect(func() -> void:
		if not _gate: controller.close_battle())
	$Controls/Menu.add_to_group("semantic_audio")
	$Controls/Menu.pressed.connect(func() -> void: get_tree().call_group("local_input_gate", "open_menu"))

func _resize() -> void:
	if not is_node_ready() or size.x <= 0 or size.y <= 0: return
	var row := clampf(roundf(size.y * 0.34), 44, 60)
	var edge := clampf(roundf(size.x * 0.015), 8, 15)
	$Controls.position = Vector2(edge, size.y - row - 8)
	var available := size.x - edge * 2
	var width := floorf((available - 24) / 5)
	$Controls/Menu.custom_minimum_size.x = width
	if _act_menu_open:
		if _act_capacity != _page_capacity() and _state.get("act_options", []).size() > 5:
			# Keep the current ACT option on screen when rotating with a submenu open.
			var focus := get_viewport().gui_get_focus_owner()
			var anchor := _act_first
			if focus != null and focus.get_parent() == act_menu and focus.get_index() < act_menu.get_child_count() - 2:
				anchor += focus.get_index()
			_open_act_menu(floori(float(anchor) / _page_capacity()))
			return
		UI.fit_choices(act_menu, available - width - $Controls.get_theme_constant("separation"))
	$Controls.size = Vector2(available, row)
	_compact_commands = width < UI.text_width("GAMBLE") + 46
	for button: Button in commands.get_children() + [$Controls/Menu]:
		button.clip_text = true
		_command_font(button, _compact_commands or button.text == "REDACTED")
	$Controls/PhaseAction.custom_minimum_size.x = minf(228, size.x * 0.5)
	$More.position = Vector2(size.x - edge - 48, $Controls.position.y - 46)
	$More.size = Vector2(48, 44)
	$Log.position = Vector2(edge + 4, 31)
	_fit_log()
	_layout_status()
	queue_redraw()

func _command_font(button: Button, compact: bool) -> void:
	button.add_theme_font_override("font", UI.SMALL if compact else UI.FONT)
	button.add_theme_font_size_override("font_size", UI.DETAIL if compact else UI.TYPE)

func _layout_status() -> void:
	$Phase.size = Vector2(UI.text_width($Phase.text) + 2, 26)
	$Phase.position = Vector2(size.x - $Phase.size.x - 13, 1)
	var available: float = $Phase.position.x - 22.0
	var roster_size := UI.text_width($Roster.text, true)
	var left := minf(218.0, maxf(135, available - roster_size - 8))
	$Roster.position = Vector2(left, 1)
	$Roster.size = Vector2(available - left, 26)
	$Roster.clip_text = true
	$Roster.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _draw() -> void:
	UI.draw_frame(self, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(5, 27, size.x - 10, 1), UI.RULE)
	draw_rect(Rect2($Phase.position.x - 10, 6, 1, 15), UI.RULE)
	if _local.is_empty():
		UI.caption(self, "SPECTATING", Vector2(13, 14), UI.MUTED)
		return
	var hp := "%d HP" % int(_local.health)
	var hp_width := UI.text_width("%d HP" % int(_local.get("max_health", 25)))
	var start := 81 + hp_width
	UI.caption(self, "YOU", Vector2(34, 14), UI.PAPER)
	UI.caption(self, hp, Vector2(72, 14), UI.PAPER)
	var bar_width := minf(88, $Roster.position.x - start - 6)
	STATUS.gauge(self, Vector2(start, 11), bar_width, _ratio, UI.MINT)
	if not _hp_timer.is_stopped() and $Roster.text.is_empty():
		UI.caption(self, "%+d" % _hp_delta, Vector2(start + bar_width + 8, 14), UI.MINT if _hp_delta > 0 else UI.CORAL, true)

func _show_health(member: Dictionary, instant: bool) -> void:
	_local = member
	$Soul.visible = not member.is_empty()
	if member.is_empty(): return
	var slot := int(member.get("slot", 0))
	$Soul.identifier = str(slot + 1)
	$Soul.tint = ARENA.COLORS[slot % ARENA.COLORS.size()]
	$Soul.alive = int(member.health) > 0
	var maximum := maxi(1, int(member.get("max_health", 25)))
	if _previous_cap > 0: maximum = mini(maximum, _previous_cap)
	var target := clampf(float(member.health) / maximum, 0, 1)
	if instant or target != _target_ratio:
		if _health_tween != null: _health_tween.kill()
		_target_ratio = target
		if instant: _ratio = target
		else:
			_health_tween = create_tween()
			_health_tween.tween_property(self, "_ratio", target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _set_log(message: String) -> void:
	if message == _log_message: return
	_log_message = message
	_fit_log(true)

func _fit_log(reset := false) -> void:
	if size.x < 1 or size.y < 1: return
	var anchor := 0 if reset else _pages.starts[_pages.index]
	$Log.text = ""
	$Log.size = Vector2(size.x - 2 * $Log.position.x, $Controls.position.y - $Log.position.y - 3)
	_pages.reflow(_log_message, $Log, anchor)
	$More.visible = _pages.starts.size() > 1
	if $More.visible:
		$Log.size.x -= 54
		_pages.reflow(_log_message, $Log, anchor)
	_show_page()

func _show_page() -> void:
	$Log.text = _pages.page()
	$More.text = "%d/%d" % [_pages.index + 1, _pages.starts.size()]

func _next_page() -> void:
	_pages.index = (_pages.index + 1) % _pages.starts.size()
	_show_page()

func _nav() -> void:
	var row: Array[Button] = []
	for group in [commands, act_menu]:
		if group.visible:
			for button: Button in group.get_children():
				if not button.disabled: row.append(button)
	for button: Button in [$Controls/Continue, $Controls/Menu, $Controls/PhaseAction]:
		if button.visible and not button.disabled: row.append(button)
	for i in range(row.size()):
		var button := row[i]
		button.focus_neighbor_left = button.get_path_to(row[posmod(i - 1, row.size())])
		button.focus_neighbor_right = button.get_path_to(row[(i + 1) % row.size()])
		button.focus_neighbor_top = button.get_path_to($More) if $More.visible else NodePath()
		button.shortcut_in_tooltip = false
	if not row.is_empty(): $More.focus_neighbor_bottom = $More.get_path_to(row[0])

func present(state: Dictionary) -> void:
	_state = state
	status.present(state)
	var sealed := bool(state.get("enemy_state",{}).get("act_command_disabled",false))
	if is_instance_valid(_redaction_overlay): _redaction_overlay.show_redaction(sealed)
	_received_at = Time.get_ticks_msec()

	if not state.get("active", false):
		_feedback_battle = -1
		_shown_phase = -1
		_hp_timer.stop()
		if _health_tween != null: _health_tween.kill()
		_clock.stop()
		set_process(false)
		set_process_unhandled_input(false)
		return
	set_process_unhandled_input(true)

	var phase: int = state.phase
	$Controls.alignment = BoxContainer.ALIGNMENT_CENTER if phase == BattleModel.Phase.END else BoxContainer.ALIGNMENT_END

	if phase != _shown_phase:
		_gate = true
		_shown_phase = phase
	set_process(_gate)
	if phase == BattleModel.Phase.END: _clock.stop()
	elif _clock.is_stopped(): _clock.start()
	_update_phase_label()

	var local: Dictionary = {}
	var snap := _feedback_battle != int(state.battle_id) or _previous_cap != int(state.get("final_hp_cap", 0))
	for member in state.members:
		if int(member.peer_id) != multiplayer.get_unique_id(): continue
		local = member
		var hp := int(member.health)
		var cap := int(state.get("final_hp_cap", 0))
		var encounter := int(state.battle_id)
		if _feedback_battle != encounter or cap != _previous_cap:
			_hp_timer.stop()
		elif hp != _previous_hp:
			_hp_delta = hp - _previous_hp
			_hp_timer.start()
		_previous_hp = hp
		_previous_cap = cap
		_feedback_battle = encounter
		break
	_show_health(local, snap)
	_refresh_roster()

	$Controls/PhaseAction.visible = phase == BattleModel.Phase.DODGE and int(local.get("health",0)) > 0 and (int(local.get("resonance_mode",0)) == BattleSoulResonance.Mode.PHASE or BattleIllusions.enabled(state.get("attack",{})) or AudienceAttention.enabled(state.get("attack",{})) or BattleMomentum.enabled(state.get("attack",{})) or (BattleLance.enabled(state.get("attack",{})) and not BattleYael.enabled(state.get("attack",{}))))
	$Controls/PhaseAction.text = "ACTION: PHASED" if local.get("phased",false) else "ACTION: SOLID"
	if BattleIllusions.enabled(state.get("attack",{})):
		$Controls/PhaseAction.text = "ACTION: ANCHOR / FOCUS" if not local.get("focused",false) else "FOCUS ON / ANCHOR"
	if AudienceAttention.enabled(state.get("attack",{})): $Controls/PhaseAction.text = "STEAL / FOCUS"
	if BattleLance.enabled(state.get("attack",{})): $Controls/PhaseAction.text = "STABILIZE ANCHOR"
	if BattleJherome.enabled(state.get("attack",{})):
		$Controls/PhaseAction.visible = phase == BattleModel.Phase.DODGE and int(local.get("health",0)) > 0
		$Controls/PhaseAction.text = "ACTION"
	if BattleYhuan.enabled(state.get("attack",{})): $Controls/PhaseAction.text = "UNTANGLE"
	if BattleMomentum.enabled(state.get("attack",{})): $Controls/PhaseAction.text = "BRACE ON" if local.get("bracing",false) else "BRACE"
	if BattleVital.enabled(state.get("attack",{})):
		$Controls/PhaseAction.visible = phase==BattleModel.Phase.DODGE and int(local.get("health",0))>0
		$Controls/PhaseAction.text = "ACTION: ANCHOR"
	var can_choose: bool = (
		phase == BattleModel.Phase.COMMAND_SELECTION
		and not local.is_empty()
		and int(local.health) > 0
		and int(local.command) == -1
		and not state.get("enemy_state",{}).get("command_lock",false)
	)

	if (
		int(state.phase) != BattleModel.Phase.COMMAND_SELECTION
		or not can_choose
	):
		_act_menu_open = false
		act_menu.visible = false

	for index in range(commands.get_child_count()): commands.get_child(index).disabled=not can_choose
	var mercy_button:=commands.get_child(BattleModel.Command.DEFEND) as Button
	mercy_button.text="MERCY"
	mercy_button.disabled=not can_choose or not state.get("mercy_available",false)
	if state.get("enemy_state",{}).get("vital_route","")=="pacifist": commands.get_child(BattleModel.Command.FIGHT).disabled=true
	var act_button := commands.get_child(BattleModel.Command.ACT) as Button
	if sealed:
		act_button.disabled = true
		act_button.focus_mode = Control.FOCUS_NONE
		act_button.text = "REDACTED"
	else:
		act_button.text = "ACT"
		act_button.focus_mode = Control.FOCUS_ALL
	_command_font(act_button, sealed or _compact_commands)
	act_button.set("glyph", -1 if sealed else 1)
	commands.visible = (
		phase not in [BattleModel.Phase.END, BattleModel.Phase.DEATH, BattleModel.Phase.DODGE]
		and not _act_menu_open
	)

	if state.get("enemy_path","") == "res://data/enemies/jherome.tres" and not state.get("enemy_state",{}).get("opening_done",false): commands.hide()
	$Controls/Continue.visible = (
		phase == BattleModel.Phase.END
	)

	$Controls/Continue.disabled = (
		not multiplayer.is_server()
	)

	var message: String = (
		"Spectating this encounter."
		if local.is_empty()
		else "%s: amber marks warn. %s" % [String(state.get("attack", {}).get("name", "Dodge")),String(state.get("defend_hint","Timeout guard is temporary."))]
		if phase == BattleModel.Phase.DODGE
		else " / ".join(state.log)
	)

	if phase==BattleModel.Phase.DODGE and not local.is_empty():
		var gamble_status: Dictionary=local.get("gamble_status",{})
		var hints:=PackedStringArray()
		if int(gamble_status.get("guard",0))>0: hints.append("Guard %d" % int(gamble_status.guard))
		if float(gamble_status.get("speed",0))>0: hints.append("Speed+")
		if float(gamble_status.get("slow",0))>0: hints.append("Slow")
		if gamble_status.get("fragile",false): hints.append("Fragile")
		if int(gamble_status.get("fight_bonus",0))>0: hints.append("FIGHT +%d" % int(gamble_status.fight_bonus))
		if not hints.is_empty(): message+=" | "+" / ".join(hints)
	if (
		bool(state.get("enemy_spareable", false))
		and phase != BattleModel.Phase.END
	):
		message += (
			("\n* %s steps aside. Choose MERCY." if state.get("enemy_state",{}).get("nim_battle",false) else "\n* %s no longer wants to fight. Choose MERCY.")
			% String(state.get("enemy", "Enemy"))
		)

	if phase == BattleModel.Phase.END:
		message = "%s · %s" % [
			String(state.outcome).capitalize(),
			"Host chooses Continue."
			if not multiplayer.is_server()
			else "Continue returns to the room."
		]

	_set_log(message)
	_nav()
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return
	var ve09_line := String(state.get("ve09_line",""))
	if not ve09_line.is_empty() and not local.is_empty() and phase in [BattleModel.Phase.RESOLVE_PLAYER_ACTIONS, BattleModel.Phase.EVALUATE_RESULTS, BattleModel.Phase.DEATH]:
		$Log.text = ve09_line

	var focused := get_viewport().gui_get_focus_owner()

	if phase == BattleModel.Phase.DODGE:
		if focused != null and is_ancestor_of(focused):
			focused.release_focus()

	elif can_choose and (
		focused == null
		or not is_ancestor_of(focused)
	):
		for button: Button in commands.get_children():
			if not button.disabled:
				button.grab_focus.call_deferred()
				break

	elif (
		phase == BattleModel.Phase.END
		and multiplayer.is_server()
	):
		$Controls/Continue.grab_focus.call_deferred()

func _refresh_roster() -> void:
	if not _state.get("active", false): return
	var team: Array[String] = []
	for member in _state.members:
		var selected: bool = int(member.command) >= 0
		var suffix := "✓" if selected else ""
		if selected and int(member.command) == BattleModel.Command.GAMBLE and not member.get("gamble", {}).get("presentation_done", false):
			suffix = "…"
		if int(member.peer_id) == multiplayer.get_unique_id():
			if not _hp_timer.is_stopped() and _state.members.size() > 1: team.append("%+d" % _hp_delta)
			if selected and int(_state.phase) == BattleModel.Phase.COMMAND_SELECTION: team.append("YOU" + suffix)
			continue
		var nickname := String(member.name).left(6)
		team.append("%s %d%s" % [nickname, int(member.health), suffix])
	$Roster.text = " · ".join(team)
	_layout_status()
	queue_redraw()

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
	var phase := int(_state.phase)
	var label := String(_state.phase_name).replace("_", " ")
	match phase:
		BattleModel.Phase.START: label = "ENCOUNTER"
		BattleModel.Phase.RESOLVE_PLAYER_ACTIONS: label = "YOUR TURN"
		BattleModel.Phase.ENEMY_ATTACK: label = "ENEMY TURN"
		BattleModel.Phase.EVALUATE_RESULTS: label = "RESULTS"
		BattleModel.Phase.END: label = "BATTLE ENDED"
	if _state.get("final_attack_active", false): label = "FINAL ATTACK"
	if label != $Phase.text:
		$Phase.text = label
		_layout_status()
		queue_redraw()
	# The host has its own authoritative phase clock. Remote peers extrapolate
	# the last remaining time as before. Pausing solo freezes the host clock.
	var remaining := -1.0
	if phase in [BattleModel.Phase.COMMAND_SELECTION, BattleModel.Phase.DODGE]:
		if multiplayer.is_server():
			remaining = maxf(0, controller._duration() - controller._elapsed)
		else:
			remaining = maxf(0, float(_state.remaining) - (Time.get_ticks_msec() - _received_at) / 1000.0)
	status.show_time(remaining, bool(_state.get("final_attack_active", false)))

func _choose(command: int) -> void:
	if _gate or commands.get_child(command).disabled:
		return

	if command == BattleModel.Command.ACT and _state.get("enemy_state",{}).get("act_command_disabled",false): return
	if command == BattleModel.Command.ACT:
		AudioManager.play_event(&"battle_act")
		_open_act_menu()
		return

	# GAMBLE has its own cue when the host accepts and opens the reels.
	if command == BattleModel.Command.FIGHT: AudioManager.play_event(&"battle_command")
	elif command == BattleModel.Command.DEFEND: AudioManager.play_event(&"battle_mercy")
	controller.submit_command(BattleModel.Command.MERCY if command==BattleModel.Command.DEFEND else command)

func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager.current_view().get("active",false): return
	if not _state.get("active", false): return
	if event.is_action_pressed("ui_page_down") and $More.visible:
		_next_page()
		get_viewport().set_input_as_handled()
		return
	if int(_state.phase) == BattleModel.Phase.DODGE and event.is_action_pressed("action") and not event.is_echo():
		if not _gate: controller.submit_battle_action()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("action"):
		var focused := get_viewport().gui_get_focus_owner()
		if not _gate and focused is Button and is_ancestor_of(focused) and not focused.disabled: focused.pressed.emit()
		get_viewport().set_input_as_handled()

func _page_capacity() -> int:
	# Allow for Back, More and MENU alongside long two-line ACT names.
	return 3 if size.x < 570 else 4

func _open_act_menu(page: int = 0) -> void:
	if _state.get("enemy_state",{}).get("act_command_disabled",false): return
	_act_menu_open = true

	for child in act_menu.get_children():
		act_menu.remove_child(child)
		child.queue_free()

	var options: Array = _state.get(
		"act_options",
		[]
	)
	var paged := options.size() > 5
	_act_capacity = _page_capacity()
	_act_first = page * _act_capacity if paged else 0
	var pages := ceili(float(options.size()) / _act_capacity)
	if paged: options = options.slice(_act_first, _act_first + _act_capacity)

	for option in options:
		var button := Button.new()
		button.set_script(RETRO_BUTTON)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_to_group("semantic_audio")

		button.text = String(
			option.get("name", "ACT")
		)
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = button.text

		button.custom_minimum_size = Vector2(
			0,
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
	back.set_script(RETRO_BUTTON)
	back.clip_text = true

	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.custom_minimum_size = Vector2(
		0,
		44
	)

	back.pressed.connect(
		_close_act_menu
	)

	act_menu.add_child(back)
	if paged:
		var more := Button.new()
		more.set_script(RETRO_BUTTON)
		more.text = "More"
		more.clip_text = true
		more.custom_minimum_size = Vector2(0,44)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.pressed.connect(func() -> void: _open_act_menu((page + 1) % pages))
		act_menu.add_child(more)

	commands.visible = false
	act_menu.visible = true
	_resize()

	_nav()
	for button: Button in act_menu.get_children():
		if not button.disabled:
			button.grab_focus.call_deferred()
			break

func _close_act_menu() -> void:
	_act_menu_open = false

	act_menu.visible = false
	commands.visible = true

	_nav()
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

	AudioManager.play_event(&"ui_item_select")
	controller.submit_act(act_id)


func present_nim_frame(packet: Dictionary, elapsed: float) -> void:
	if not _state.get("enemy_state",{}).get("nim_battle",false) or int(_state.get("phase",0))!=BattleModel.Phase.DODGE: return
	var cue:=BattleNim.cue(packet,elapsed)
	var text:=cue if not cue.is_empty() else "%s. Lavender outlines warn." % String(packet.get("name","Dodge"))
	_set_log(text)
