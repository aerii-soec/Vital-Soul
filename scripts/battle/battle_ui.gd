extends VBoxContainer
## Command presentation. Requests always go through the authoritative controller.
@onready var controller: Node = get_node("../../../../Controller")
@onready var commands: HBoxContainer = $Controls/Commands
@onready var act_menu: Container = $Controls/ActMenu
var _act_menu_open: bool = false
var _act_font_size := 16
var _redaction_overlay: Control
var _redaction_at := -1
var _redaction_battle := -1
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
const RETRO_BUTTON := preload("res://scripts/ui/retro_button.gd")
func _ready() -> void:
	_hp_timer.one_shot = true
	_hp_timer.wait_time = 0.65
	add_child(_hp_timer)
	_hp_timer.timeout.connect(_refresh_roster)
	resized.connect(queue_redraw)
	_act_font_size = commands.get_child(BattleModel.Command.ACT).get_theme_font_size("font_size")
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
	$Controls/Menu.pressed.connect(func() -> void: get_tree().call_group("local_input_gate", "open_menu"))

func _draw() -> void:
	# Visual footer only; native container paths/input/authority stay unchanged.
	get_theme_stylebox("panel", "CompactPanel").draw(get_canvas_item(), Rect2(Vector2(-4, -4), size + Vector2(8, 8)))

