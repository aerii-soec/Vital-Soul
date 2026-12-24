extends ScrollContainer
## Reused by the existing menu and the in-game local menu.
var _widgets: Dictionary = {}
var _syncing := false
var contents := VBoxContainer.new()
@export var embedded: bool = false
const RETRO_SLIDER := preload("res://scripts/ui/retro_slider.gd")

func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	if embedded:
		vertical_scroll_mode = SCROLL_MODE_DISABLED
		custom_minimum_size.y = 0
	else:
		var inset := StyleBoxEmpty.new()
		inset.content_margin_right = 6
		add_theme_stylebox_override("panel", inset)
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contents.add_theme_constant_override("separation", 8)
	add_child(contents)
	_section(contents, "AUDIO")
	for entry in [["master_volume", "Master Volume"], ["music_volume", "Music Volume"],
			["sfx_volume", "Sound Effects"], ["ui_volume", "Interface"], ["dialogue_volume", "Dialogue Blips"]]:
		_add_slider(contents, entry)
	var critical := CheckButton.new()
	critical.text = "Low HP pulse"
	critical.custom_minimum_size.y = 48
	critical.toggled.connect(func(enabled: bool) -> void: SaveManager.set_setting("critical_audio", enabled))
	contents.add_child(critical)
	_widgets["critical_audio"] = critical
	_section(contents, "GAMEPLAY")
	var speed := _choice(["Text Speed: Instant", "Text Speed: Slow", "Text Speed: Normal", "Text Speed: Fast"])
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
	_section(contents, "CONTROLS")
	var movement := _choice(["Movement: Joystick", "Movement: Pad"])
	movement.item_selected.connect(func(index: int) -> void:
		SaveManager.set_setting("mobile_control_type", "pad" if index == 1 else "joystick"))
	contents.add_child(movement)
	_widgets["mobile_control_type"] = movement
	for entry in [["mobile_control_opacity", "Control Opacity"], ["mobile_control_size", "Control Size"]]:
		_add_slider(contents, entry)
	var side := _choice(["Movement side: Left", "Movement side: Right"])
	side.item_selected.connect(func(index: int) -> void: SaveManager.set_setting("mobile_control_side","right" if index == 1 else "left"))
	contents.add_child(side)
	_widgets["mobile_control_side"] = side
	var reset := Button.new()
	reset.text = "Reset Settings to Defaults"
	reset.theme_type_variation = &"QuietButton"
	reset.custom_minimum_size.y = 48
	reset.pressed.connect(SaveManager.reset_settings)
	contents.add_child(reset)
	SaveManager.setting_changed.connect(_setting_changed)
	SaveManager.profile_loaded.connect(_sync)
	_sync()

func _choice(labels: Array[String]) -> OptionButton:
	var button := OptionButton.new()
	button.custom_minimum_size.y = 48
	# The popup rows need their own touch spacing in both menu themes.
	button.get_popup().add_theme_constant_override("v_separation", 26)
	for label in labels: button.add_item(label)
	return button

func _section(contents: VBoxContainer, title: String) -> void:
	contents.add_child(HSeparator.new())
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"SectionHeader"
	contents.add_child(label)

func _add_slider(contents: VBoxContainer, entry: Array) -> void:
	var key: String = entry[0]
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var heading := HBoxContainer.new()
	var label := Label.new()
	label.text = entry[1]
	label.add_theme_font_size_override("font_size", 16)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(label)
	var value_label := Label.new()
	value_label.theme_type_variation = &"SecondaryLabel"
	value_label.custom_minimum_size.x = 54
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(value_label)
	row.add_child(heading)
	var slider := HSlider.new()
	slider.set_script(RETRO_SLIDER)
	slider.custom_minimum_size = Vector2(0, 44)
	slider.min_value = 0.75 if key == "mobile_control_size" else 0.25 if key == "mobile_control_opacity" else 0.0
	slider.max_value = 1.5 if key == "mobile_control_size" else 1.0
	slider.step = 0.05
	row.add_child(slider)
	contents.add_child(row)
	_widgets[key] = [slider, value_label, entry[1]]
	slider.value_changed.connect(_slider_changed.bind(key))

func _slider_changed(value: float, key: String) -> void:
	_update_label(key, value)
	if not _syncing:
		SaveManager.set_setting(key, value, true)
		AudioManager.play_event(&"ui_slider")

func _update_label(key: String, value: float) -> void:
	var entry: Array = _widgets[key]
	entry[1].text = "%d%%" % roundi(value * 100)

func _setting_changed(_key: String, _value: Variant) -> void:
	_sync()

func _sync() -> void:
	_syncing = true
	for key in _widgets:
		var value: Variant = SaveManager.get_setting(key, SaveManager.SETTING_DEFAULTS.get(key))
		if _widgets[key] is Array:
			_widgets[key][0].set_value_no_signal(float(value))
			_update_label(key, float(value))
		elif key == "mobile_control_type":
			_widgets[key].select(1 if value == "pad" else 0)
		elif key == "mobile_control_side":
			_widgets[key].select(1 if value == "right" else 0)
		elif key == "text_speed":
			_widgets[key].select(0 if value == 0 else 1 if value < 1 else 2 if value < 2 else 3)
		else: _widgets[key].set_pressed_no_signal(bool(value))
	_syncing = false

func _exit_tree() -> void:
	SaveManager.flush_profile()

func focus_first() -> void:
	_focus_slider.call_deferred()

func _focus_slider() -> void:
	if is_visible_in_tree(): _widgets["master_volume"][0].grab_focus()
