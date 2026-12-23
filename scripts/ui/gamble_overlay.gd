extends Control
## The roll, effects, duration and end of the turn belong to the host. This
## layer only animates the received record, including a partially elapsed spin.
const UI := preload("res://scripts/ui/midnight_ui.gd")
const REEL := preload("res://scripts/ui/gamble_reel.gd")
@onready var controller: Node = $"../../Controller"
@onready var center: CenterContainer = $SafeArea/Center
@onready var panel: PanelContainer = $SafeArea/Center/Panel
@onready var content: VBoxContainer = panel.get_node("Content")
@onready var reels: HBoxContainer = content.get_node("Reels")
@onready var actions: HBoxContainer = content.get_node("Details/Actions")
@onready var spin: Button = actions.get_node("Spin")
@onready var back: Button = actions.get_node("Cancel")
@onready var outcome: Label = content.get_node("Outcome")
@onready var effects: Label = content.get_node("Details/Effects")
@onready var _fx := preload("res://scripts/ui/pixel_fx.gd").new()
var _record: Dictionary = {}
var _key := ""
var _finished_key := ""
var _received_at := 0
var _elapsed := 0.0
var _resolved_at := -1
var _stopped := 0
var _revealed := false
var _locked := false
var _spin_cued := false
var _pulse_at := -10.0
var _pulse_tint := Color.WHITE
var _turn := ""
var _time := ""
var _time_color := UI.GOLD

func _ready() -> void:
	theme = UI.skin()
	$Shade.color = Color(UI.INK, 0.72)
	panel.add_theme_stylebox_override("panel", theme.get_stylebox("modal", "PanelContainer"))
	var title: Label = content.get_node("Title")
	title.add_theme_color_override("font_color", UI.GOLD)
	title.draw.connect(_ornaments.bind(title))
	$"../SafeArea/Layout/Status".clock_changed.connect(_on_clock_changed)
	add_child(_fx)
	controller.state_changed.connect(_present)
	spin.pressed.connect(_spin)
	back.pressed.connect(_cancel)
	for button in [spin, back]:
		button.focus_neighbor_top = ^"."
		button.focus_neighbor_bottom = ^"."
		button.focus_next = button.focus_neighbor_right
		button.focus_previous = button.focus_neighbor_left
	_hide()

func _on_clock_changed(value: String, tint: Color) -> void:
	_time = value
	_time_color = tint
	if visible: content.get_node("Title").queue_redraw()

func _ornaments(title: Label) -> void:
	var y := floorf(title.size.y * 0.5)
	var half := floorf(title.size.x * 0.5)
	var edge := half - ceilf(UI.text_width(title.text) * 0.5) - 13
	var space := 0 if _time.is_empty() else 71
	if space > 0:
		UI.caption(title, _turn, Vector2(0, y), UI.PAPER, true)
		UI.caption(title, _time, Vector2(title.size.x - UI.text_width(_time), y), _time_color)
	for x in [space + 5, title.size.x - space - 6]:
		UI.diamond(title, Vector2(x, y), 5, UI.GOLD)
	for x in [space + 16, title.size.x - edge]:
		title.draw_rect(Rect2(x, y, edge - space - 16, 1), UI.RULE)

func _hide() -> void:
	hide()
	set_process(false)
	set_process_input(false)

