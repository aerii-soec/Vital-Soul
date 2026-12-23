extends Button
## Pointer events go to the enclosing panel, including on this ornament.
enum InputKind { KEY, PAD, TOUCH }
var _kind := InputKind.KEY
var _key := ""
var _message := ""
var _bob := 0.0
var _pulse: Tween
var _typing := false
var _waiting := ""

func _ready() -> void:
	visibility_changed.connect(_refresh)
	resized.connect(queue_redraw)
	if OS.has_feature("mobile") or "--touch-controls" in OS.get_cmdline_user_args():
		_kind = InputKind.TOUCH
	elif not Input.get_connected_joypads().is_empty():
		_kind = InputKind.PAD
	_refresh()

func track(event: InputEvent) -> void:
	var kind := _kind
	if event is InputEventScreenTouch:
		kind = InputKind.TOUCH
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		kind = InputKind.PAD
	elif event is InputEventKey or (event is InputEventMouseButton and event.device != -1):
		kind = InputKind.KEY
	if kind != _kind:
		_kind = kind
		_refresh()

func present(typing: bool, waiting: String) -> void:
	_typing = typing
	_waiting = waiting
	_refresh()

func _binding() -> String:
	for event in InputMap.action_get_events("interact"):
		if event is InputEventKey and _kind == InputKind.KEY:
			var code: Key = event.keycode
			if code == KEY_NONE and DisplayServer.get_name() != "headless":
				code = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
			if code == KEY_NONE: code = event.physical_keycode
			return OS.get_keycode_string(code)
		if event is InputEventJoypadButton and _kind == InputKind.PAD:
			var buttons := ["A", "B", "X", "Y"]
			return buttons[event.button_index] if event.button_index in [0, 1, 2, 3] else event.as_text().get_slice(" (", 0)
	return ""

func _refresh() -> void:
	if _pulse != null: _pulse.kill()
	if not is_visible_in_tree(): return
	_bob = 0
	_key = "" if _kind == InputKind.TOUCH or not _waiting.is_empty() else _binding()
	_message = "Reveal" if _typing else "Continue"
	if _kind == InputKind.TOUCH: _message = "Tap to " + _message
	if not _waiting.is_empty(): _message = _waiting
	accessibility_name = _message
	if not _typing and _waiting.is_empty():
		_pulse = create_tween().set_loops()
		_pulse.tween_method(_move, 0.0, 2.0, 0.52).set_trans(Tween.TRANS_SINE)
		_pulse.tween_method(_move, 2.0, 0.0, 0.52).set_trans(Tween.TRANS_SINE)
	queue_redraw()

func _move(offset: float) -> void:
	_bob = roundf(offset)
	queue_redraw()

func _draw() -> void:
	var small := not _waiting.is_empty()
	var start := Vector2(size.x - 16 - MidnightUI.text_width(_message, small), roundf(size.y * 0.5))
	var color := MidnightUI.MUTED if _typing or small else MidnightUI.PAPER
	MidnightUI.caption(self, _message, start, color, small)
	if not _key.is_empty():
		var width := maxf(20, MidnightUI.text_width(_key, true) + 10)
		MidnightUI.draw_frame(self, Rect2(start - Vector2(width + 8, 10), Vector2(width, 20)), "keycap")
		MidnightUI.caption(self, _key, start - Vector2(8 + (width + MidnightUI.text_width(_key, true)) * 0.5, 0), color, true)
	if not _typing and _waiting.is_empty():
		for i in range(6):
			draw_rect(Rect2(size.x - 11 + i, start.y - 3 + _bob + i, 11 - i * 2, 1), MidnightUI.GOLD)
