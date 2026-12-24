extends CanvasLayer
## One local menu/lifecycle owner. Never pauses a live multiplayer session.
const SETTINGS := preload("res://scenes/ui/settings_panel.tscn")
const RETRO_THEME := preload("res://ui/themes/vital_retro_theme.tres")
const RETRO_LAYOUT := preload("res://scripts/ui/retro_menu_layout.gd")
const RETRO_BUTTON := preload("res://scripts/ui/retro_button.gd")
var root: Control
var pages: VBoxContainer
var preferences: Control
var title: Label
var resume_button: Button
var _background := false
var _unfocused := false
var _suspended := false
var _paused_streams: Array[Dictionary] = []
var _owned_pause := false
var _last_back := -1000
var _last_haptic := -1000
var _focus_before: WeakRef
var _menu_actions: Array[Control] = []
var _save_button: Button
var _load_button: Button
var _state_timer: Timer
var _shell: ScrollContainer
var _subtitle: Label
var _safe: MarginContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("local_input_gate")
	root = ColorRect.new()
	root.color = Color(0.035, 0.043, 0.071, 0.6)
	root.theme = RETRO_THEME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var safe := MobileSafeArea.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(safe)
	_safe = safe
	_shell = ScrollContainer.new()
	_shell.set_script(RETRO_LAYOUT)
	_shell.theme_type_variation = &"MenuPanelScroll"
	_shell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_shell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shell.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shell.follow_focus = true
	safe.add_child(_shell)
	safe.safe_area_changed.connect(_fit_menu.call_deferred)
	get_viewport().size_changed.connect(_fit_menu.call_deferred)
	pages = VBoxContainer.new()
	pages.add_theme_constant_override("separation", 8)
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shell.add_child(pages)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pages.add_child(title)
	_subtitle = Label.new()
	_subtitle.theme_type_variation = &"SecondaryLabel"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pages.add_child(_subtitle)
	preferences = SETTINGS.instantiate()
	pages.add_child(preferences)
	resume_button = _button("Resume", _close_page)
	resume_button.add_to_group("semantic_audio")
	_menu_actions.append(_button("Settings", _show_settings))
	var save_row := HBoxContainer.new()
	pages.add_child(save_row)
	_menu_actions.append(save_row)
	_save_button = Button.new()
	_save_button.add_to_group("semantic_audio")
	_save_button.text = "Save"
	_save_button.set_script(RETRO_BUTTON)
	_save_button.theme_type_variation = &"QuietButton"
	_save_button.custom_minimum_size.y = 48
	_save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_button.pressed.connect(func() -> void: SaveManager.save_campaign())
	save_row.add_child(_save_button)
	_load_button = Button.new()
	_load_button.add_to_group("semantic_audio")
	_load_button.text = "Load"
	_load_button.set_script(RETRO_BUTTON)
	_load_button.theme_type_variation = &"QuietButton"
	_load_button.custom_minimum_size.y = 48
	_load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_button.pressed.connect(_load_campaign)
	save_row.add_child(_load_button)
	var divider := HSeparator.new()
	pages.add_child(divider)
	_menu_actions.append(divider)
	var leave := _button("Return to Menu", _leave)
	leave.theme_type_variation = &"QuietButton"
	_menu_actions.append(leave)
	_state_timer = Timer.new()
	_state_timer.wait_time = 0.25
	_state_timer.timeout.connect(_refresh_actions)
	add_child(_state_timer)
	root.hide()
	SaveManager.setting_changed.connect(_setting_changed)
	SaveManager.profile_loaded.connect(_apply_audio)
	NetworkManager.session_ended.connect(_session_ended)
	get_tree().root.focus_exited.connect(func() -> void: _set_focus(false))
	get_tree().root.focus_entered.connect(func() -> void: _set_focus(true))
	_apply_audio()

func _show_settings() -> void:
	preferences.show()
	for control in _menu_actions: control.hide()
	title.text = "Settings"
	_subtitle.hide()
	resume_button.text = "Back"
	preferences.focus_first()
	_fit_menu()

func _fit_menu() -> void:
	if _shell == null or preferences == null: return
	_shell.set_page_width(480 if preferences.visible else 360)
	var available := _safe.size.y - _safe.get_theme_constant("margin_top") - _safe.get_theme_constant("margin_bottom")
	_shell.custom_minimum_size.y = minf(336 if preferences.visible else 332, maxf(0, available))

