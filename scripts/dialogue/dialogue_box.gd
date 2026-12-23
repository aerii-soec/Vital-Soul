extends CanvasLayer
## View/input only; all graph progress and choice validation live in the manager.
@onready var overlay: Control = $Root
@onready var panel: PanelContainer = $Root/SafeArea/Center/Panel
@onready var contents: VBoxContainer = $Root/SafeArea/Center/Panel/Margin/Contents
@onready var body: VBoxContainer = contents.get_node("Scroll/Body")
@onready var choices: VBoxContainer = body.get_node("Choices")
@onready var continue_button: Button = contents.get_node("Footer/Continue")
const ADVANCE_ICON := preload("res://ui/themes/icons/dropdown.svg")
var _tap_start := Vector2.ZERO
var _tap_armed := false
var _tap_touch_index := -1
var _view: Dictionary = {"active": false}
var _release_gate: bool = true
var _reveal: Timer
var _characters := 0.0

func _setting_changed(key: String, _value: Variant) -> void:
	if key == "text_speed" and overlay.visible: _configure_reveal(false)

func _configure_reveal(restart: bool) -> void:
	var text_label: Label = body.get_node("Text")
	if restart: _characters = 0
	if float(SaveManager.get_setting("text_speed", 0.0)) == 0:
		text_label.visible_characters = -1
		_characters = text_label.get_total_character_count()
		_reveal.stop()
	else:
		text_label.visible_characters = int(_characters)
		if _characters < text_label.get_total_character_count(): _reveal.start()
	_refresh_indicator()

func _refresh_indicator() -> void:
	continue_button.icon = ADVANCE_ICON if _reveal.is_stopped() else null

func _reveal_tick() -> void:
	var text_label: Label = body.get_node("Text")
	_characters += 40.0 * float(SaveManager.get_setting("text_speed", 0.0)) * _reveal.wait_time
	text_label.visible_characters = int(_characters)
	if _characters >= text_label.get_total_character_count():
		text_label.visible_characters = -1
		_reveal.stop()
		_refresh_indicator()

func _ready() -> void:
	_reveal = Timer.new()
	_reveal.wait_time = 1.0 / 30.0
	_reveal.timeout.connect(_reveal_tick)
	add_child(_reveal)
	SaveManager.setting_changed.connect(_setting_changed)
	$Root/SafeArea.safe_area_changed.connect(_resize.call_deferred)
	set_process(false)
	set_process_unhandled_input(false)
	DialogueManager.presentation_changed.connect(_present)
	continue_button.pressed.connect(_advance)
	continue_button.add_to_group("semantic_audio")
	body.get_node("Text").gui_input.connect(_on_text_input.bind(body.get_node("Text")))
	panel.gui_input.connect(_on_text_input.bind(panel))
	get_viewport().size_changed.connect(_resize)
	_present(DialogueManager.current_view())

func _present(view: Dictionary) -> void:
	if view == _view: return
	_view = view
	overlay.visible = view.get("active", false)
	set_process(overlay.visible and bool(view.get("can_control", false)))
	set_process_unhandled_input(overlay.visible)
	_release_gate = true
	_tap_armed = false
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	if not overlay.visible:
		_reveal.stop()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and overlay.is_ancestor_of(focused): focused.release_focus()
		return
	contents.get_node("Speaker").text = view.speaker
	contents.get_node("Speaker").visible = not String(view.speaker).strip_edges().is_empty()
	var new_text: bool = body.get_node("Text").text != view.text
	body.get_node("Text").text = view.text
	_configure_reveal(new_text)
	continue_button.visible = view.choices.is_empty()
	continue_button.disabled = not view.can_control
	var driver_name := "Player"
	var driver := NetworkManager.get_player(int(view.driver_peer))
	if driver != null: driver_name = driver.display_name
	contents.get_node("Footer/Hint").text = ("TAP TO CONTINUE" if OS.has_feature("mobile") else "E / ACTION") if view.can_control else "%s is choosing" % driver_name
	for item in view.choices:
		var button := Button.new()
		button.add_to_group("semantic_audio")
		button.text = item.text
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 44
		button.add_theme_font_size_override("font_size", 18)
		button.disabled = not view.can_control
		button.pressed.connect(_choose.bind(String(item.id)))
		choices.add_child(button)
	_resize()
	contents.get_node("Scroll").scroll_vertical = 0
	if view.can_control:
		if choices.get_child_count() > 0: choices.get_child(0).grab_focus.call_deferred()
		else: continue_button.grab_focus.call_deferred()

func _resize() -> void:
	var available: Vector2 = $Root/SafeArea.size
	var safe: MarginContainer = $Root/SafeArea
	available -= Vector2(safe.get_theme_constant("margin_left") + safe.get_theme_constant("margin_right"), safe.get_theme_constant("margin_top") + safe.get_theme_constant("margin_bottom"))
	var proportion := 0.52 if not _view.get("choices", []).is_empty() else 0.35
	panel.custom_minimum_size = Vector2(minf(600, available.x), minf(available.y, maxf(100, roundf(available.y * proportion))))

func _process(_delta: float) -> void:
	if _release_gate:
		for action in ["interact", "action", "cancel", "pause", "ui_accept"]:
			if Input.is_action_pressed(action): return
		_release_gate = false
		set_process(false)

func _advance() -> void:
	if not _release_gate and _view.get("can_control", false) and not _reveal.is_stopped():
		body.get_node("Text").visible_characters = -1
		_characters = body.get_node("Text").get_total_character_count()
		_reveal.stop()
		_refresh_indicator()
		return
	if not _release_gate and _view.get("active", false) and _view.can_control and _view.choices.is_empty():
		DialogueManager.request_step()

func _choose(id: String) -> void:
	if not _release_gate:
		AudioManager.play_event(&"choice_select")
		DialogueManager.request_step(id)

func _on_text_input(event: InputEvent, source: Control) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1: return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag): return
	var point: Vector2 = source.get_global_transform_with_canvas() * event.position
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if event is InputEventScreenDrag and event.index != _tap_touch_index: return
		if _tap_armed and point.distance_to(_tap_start) > 8: _tap_armed = false
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event is InputEventScreenTouch and _tap_armed and event.index != _tap_touch_index: return
		if event.pressed:
			_tap_start = point
			_tap_armed = true
			_tap_touch_index = event.index if event is InputEventScreenTouch else -1
		else:
			var tapped := _tap_armed and point.distance_to(_tap_start) <= 8
			_tap_armed = false
			if tapped and not (event is InputEventScreenTouch and event.canceled):
				_advance()
				get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not overlay.visible: return
	if event.is_action_pressed("cancel") or event.is_action_pressed("pause"):
		if not _release_gate and _view.can_control: DialogueManager.request_step("", true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or event.is_action_pressed("action"):
		if _view.choices.is_empty(): _advance()
		elif not _release_gate and _view.can_control:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and focused.get_parent() == choices: focused.pressed.emit()
		get_viewport().set_input_as_handled()