func present(state: Dictionary) -> void:
	_state = state
	var sealed := bool(state.get("enemy_state",{}).get("act_command_disabled",false))
	if sealed and _redaction_battle != int(state.get("battle_id",-1)):
		_redaction_battle = int(state.battle_id)
		_redaction_at = Time.get_ticks_msec()
	if not sealed: _redaction_at = -1
	if is_instance_valid(_redaction_overlay): _redaction_overlay.show_redaction(sealed)
	_received_at = Time.get_ticks_msec()

	if not state.get("active", false):
		_feedback_battle = -1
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
		act_button.add_theme_font_size_override("font_size",11)
	else:
		act_button.text = "ACT"
		act_button.focus_mode = Control.FOCUS_ALL
		act_button.add_theme_font_size_override("font_size",_act_font_size)
	var order := [0,2,3] if sealed else [0,1,2,3]
	for index in range(order.size()):
		var button: Control = commands.get_child(order[index])
		button.focus_neighbor_left = button.get_path_to(commands.get_child(order[posmod(index - 1,order.size())]))
		button.focus_neighbor_right = button.get_path_to(commands.get_child(order[(index + 1) % order.size()]))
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

	$Log.text = (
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
		if not hints.is_empty(): $Log.text+=" | "+" / ".join(hints)
	# STEP 12.25
	if (
		bool(state.get("enemy_spareable", false))
		and phase != BattleModel.Phase.END
	):
		$Log.text += (
			("\n* %s steps aside. Choose MERCY." if state.get("enemy_state",{}).get("nim_battle",false) else "\n* %s no longer wants to fight. Choose MERCY.")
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
func _refresh_roster() -> void:
	if not _state.get("active", false): return
	var status: Array[String] = []
	for member in _state.members:
		var short_name := String(member.name).left(8)
		if String(member.name).length() > 8: short_name += "…"
		var suffix := " ✓" if member.command >= 0 else ""
		if int(_state.phase) == BattleModel.Phase.COMMAND_SELECTION and member.command == BattleModel.Command.GAMBLE and not member.get("gamble", {}).get("presentation_done", false):
			suffix = " …"
		if int(member.peer_id) == multiplayer.get_unique_id() and not _hp_timer.is_stopped():
			suffix = " %+d" % _hp_delta
		status.append("%s: %d HP%s" % [short_name, member.health, suffix])
	$Roster.text = "  ·  ".join(status)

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
	var clock_suffix := "" if _state.get("final_attack_active",false) else " | %.1fs" % remaining
	var text := "%s · HP %d · Turn %d · %s %.1fs" % [_state.enemy, _state.enemy_health, _state.turn, String(_state.phase_name).replace("_", " "), remaining] if int(_state.phase) != BattleModel.Phase.END else "%s · Battle ended" % _state.enemy
	if _state.get("final_attack_active", false): text = "%s | HP %d | FINAL ATTACK" % [_state.enemy, _state.enemy_health]
	if _state.get("enemy_path","") == "res://data/enemies/lance.tres":
		var pressure := clampi(roundi(float(_state.get("enemy_state",{}).get("pressure",0))),0,100)
		text = "%s | HP %d | P%d%s%s" % ["BREAKING POINT" if _state.get("final_attack_active",false) else "Lance",_state.enemy_health,pressure,clock_suffix," | GUARD" if int(_state.get("enemy_state",{}).get("guard_actions",0)) > 0 else ""]
	if _state.get("enemy_path","") == "res://data/enemies/yael.tres":
		var awake := clampi(roundi(float(_state.get("enemy_state",{}).get("awakening",0))),0,100)
		text = "Yael | HP %d | AWAKENING %d %s%s" % [_state.enemy_health,awake,BattleYael.LABELS[BattleYael.tier(awake)],clock_suffix]
	if _state.get("enemy_path","") in ["res://data/enemies/jherome.tres","res://data/enemies/jherome_pacifist.tres"]:
		if int(_state.phase) == BattleModel.Phase.START: text = "Jherome | THE CREATOR"
		elif _state.get("final_attack_active",false): text = "Jherome | THE FINAL SENTENCE"
		if _state.get("enemy_state",{}).get("route_variant","") == "pacifist": text = "Jherome | " + String(_state.enemy_state.get("peace_stage","OBSERVING")).replace("_"," ") + " | HOLDING BACK"
	if _state.get("enemy_path","") == "res://data/enemies/yhuan.tres":
		var tension := clampi(roundi(float(_state.get("enemy_state",{}).get("tension",0))),0,100)
		text = "Yhuan | HP %d | TENSION %d %s%s" % [_state.enemy_health,tension,BattleYhuan.LABELS[BattleYhuan.tier(tension)],clock_suffix]
	if _state.get("enemy_state",{}).get("nim_battle",false):
		var value := float(_state.enemy_state.get("convergence",0))
		text="Nim | HP %d | %s | C %d%%%s" % [_state.enemy_health,"FINAL ATTACK" if _state.get("final_attack_active",false) else String(_state.enemy_state.get("peace_stage","BLOCKED")),roundi(value),clock_suffix]
	if _state.get("enemy_state",{}).get("vital_battle",false):
		var state: Dictionary=_state.enemy_state
		var route_id:=String(state.vital_route)
		text="Vital | %s %d%%" % [BattleVital.meter_name(route_id),roundi(BattleVital.meter(state))]
		if route_id!="pacifist": text+=" | HP %d" % int(_state.enemy_health)
		if _state.get("final_attack_active",false): text+=" | FINAL"
	if $Phase.text != text: $Phase.text = text
func _choose(command: int) -> void:
	if _gate:
		return

	if command == BattleModel.Command.ACT and _state.get("enemy_state",{}).get("act_command_disabled",false): return
	if command == BattleModel.Command.ACT:
		AudioManager.play_event(&"ui_confirm")
		_open_act_menu()
		return

	AudioManager.play_event(&"battle_command")
	controller.submit_command(BattleModel.Command.MERCY if command==BattleModel.Command.DEFEND else command)
func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager.current_view().get("active",false): return
	if not _state.get("active", false): return
	if int(_state.phase) == BattleModel.Phase.DODGE and event.is_action_pressed("action") and not event.is_echo():
		if not _gate: controller.submit_battle_action()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("action"):
		var focused := get_viewport().gui_get_focus_owner()
		if not _gate and focused is Button and focused.get_parent() in [commands, act_menu] and not focused.disabled: focused.pressed.emit()
		get_viewport().set_input_as_handled()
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
	var pages := ceili(options.size() / 4.0)
	if paged: options = options.slice(page * 4,mini((page + 1) * 4,options.size()))

	for option in options:
		var button := Button.new()
		button.set_script(RETRO_BUTTON)
		button.theme_type_variation = &"PrimaryButton"
		button.add_to_group("semantic_audio")

		button.text = String(
			option.get("name", "ACT")
		)
		if paged:
			var captions := {"Laugh With Him":"Laugh\nWith Him","Question Him":"Question\nHim","Call the Bluff":"Call the\nBluff","Name the Real One":"Name the\nReal One","Get Serious":"Get\nSerious"}
			button.text = String(captions.get(button.text,button.text))
		if _state.get("enemy_state",{}).get("route_variant","") == "pacifist":
			button.text = button.text.replace("ASK ABOUT VITAL","ASK ABOUT\nVITAL").replace("WE CHOSE THEM","WE CHOSE\nTHEM").replace("WE'RE STILL HERE","WE'RE STILL\nHERE")
		if _state.get("enemy_state",{}).get("vital_battle",false):
			var words:=button.text.split(" ")
			if words.size()>1: button.text=words[0]+"\n"+" ".join(words.slice(1))
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = button.text
		button.add_theme_font_size_override("font_size", 14)

		button.custom_minimum_size = Vector2(
			80,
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
	back.theme_type_variation = &"QuietButton"

	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.custom_minimum_size = Vector2(
		80,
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
		more.custom_minimum_size = Vector2(56,44)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.pressed.connect(func() -> void: _open_act_menu((page + 1) % pages))
		act_menu.add_child(more)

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


func present_nim_frame(packet: Dictionary, elapsed: float) -> void:
	if not _state.get("enemy_state",{}).get("nim_battle",false) or int(_state.get("phase",0))!=BattleModel.Phase.DODGE: return
	var cue:=BattleNim.cue(packet,elapsed)
	var text:=cue if not cue.is_empty() else "%s. Lavender outlines warn." % String(packet.get("name","Dodge"))
	if $Log.text!=text: $Log.text=text
