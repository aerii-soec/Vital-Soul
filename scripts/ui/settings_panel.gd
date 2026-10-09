extends ScrollContainer
## Reused by the existing menu and the in-game local menu.
var _widgets: Dictionary = {}
var _syncing := false

func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	var contents := VBoxContainer.new()
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contents.add_theme_constant_override("separation", 6)
	add_child(contents)
	for entry in [["master_volume", "Master Volume"], ["music_volume", "Music Volume"], ["sfx_volume", "Sound Effects"], ["mobile_control_opacity", "Control Opacity"], ["mobile_control_size", "Control Size"]]:
		var key: String = entry[0]
		var row := VBoxContainer.new()
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 16)
		row.add_child(label)
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(240, 44)
		slider.min_value = 0.75 if key == "mobile_control_size" else 0.25 if key == "mobile_control_opacity" else 0.0
		slider.max_value = 1.5 if key == "mobile_control_size" else 1.0
		slider.step = 0.05
		row.add_child(slider)
		contents.add_child(row)
		_widgets[key] = [slider, label, entry[1]]
		slider.value_changed.connect(_slider_changed.bind(key))
	var speed := OptionButton.new()
	speed.custom_minimum_size.y = 48
	for title in ["Text Speed: Instant", "Text Speed: Slow", "Text Speed: Normal", "Text Speed: Fast"]: speed.add_item(title)
	speed.item_selected.connect(func(index: int) -> void: SaveManager.set_setting("text_speed", [0.0, 0.5, 1.0, 2.0][index]))
	contents.add_child(speed)
	_widgets["text_speed"] = speed
	var vibration := CheckButton.new()
	vibration.text = "Vibration (Android)"
	vibration.custom_minimum_size.y = 48
	vibration.disabled = not OS.has_feature("android")
	vibration.toggled.connect(func(enabled: bool) -> void: SaveManager.set_setting("vibration_enabled", enabled))
	contents.add_child(vibration)
	_widgets["vibration_enabled"] = vibration
	var reset := Button.new()
	reset.text = "Reset Settings to Defaults"
	reset.custom_minimum_size.y = 48
	reset.pressed.connect(SaveManager.reset_settings)
	contents.add_child(reset)
	SaveManager.setting_changed.connect(_setting_changed)
	SaveManager.profile_loaded.connect(_sync)
	_sync()

func _slider_changed(value: float, key: String) -> void:
	_update_label(key, value)
	if not _syncing: SaveManager.set_setting(key, value, true)

func _update_label(key: String, value: float) -> void:
	var entry: Array = _widgets[key]
	entry[1].text = "%s: %s" % [entry[2], "%.2f×" % value if key == "mobile_control_size" else "%d%%" % roundi(value * 100)]

func _setting_changed(_key: String, _value: Variant) -> void:
	_sync()

func _sync() -> void:
	_syncing = true
	for key in _widgets:
		var value: Variant = SaveManager.get_setting(key)
		if _widgets[key] is Array:
			_widgets[key][0].set_value_no_signal(float(value))
			_update_label(key, float(value))
		elif key == "text_speed":
			_widgets[key].select(0 if value == 0 else 1 if value < 1 else 2 if value < 2 else 3)
		else: _widgets[key].set_pressed_no_signal(bool(value))
	_syncing = false

func _exit_tree() -> void:
	SaveManager.flush_profile()

func focus_first() -> void:
	_widgets["master_volume"][0].grab_focus.call_deferred()