func _refresh_actions() -> void:
	_save_button.disabled = not SaveManager.can_save_campaign()
	_load_button.disabled = not SaveManager.can_save_campaign() or not SaveManager.has_campaign_save()

func _load_campaign() -> void:
	_load_button.disabled = true
	# Room restoration uses ordinary scene callbacks; unpause before awaiting it.
	var was_paused := _owned_pause
	if _owned_pause:
		get_tree().paused = false
		_owned_pause = false
	var loaded: bool = await SaveManager.load_campaign()
	if loaded: close_menu()
	else:
		if was_paused and not NetworkManager.is_session_active() and _has_world():
			get_tree().paused = true
			_owned_pause = true

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.set_script(RETRO_BUTTON)
	button.theme_type_variation = &"PrimaryButton"
	button.text = text
	button.custom_minimum_size.y = 48
	button.pressed.connect(callback)
	pages.add_child(button)
	return button

func blocks_input() -> bool:
	return root.visible or _background or _unfocused

func is_app_inactive() -> bool:
	return _background or _unfocused

func _has_world() -> bool:
	return get_parent().get_node("World").get_child_count() > 0

func open_menu() -> void:
	if root.visible: return
	AudioManager.play_event(&"ui_open")
	var in_battle := get_tree().get_nodes_in_group("battle_input").any(func(view: Node) -> bool: return view.is_active())
	_shell.theme = MidnightUI.skin() if in_battle else null
	title.add_theme_font_size_override("font_size", MidnightUI.TYPE if in_battle else 22)
	_subtitle.theme_type_variation = &"Detail" if in_battle else &"SecondaryLabel"
	if in_battle: title.add_theme_color_override("font_color", MidnightUI.GOLD)
	else: title.remove_theme_color_override("font_color")
	var focus := get_viewport().gui_get_focus_owner()
	_focus_before = weakref(focus) if focus != null else null
	if focus != null: focus.release_focus()
	root.show()
	preferences.hide()
	for control in _menu_actions: control.show()
	_refresh_actions()
	_state_timer.start()
	title.text = "LOCAL MENU" if NetworkManager.is_session_active() else "PAUSED"
	_subtitle.text = "Online play continues." if NetworkManager.is_session_active() else "Solo play is paused."
	_subtitle.show()
	resume_button.text = "Resume"
	_fit_menu()
	_release_input()
	if not NetworkManager.is_session_active() and _has_world() and not get_tree().paused:
		_owned_pause = true
		get_tree().paused = true
	resume_button.grab_focus()

func _close_page() -> void:
	if preferences.visible:
		AudioManager.play_event(&"ui_cancel")
		preferences.hide()
		for control in _menu_actions: control.show()
		title.text = "LOCAL MENU" if NetworkManager.is_session_active() else "PAUSED"
		_subtitle.text = "Online play continues." if NetworkManager.is_session_active() else "Solo play is paused."
		_subtitle.show()
		resume_button.text = "Resume"
		_fit_menu()
		SaveManager.flush_profile()
		resume_button.grab_focus()
		return
	close_menu()

func close_menu() -> void:
	if root.visible: AudioManager.play_event(&"ui_close")
	root.hide()
	_state_timer.stop()
	if _owned_pause:
		get_tree().paused = false
		_owned_pause = false
	_release_input()
	if _focus_before != null:
		_restore_focus.call_deferred(_focus_before)
	_focus_before = null
	get_parent().refresh_gameplay_controls()

func _restore_focus(previous: WeakRef) -> void:
	# Return to Menu can detach the whole world during this frame.
	var focus := previous.get_ref() as Control
	if is_inside_tree() and not root.visible and is_instance_valid(focus) and focus.is_visible_in_tree():
		focus.grab_focus()

func _leave() -> void:
	close_menu()
	get_parent().return_to_menu()

func _session_ended(_reason: String) -> void:
	close_menu()

