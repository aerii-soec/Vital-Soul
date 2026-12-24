extends CanvasLayer
## Local pages are never dialogue steps. Only the driver can advance a graph or
## select an answer, and only once the final page has finished revealing.
const CHOICE := preload("res://scripts/ui/midnight_button.gd")
const EDGE := 15
const GAP := 6
@onready var overlay: Control = $Root
@onready var center: Control = $Root/SafeArea/Center
@onready var panel: PanelContainer = $Root/SafeArea/Center/Panel
@onready var contents: Control = $Root/SafeArea/Center/Panel/Contents
@onready var portrait: DialoguePortrait = contents.get_node("Portrait")
@onready var speaker: Label = contents.get_node("Speaker")
@onready var body: Control = contents.get_node("Body")
@onready var label: Label = body.get_node("Text")
@onready var footer: Control = contents.get_node("Footer")
@onready var choices: HBoxContainer = footer.get_node("Choices")
@onready var continue_button: Button = footer.get_node("Continue")
var _pages := MidnightPages.new()
var _view: Dictionary = {"active": false}
var _release_gate := true
var _tap_start := Vector2.ZERO
var _tap_armed := false
var _tap_reveals := false
var _tap_touch_index := -1
var _pressed_choice: Button
var _characters := 0.0
var _reveal := Timer.new()
# A repeating Timer can reach zero just before its next tick. Reading state
# changes only on a new page, explicit reveal, completion or close.
var _typing := false
var _fade: Tween
var _driver_name := ""
var _new_entry := false

var _speech_sfx := preload("res://scripts/audio/dialogue_sfx.gd").new()

func _ready() -> void:
	overlay.theme = MidnightUI.skin()
	panel.add_theme_stylebox_override("panel", overlay.theme.get_stylebox("dialogue", "PanelContainer"))
	speaker.add_theme_color_override("font_color", MidnightUI.GOLD)
	contents.draw.connect(_header)
	center.resized.connect(_resize)
	$Root/SafeArea.safe_area_changed.connect(_resize.call_deferred)
	_reveal.wait_time = 1.0 / 30.0
	_reveal.timeout.connect(_reveal_tick)
	add_child(_reveal)
	SaveManager.setting_changed.connect(_setting_changed)
	DialogueManager.presentation_changed.connect(_present)
	continue_button.pressed.connect(_advance)
	continue_button.add_to_group("semantic_audio")
	get_tree().root.focus_exited.connect(_cancel_tap)
	set_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	_present(DialogueManager.current_view())

func _present(view: Dictionary) -> void:
	if view == _view: return
	var opening := not overlay.visible
	_new_entry = opening or view.get("session_id") != _view.get("session_id") or view.get("node_id") != _view.get("node_id") or view.get("text") != _view.get("text")
	_view = view
	overlay.visible = view.get("active", false)
	portrait.present(view)
	if _new_entry or not overlay.visible: _speech_sfx.stop()
	_speech_sfx.speaker(portrait.actor, portrait.expression, opening)
	_release_gate = true
	_cancel_tap()
	set_process(overlay.visible)
	set_process_input(overlay.visible)
	set_process_unhandled_input(overlay.visible)
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	if not overlay.visible:
		_typing = false
		_reveal.stop()
		if _fade != null: _fade.kill()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and overlay.is_ancestor_of(focused): focused.release_focus()
		return
	if opening:
		panel.modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(panel, "modulate:a", 1.0, 0.13)
	speaker.text = String(view.get("speaker",""))
	speaker.visible = not speaker.text.strip_edges().is_empty()
	var driver := NetworkManager.get_player(int(view.driver_peer))
	_driver_name = driver.display_name.left(22) if driver != null else "Player"
	for item in view.choices:
		var button := Button.new()
		button.set_script(CHOICE)
		button.add_to_group("semantic_audio")
		button.text = item.text
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 44
		button.disabled = not view.can_control
		button.pressed.connect(_choose.bind(String(item.id)))
		choices.add_child(button)
	_resize()

