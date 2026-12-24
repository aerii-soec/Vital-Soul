extends Control
## Run this scene alone with F6. No reference from the title menu or gameplay.
const Catalog := preload("res://scripts/audio/sfx_catalog.gd")
const Reels := preload("res://scripts/audio/gamble_sfx.gd")
const TYPES := ["Combat", "Dialogue", "Environment", "Footsteps", "Gamble", "UI"]
const GOLD := Color("f5c568")
const PAPER := Color("f2ecd9")
var _category := OptionButton.new()
var _event := OptionButton.new()
var _variant := OptionButton.new()
var _gain := HSlider.new()
var _pitch := HSlider.new()
var _values := Label.new()
var _info := Label.new()
var _list := VBoxContainer.new()
var _ids: Array[StringName] = []
var _reels := Reels.new()
var _age := -1.0
var _preview_loop := &""
var _record := {"duration": 1.5, "outcome": "JACKPOT", "symbols": ["STAR", "STAR", "STAR"],
	"effects": [{"id": "full_heal"}], "triple": true, "pairs": []}

func _ready() -> void:
	set_process(false)
	if not OS.is_debug_build():
		queue_free()
		return
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_list)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
	_label(_list, "VITAL SOUL    /    SFX PREVIEW", GOLD)
	var row := _row()
	_combo(row, _category, 177)
	_combo(row, _event, 238)
	_combo(row, _variant, 112)
	for group in TYPES: _category.add_item(group)
	for key in Catalog.EVENTS:
		var id := String(key)
		if id.begins_with("boss_"): _category.add_item("Boss / " + id.trim_prefix("boss_"))
		if id.begins_with("step_"): _category.add_item("Steps / " + id.trim_prefix("step_"))
	_category.item_selected.connect(_select_category)
	_event.item_selected.connect(_select_event)
	_variant.item_selected.connect(_describe)
	_list.add_child(_info)
	_info.clip_text = true
	_info.modulate = PAPER
	row = _row()
	_label(row, "Gain")
	_slider(row, _gain, -30, 6, 1, 0)
	_label(row, "Pitch")
	_slider(row, _pitch, 0.5, 1.75, 0.01, 1)
	row.add_child(_values)
	_values.modulate = GOLD
	row = _row()
	_button(row, "Play / loop", _play)
	_button(row, "Stop", _stop)
	_button(row, "Stop all", _stop_all)
	_button(row, "GAMBLE spin", _spin)
	row = _row()
	_label(row, "Local HP")
	for hp in [30, 20, 10, 100]:
		_button(row, "%d%%" % hp, _health.bind(hp))
	_label(_list, "Loops follow the game mix. HP respects the Low HP pulse setting.", Color("a4b0cd"))
	_mix_changed(0)
	_select_category(0)

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	_list.add_child(row)
	row.add_theme_constant_override("separation", 8)
	return row

func _combo(row: Control, box: OptionButton, width: float) -> void:
	box.add_to_group("sfx_preview")
	box.fit_to_longest_item = false
	box.custom_minimum_size = Vector2(width, 38)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)

func _label(row: Control, value: String, tint := PAPER) -> void:
	var label := Label.new()
	label.text = value
	label.modulate = tint
	row.add_child(label)

func _button(row: Control, title: String, action: Callable) -> void:
	var button := Button.new()
	button.add_to_group("sfx_preview")
	button.text = title
	button.custom_minimum_size.y = 38
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	row.add_child(button)

func _slider(row: Control, slider: HSlider, low: float, high: float, step_size: float, initial: float) -> void:
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	slider.value_changed.connect(_mix_changed)

func _mix_changed(_value: float) -> void:
	_values.text = " %+.0f dB    %.2fx" % [_gain.value, _pitch.value]
	if _preview_loop != &"": AudioManager.effects.loop(_preview_loop, _gain.value, _pitch.value)

func _select_category(index: int) -> void:
	var title := _category.get_item_text(index)
	_ids.clear()
	_event.clear()
	for key in Catalog.EVENTS:
		var include: bool = Catalog.EVENTS[key][0] == title
		if title.begins_with("Boss / "):
			var name_key := title.trim_prefix("Boss / ")
			include = String(key) in ["boss_" + name_key, "warn_" + name_key, "wound_" + name_key]
			if name_key == "emman" and key in Catalog.EMMAN: include = true
		elif title.begins_with("Steps / "): include = String(key) == "step_" + title.trim_prefix("Steps / ")
		if include:
			_ids.append(key)
			_event.add_item(String(key))
	_select_event(0)

func _select_event(index: int) -> void:
	_variant.clear()
	var clips: Array = Catalog.SAMPLES[_ids[index]]
	for i in clips.size(): _variant.add_item("Take %d" % (i + 1))
	_describe(0)

func _describe(index: int) -> void:
	var key := _ids[_event.selected]
	var clip: AudioStream = Catalog.SAMPLES[key][index]
	_info.text = "%s    •    %.2fs    •    %s" % [Catalog.EVENTS[key][0], clip.get_length(), clip.resource_path.trim_prefix("res://audio/sfx/")]

func _play() -> void:
	_stop_all()
	var key := _ids[_event.selected]
	if key in AudioManager.effects.LOOP_IDS: _preview_loop = key
	AudioManager.effects.play(key, _gain.value, _pitch.value, Vector2.INF, _variant.selected)

func _stop() -> void:
	AudioManager.effects.stop(_ids[_event.selected])
	if _preview_loop != &"": AudioManager.effects.stop(_preview_loop)
	_preview_loop = &""

func _stop_all() -> void:
	_age = -1.0
	set_process(false)
	_preview_loop = &""
	_reels.close(false)
	AudioManager.effects.end_battle()
	AudioManager.stop_effects()

func _spin() -> void:
	_stop_all()
	_reels.begin({})
	_age = 0
	set_process(true)

func _health(hp: int) -> void:
	if _age >= 0 or _preview_loop != &"": _stop_all()
	AudioManager.effects.health(hp / 100.0)

func _process(delta: float) -> void:
	_age += delta
	var t := _age - 0.32
	if t < 0: return
	_reels.begin(_record)
	var stopped := 0
	for i in 3:
		if t >= _record.duration * (0.38 + i * 0.18): stopped += 1
	_reels.spin(_record, t, _record.duration, stopped)
	if t >= _record.duration * 0.83: _reels.reveal(_record, t >= _record.duration)
	if t > _record.duration + 0.8:
		_reels.close()
		_age = -1
		set_process(false)

func _exit_tree() -> void:
	if OS.is_debug_build() and is_instance_valid(AudioManager.effects): _stop_all()