func request_back() -> void:
	# Ignore duplicate Android notifications for the same physical gesture.
	var now := Time.get_ticks_msec()
	if now - _last_back < 200: return
	_last_back = now
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		focus.release_focus()
		DisplayServer.virtual_keyboard_hide()
		return
	if root.visible:
		_close_page()
		return
	var screen_root := get_parent().get_node("Screens/Root")
	if screen_root.get_child_count() > 0:
		var screen := screen_root.get_child(0)
		if screen.has_method("handle_back"): screen.handle_back()
		return
	if DialogueManager.current_view().get("active", false):
		for sequence in get_tree().get_nodes_in_group("world_sequence_input"):
			if sequence.active:
				open_menu()
				return
		if DialogueManager.current_view().get("can_control", false): DialogueManager.request_step("", true)
		return
	for feedback in get_tree().get_nodes_in_group("interaction_feedback"):
		if feedback.panel.visible:
			feedback.close_message()
			return
	if _has_world(): open_menu() # Choices/battles are never cancelled by Back.

func _input(event: InputEvent) -> void:
	if root.visible and (event.is_action_pressed("pause") or event.is_action_pressed("cancel")):
		request_back()
		get_viewport().set_input_as_handled()
	elif blocks_input() and (event.is_action("interact") or event.is_action("action")):
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo() and _has_world():
		request_back()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if not is_node_ready(): return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST: request_back()
		NOTIFICATION_APPLICATION_FOCUS_OUT: _set_focus(false)
		NOTIFICATION_APPLICATION_FOCUS_IN: _set_focus(true)
		NOTIFICATION_APPLICATION_PAUSED:
			_background = true
			_suspend()
		NOTIFICATION_APPLICATION_RESUMED:
			_background = false
			_resume()

func _set_focus(focused: bool) -> void:
	if _unfocused == not focused: return
	_unfocused = not focused
	if focused: _resume()
	else: _suspend()

func _suspend() -> void:
	if _suspended: return # Focus-out and background may describe the same event.
	_suspended = true
	AudioManager.stop_effects()
	if OS.has_feature("android"): Input.vibrate_handheld(0)
	_release_input()
	SaveManager.save_at_lifecycle_boundary()
	if _has_world(): open_menu()
	_apply_audio()
	_pause_audio_streams()

func _resume() -> void:
	if _background or _unfocused: return
	_suspended = false
	_release_input()
	_apply_audio()
	for entry in _paused_streams:
		var player: Node = entry.reference.get_ref()
		if is_instance_valid(player): player.stream_paused = entry.was_paused
	_paused_streams.clear()
	NetworkManager.check_connection_after_resume()
	get_parent().refresh_gameplay_controls()

func _release_input() -> void:
	get_tree().call_group("local_touch_controls", "release_controls")
	get_tree().call_group("battle_mobile_view", "reset_dodge_touch")
	get_tree().call_group("local_network_input", "stop_local_input")
	get_tree().call_group("battle_input", "stop_local_input")
	for action in ["move_up", "move_down", "move_left", "move_right", "interact", "action", "pause", "cancel"]:
		Input.action_release(action)
	get_parent().refresh_gameplay_controls()

func _setting_changed(key: String, _value: Variant) -> void:
	if key.ends_with("_volume"): _apply_audio()
	if key == "vibration_enabled" and not bool(_value) and OS.has_feature("android"): Input.vibrate_handheld(0)

func _apply_audio() -> void:
	for entry in [["Master", "master_volume"], ["Music", "music_volume"], ["SFX", "sfx_volume"]]:
		var bus := AudioServer.get_bus_index(entry[0])
		if bus < 0: continue
		var volume := float(SaveManager.get_setting(entry[1], 1.0))
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
		AudioServer.set_bus_mute(bus, volume == 0 or (entry[0] == "Master" and (_background or _unfocused)))
func _pause_audio_streams() -> void:
	# Preserve prior pause state; personal volume changes never unpause a stream.
	for class_type in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for player in get_tree().root.find_children("*", class_type, true, false):
			_paused_streams.append({"reference": weakref(player), "was_paused": player.stream_paused})
			player.stream_paused = true

func damage_haptic() -> void:
	if not OS.has_feature("android") or blocks_input() or not bool(SaveManager.get_setting("vibration_enabled", true)): return
	if Time.get_ticks_msec() - _last_haptic < 200: return
	_last_haptic = Time.get_ticks_msec()
	Input.vibrate_handheld(40)