func _resize() -> void:
	if not is_inside_tree() or not overlay.visible or center.size.x <= 0: return
	# Panel height depends on the font and the fixed slots, never on the
	# progressively revealed string or the visibility of a touch overlay.
	var viewport_width := get_viewport().get_visible_rect().size.x
	var middle := viewport_width * 0.5 - center.global_position.x
	var safe_width := 2.0 * minf(middle, center.size.x - middle)
	var width := floorf(minf(safe_width, viewport_width * 0.95))
	width -= fposmod(viewport_width - width, 2.0)
	var inner := width - 2 * EDGE
	var font := label.get_theme_font("font")
	var line := ceilf(font.get_height(label.get_theme_font_size("font_size")))
	var spacing := label.get_theme_constant("line_spacing")
	var head := 0.0
	if speaker.visible:
		var side := minf(DialoguePortrait.FRAME, clampf(floorf(inner / 6), 48, 64))
		portrait.size = Vector2.ONE * side
		portrait.position = Vector2(EDGE + 1, -roundf(side * 0.54))
		var indent := side + 11 if portrait.visible else 0.0
		speaker.position = Vector2(EDGE + indent + 17, 9)
		speaker.size = Vector2(inner - indent - 34, line)
		speaker.size.y = speaker.get_minimum_size().y
		# A fixed header slot prevents the panel jumping on speaker change.
		# The body below the overlap keeps its full measured width.
		head = maxf(speaker.size.y, portrait.get_rect().end.y - speaker.position.y) + GAP
	var foot := 24.0 if _view.choices.is_empty() else 44.0
	foot = maxf(foot, MidnightUI.fit_choices(choices, inner))
	var required := 16 + head + line * 2 + spacing + GAP + foot
	var height := maxf(required, clampf(roundf(center.size.y * 0.32), 106, 152))
	panel.size = Vector2(width, height)
	panel.position = Vector2(middle - width * 0.5, center.size.y - height)
	body.position = Vector2(EDGE, 9 + head)
	footer.position = Vector2(EDGE, height - foot - 7)
	footer.size = Vector2(inner, foot)
	body.size = Vector2(inner, footer.position.y - body.position.y - GAP)
	contents.queue_redraw()
	var start := 0 if _new_entry else _pages.starts[_pages.index]
	var read := 0.0 if _new_entry else start + _characters
	# Keep the last visible character (or the start of a newly opened page)
	# in view across a resize, even if the new page is much narrower.
	var anchor := maxi(start, int(read) - 1)
	_new_entry = false
	label.text = ""
	label.size = body.size
	_pages.reflow(_view.text, label, anchor)
	_set_page(maxf(0.0, read - _pages.starts[_pages.index]))

func _header() -> void:
	if not speaker.visible: return
	var y := roundf(speaker.position.y + speaker.get_line_height() * 0.5)
	var start := speaker.position.x + MidnightUI.text_width(speaker.text) + 9
	var end := contents.size.x - EDGE - 5
	MidnightUI.diamond(contents, Vector2(speaker.position.x - 12, y), 5, MidnightUI.GOLD)
	if end - start > 12: contents.draw_rect(Rect2(start, y, end - start - 8, 1), MidnightUI.RULE)
	MidnightUI.diamond(contents, Vector2(end, y), 4, MidnightUI.RULE)

func _setting_changed(key: String, _value: Variant) -> void:
	if key == "text_speed" and overlay.visible: _set_page(_characters)

func _set_page(revealed := 0.0) -> void:
	label.text = _pages.page()
	_characters = revealed
	if float(SaveManager.get_setting("text_speed", 0.0)) <= 0 or _characters >= label.get_total_character_count():
		_show_all()
	else:
		label.visible_characters = int(_characters)
		_typing = true
		_reveal.start()
		_refresh_indicator()

func _show_all() -> void:
	_typing = false
	_reveal.stop()
	_characters = label.get_total_character_count()
	label.visible_characters = -1
	_refresh_indicator()

func _reveal_tick() -> void:
	var start := int(_characters)
	_characters += 40.0 * float(SaveManager.get_setting("text_speed", 0.0)) * _reveal.wait_time
	label.visible_characters = int(_characters)
	if _characters >= label.get_total_character_count():
		_show_all()
		AudioManager.play_event(&"dialogue_complete")
	else:
		_speech_sfx.tick(label.text, start, int(_characters))