func _present(state: Dictionary) -> void:
	var member: Dictionary = {}
	for candidate in state.get("members", []):
		if int(candidate.peer_id) == multiplayer.get_unique_id(): member = candidate
	var valid: bool = (
		state.get("active", false)
		and int(state.get("phase", 0)) in [BattleModel.Phase.COMMAND_SELECTION, BattleModel.Phase.RESOLVE_PLAYER_ACTIONS]
		and int(member.get("command", -1)) == BattleModel.Command.GAMBLE
		and int(member.get("health", 0)) > 0
	)
	var key := "%s:%s" % [state.get("battle_id", 0), state.get("turn", 0)]
	if not valid or key == _finished_key:
		_hide()
		return
	if key != _key:
		_key = key
		_resolved_at = -1
		_stopped = 0
		_revealed = false
		_locked = false
		_spin_cued = false
		_pulse_at = -10
		panel.modulate = Color.WHITE
		outcome.add_theme_color_override("font_color", UI.GOLD)
	_record = member.get("gamble", {})
	_elapsed = float(_record.get("elapsed", 0))
	_received_at = Time.get_ticks_msec()
	_turn = "TURN %d" % int(state.turn)
	content.get_node("Owner").text = "%s - one battle action, no currency" % String(member.get("name", "Player")).left(18)
	actions.visible = not _record.has("symbols")
	effects.anchor_bottom = 0 if actions.visible else 1
	effects.offset_bottom = 36 if actions.visible else 0
	effects.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	spin.disabled = _locked
	back.disabled = _locked
	if actions.visible:
		outcome.text = "READY"
		effects.text = "Three independent reels. Luck affects only you."
		for reel in reels.get_children(): reel.show_symbol("?")
	elif not _spin_cued:
		_spin_cued = true
		AudioManager.play_event(&"gamble_spin")
	if _record.get("resolved", false) and _resolved_at < 0: _resolved_at = _received_at
	var was_visible := visible
	show()
	set_process(not actions.visible)
	set_process_input(true)
	if not was_visible and actions.visible: spin.grab_focus.call_deferred()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var time := _elapsed + (now - _received_at) / 1000.0
	var duration := float(_record.get("duration", 1.5))
	var stopped := 0
	for i in range(3):
		var reel := reels.get_child(i)
		var deadline := duration * (0.38 + i * 0.18)
		if time >= deadline:
			var id := String(_record.symbols[i])
			var matched: bool = time >= duration * 0.83 and (_record.triple or id in _record.pairs)
			reel.show_symbol(id, true, matched)
			stopped += 1
		else:
			# Scroll whole pixels, slowing just before the staggered stops.
			var left := deadline - time
			reel.spin(i * 2.0 + time * 10.0 - 0.5 * pow(maxf(0, 1 - left / 0.2), 2))
	for i in range(_stopped, stopped):
		_pulse_at = time
		_pulse_tint = REEL.HUES.get(_record.symbols[i], Color.WHITE)
		var position_in_overlay := to_local_point(reels.get_child(i).get_global_rect().get_center())
		_fx.play(&"attack-glint", position_in_overlay, 0.75, _pulse_tint)
		AudioManager.play_event(&"gamble_reel_stop")
		AudioManager.play_event(&"gamble_negative" if _record.symbols[i] == "SKULL" else &"gamble_positive")
	_stopped = stopped
	panel.modulate = _pulse_tint.lightened(0.4).lerp(Color.WHITE, clampf((time - _pulse_at) * 6, 0, 1))
	if stopped < 3:
		outcome.text = "SPINNING"
		effects.text = "The host has locked this spin."
	elif time < duration * 0.83:
		outcome.text = "..."
	else:
		if not _revealed: _show_result()
		var age := time - duration * 0.83
		if _record.outcome == "BUST":
			var shake := roundf(sin(age * 100) * 2) if age < 0.18 else 0.0
			panel.position = ((center.size - panel.size) * 0.5).floor() + Vector2(shake, 0)
	if time >= duration + 0.8 or (_resolved_at >= 0 and now - _resolved_at >= 800):
		_finished_key = _key
		_hide()

func to_local_point(point: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * point

func _show_result() -> void:
	_revealed = true
	outcome.text = String(_record.outcome)
	var lines := PackedStringArray()
	for effect in _record.get("effects", []): lines.append(String(effect.get("text", "")))
	effects.text = "\n".join(lines)
	var burst := &"click-ripple"
	var event := &"gamble_pair" if not _record.get("pairs", []).is_empty() else &"gamble_positive"
	if _record.outcome == "JACKPOT":
		burst = &"star-burst-pickup"
		event = &"gamble_jackpot"
	elif _record.outcome == "BUST":
		outcome.add_theme_color_override("font_color", UI.RED)
		burst = &"death-poof"
		event = &"gamble_bust"
	elif _record.get("triple", false):
		event = &"gamble_triple"
	var origin := to_local_point(panel.get_global_rect().get_center())
	for side in [-1.0, 1.0]:
		_fx.play(burst, origin + Vector2(float(side) * (panel.size.x * 0.5 - 12), 0))
	AudioManager.play_event(event)

func _spin() -> void:
	if _record.has("symbols") or _locked: return
	_locked = true
	spin.disabled = true
	back.disabled = true
	controller.submit_gamble_spin()

func _cancel() -> void:
	if _record.has("symbols") or _locked: return
	controller.cancel_gamble_ready()

func _input(event: InputEvent) -> void:
	if not visible: return
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return
	if event.is_action_pressed("cancel"):
		_cancel()
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed("interact") or event.is_action_pressed("action")) and not event.is_echo():
		if back.has_focus(): _cancel()
		else: _spin()
		get_viewport().set_input_as_handled()