func _refresh_indicator() -> void:
	var ready_to_choose: bool = _pages.last() and not _typing and not _view.choices.is_empty()
	choices.visible = ready_to_choose
	continue_button.visible = not ready_to_choose
	var waiting: bool = _pages.last() and not _typing and not _view.can_control
	continue_button.disabled = waiting
	continue_button.present(_typing, _driver_name + " is choosing" if waiting else "")
	if ready_to_choose and _view.can_control and get_viewport().gui_get_focus_owner() not in choices.get_children():
		choices.get_child(0).grab_focus.call_deferred()

func _process(_delta: float) -> void:
	for action in ["interact", "action", "cancel", "pause", "ui_accept"]:
		if Input.is_action_pressed(action): return
	_release_gate = false
	set_process(false)

func _advance() -> void:
	if _release_gate or not overlay.visible: return
	_speech_sfx.stop()
	if _typing:
		_show_all()
		AudioManager.play_event(&"dialogue_complete")
	elif not _pages.last():
		AudioManager.play_event(&"dialogue_advance")
		_pages.advance()
		_set_page()
	elif _view.can_control and _view.choices.is_empty():
		DialogueManager.request_step()

func _choose(id: String) -> void:
	if _release_gate or not choices.is_visible_in_tree() or not _view.can_control: return
	AudioManager.play_event(&"choice_select")
	DialogueManager.request_step(id)

func _cancel_tap() -> void:
	_tap_armed = false
	_tap_touch_index = -1
	_pressed_choice = null

func _choice_at(point: Vector2) -> Button:
	if choices.is_visible_in_tree():
		for button: Button in choices.get_children():
			if button.get_global_rect().has_point(point): return button
	return null

func _input(event: InputEvent) -> void:
	if not overlay.visible: return
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input():
			_cancel_tap()
			return
	continue_button.track(event)
	# Own the real touch until release. A synthetic mouse press must never
	# reach the newly revealed choice or the following dialogue entry.
	if event is InputEventMouseButton and event.device == -1:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion:
		_pointer(event)
	elif event.is_action_pressed("interact") or event.is_action_pressed("action") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _release_gate or event.is_echo(): return
		if choices.visible:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and focused.get_parent() == choices: focused.pressed.emit()
		else:
			_advance()
		_release_gate = true
		set_process(overlay.visible)

func _pointer(event: InputEvent) -> void:
	var point: Vector2 = event.position
	var inside := panel.get_global_rect().has_point(point)
	if portrait.visible and portrait.get_global_rect().has_point(point): inside = true
	var mouse := event is InputEventMouseButton or event is InputEventMouseMotion
	var finger: int = -1 if mouse else event.index
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _tap_armed and finger == _tap_touch_index and point.distance_to(_tap_start) > 8: _cancel_tap()
		return
	if mouse and event.button_index != MOUSE_BUTTON_LEFT: return
	if _tap_armed and finger != _tap_touch_index: return
	if not inside and not _tap_armed: return
	get_viewport().set_input_as_handled()
	if event.pressed:
		if _release_gate or _tap_armed: return
		_tap_armed = true
		_tap_reveals = _typing
		_tap_start = point
		_tap_touch_index = finger
		_pressed_choice = _choice_at(point)
		if _pressed_choice != null and not _pressed_choice.disabled: _pressed_choice.grab_focus()
	else:
		var valid: bool = _tap_armed and inside and point.distance_to(_tap_start) <= 8 and not event.canceled
		var button := _pressed_choice
		_cancel_tap()
		if not valid or (_tap_reveals and not _typing): return
		if button != null and button == _choice_at(point) and not button.disabled: button.pressed.emit()
		elif button == null and not choices.visible: _advance()

func _unhandled_input(event: InputEvent) -> void:
	if not overlay.visible: return
	if event.is_action_pressed("cancel") or event.is_action_pressed("pause"):
		if not _release_gate and _view.can_control: DialogueManager.request_step("", true)
		get_viewport().set_input_as_handled()
