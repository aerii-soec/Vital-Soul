extends Node
## Local presentation only. The effects mixer has no reference to the music players.
const LIBRARY: GameAudioLibrary = preload("res://audio/audio_library.tres")
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var effects := preload("res://scripts/audio/sfx_mixer.gd").new()
var _world_sound := preload("res://scripts/audio/world_sfx.gd").new()
var _last_button := -1000
var _focus_ticket := 0
var _hovered_id := 0
var _ending := ""
var _ending_tween: Tween
var _menu := true
var _battle := false
var _room_id := 0
var _room_music: AudioStream
var _room_ambience: AudioStream
var _battle_music: AudioStream
var _dialogue_key := ""
var _dialogue_active := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Local menu UI remains audible during offline pause.
	_music = _player("Music", "Music")
	_ambience = _player("Ambience", "Music")
	effects.name = "Effects"
	add_child(effects)
	effects.setup(LIBRARY)
	SaveManager.campaign_saved.connect(_saved)
	SaveManager.campaign_loaded.connect(_loaded)
	SaveManager.save_failed.connect(_failed)
	StoryManager.variable_changed.connect(_milestone)
	DialogueManager.presentation_changed.connect(_dialogue_changed)
	# Choice buttons can be replaced in the same frame. Connect while the
	# button is alive so no deferred callback receives a freed node.
	get_tree().node_added.connect(_attach_ui)
	get_tree().root.focus_exited.connect(effects.suspend.bind(true))
	get_tree().root.focus_entered.connect(effects.suspend.bind(false))

func _player(node_name: String, bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus
	add_child(player)
	return player

func play_event(event: StringName, gain_db := 0.0, pitch := 1.0) -> void:
	effects.play(event, gain_db, pitch)

func play_attack_event(event: StringName, gain_db: float = -10.0) -> void:
	# Emman's beats use a -12 dB reference. The catalog trims each sample
	# against that reference without changing the scheduler's accents.
	effects.play(event, gain_db + 12.0)

func stop_attack_effects() -> void:
	for id in effects.Catalog.EMMAN: effects.stop(id)

func stop_effects() -> void:
	effects.stop_all()

func footsteps(actor: CharacterBody2D, point: Vector2, moving: bool) -> void:
	if _battle or _menu or _room_id == 0: return
	_world_sound.step(actor, point, moving, effects)

func interaction(target: Node2D, accepted: bool) -> void:
	_world_sound.interact(target, accepted, effects)

func cross_room() -> void:
	_world_sound.cross(effects)

func puzzle(owner_node: Node2D, effect: StringName, at: Vector2) -> void:
	if not _battle and not _menu: _world_sound.puzzle(owner_node, effect, at, effects)

func _milestone(_scope: String, key: String, before: Variant, after: Variant, _player: String) -> void:
	if _battle or _menu or SaveManager.is_loading_campaign() or after is not bool or not after or before == true: return
	if key.ends_with("_route_unlocked") or key.ends_with("_truth_seen"):
		play_event(&"ui_notification")
	elif key.ends_with("_restored") or key.ends_with("_complete"):
		play_event(&"world_puzzle", -3.0)

func _saved() -> void:
	play_event(&"world_save")

func _loaded() -> void:
	play_event(&"world_load")

func _failed(_message: String) -> void:
	play_event(&"ui_error")

func show_menu() -> void:
	_world_sound.clear()
	effects.end_battle()
	clear_ending_audio()
	set_battle_silence(false)
	_menu = true
	_battle = false
	_room_id = 0
	_room_music = null
	_room_ambience = null
	_battle_music = null
	stop_effects()
	_refresh_tracks()

func enter_room(room: Node, music: AudioStream, ambience: AudioStream) -> void:
	_menu = false
	if room.get_instance_id() != _room_id: _world_sound.enter(room)
	_room_id = room.get_instance_id()
	_room_music = music
	_room_ambience = ambience
	var leaving := _room_exited.bind(_room_id)
	if not room.tree_exiting.is_connected(leaving): room.tree_exiting.connect(leaving, CONNECT_ONE_SHOT)
	_refresh_tracks()

func _room_exited(id: int) -> void:
	if id != _room_id: return
	_world_sound.clear()
	effects.stop_group("Footsteps")
	_room_id = 0
	# Room replacement includes a frame/network gap with no room in the tree.
	# Keep playback until enter_room() selects the destination's tracks or
	# show_menu() explicitly clears them, rather than stopping between rooms.

func present_battle(active: bool, track: AudioStream) -> void:
	if not active: set_battle_silence(false)
	if _battle and not active: effects.end_battle()
	if active != _battle:
		_world_sound.reset_steps()
		effects.stop_group("Footsteps")
	_battle = active
	if not active: stop_attack_effects()
	_battle_music = track if track != null else LIBRARY.default_battle_music
	_refresh_tracks()

func set_battle_silence(enabled: bool) -> void:
	# Local presentation envelope: keep the track playing at its current position.
	if is_instance_valid(_music): _music.volume_db = -80.0 if enabled else 0.0
	if enabled: stop_attack_effects()

func _refresh_tracks() -> void:
	var track := LIBRARY.menu_music if _menu else _battle_music if _battle and _battle_music != null else _room_music
	if not _ending.is_empty(): return
	_set_track(_music, track)
	_set_track(_ambience, _room_ambience if not _menu and not _battle else null)

func _set_track(player: AudioStreamPlayer, stream: AudioStream) -> void:
	if player.stream == stream: return # State snapshots must not restart music.
	# Separate instances of the same file still represent the same playing track.
	if player.stream != null and stream != null and not stream.resource_path.is_empty():
		if player.stream.resource_path == stream.resource_path: return
	player.stop()
	player.stream = stream
	if stream != null:
		player.play()
		for gate in get_tree().get_nodes_in_group("local_input_gate"):
			if gate.is_app_inactive(): player.stream_paused = true

func _dialogue_changed(view: Dictionary) -> void:
	var active := bool(view.get("active", false))
	var key := "%s:%s" % [view.get("session_id", ""), view.get("node_id", "")]
	if active and not _dialogue_active: play_event(&"dialogue_open")
	elif active and key != _dialogue_key: play_event(&"dialogue_advance")
	elif not active and _dialogue_active: play_event(&"dialogue_close")
	_dialogue_active = active
	_dialogue_key = key if active else ""

func _attach_ui(node: Node) -> void:
	if not node is BaseButton or node.is_in_group("sfx_preview"): return
	var button := node as BaseButton
	var pressed := _ui_pressed.bind(button)
	var focused := _ui_focused.bind(button)
	var input := _button_input.bind(button)
	if not button.pressed.is_connected(pressed): button.pressed.connect(pressed)
	if not button.focus_entered.is_connected(focused): button.focus_entered.connect(focused)
	if not button.gui_input.is_connected(input): button.gui_input.connect(input)
	var left := _mouse_exit.bind(button.get_instance_id())
	if not button.mouse_exited.is_connected(left): button.mouse_exited.connect(left)

func _mouse_exit(id: int) -> void:
	if _hovered_id == id: _hovered_id = 0

func _button_input(input: InputEvent, button: BaseButton) -> void:
	if not button.is_visible_in_tree(): return
	if not button.disabled:
		if input is InputEventMouseMotion and input.button_mask == 0 and not input.relative.is_zero_approx():
			if _hovered_id == button.get_instance_id(): return
			_hovered_id = button.get_instance_id()
			if not button.has_focus() and Time.get_ticks_msec() - _last_button >= 95:
				play_event(&"ui_focus")
		return
	if (input is InputEventMouseButton and input.button_index == MOUSE_BUTTON_LEFT and input.pressed
			or input is InputEventScreenTouch and input.pressed or input.is_action_pressed("ui_accept")):
		play_event(&"ui_disabled")

func _ui_pressed(button: BaseButton) -> void:
	_last_button = Time.get_ticks_msec()
	_focus_ticket += 1
	if button.disabled or button.is_in_group("semantic_audio"): return
	if button is OptionButton:
		play_event(&"ui_tab")
	elif button.toggle_mode:
		play_event(&"ui_on" if button.button_pressed else &"ui_off")
	elif button.has_meta("sfx"):
		play_event(StringName(button.get_meta("sfx")))
	elif button is Button:
		var label := String(button.text).strip_edges().to_lower()
		if label in ["cancel", "back", "return", "no"]: play_event(&"ui_cancel")
		elif label in ["resume", "close"]: play_event(&"ui_close")
		elif label in ["settings", "options", "credits", "controls"]: play_event(&"ui_tab")
		else: play_event(&"ui_confirm")
	else:
		play_event(&"ui_confirm")

func _ui_focused(button: BaseButton) -> void:
	if not button.is_visible_in_tree() or button.disabled: return
	# Mouse and touch already receive confirmation on release.
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return
	_focus_ticket += 1
	_focus_sound.call_deferred(_focus_ticket, weakref(button))

func _focus_sound(ticket: int, target: WeakRef) -> void:
	if ticket != _focus_ticket or Time.get_ticks_msec() - _last_button < 95: return
	var button := target.get_ref() as BaseButton
	if not button or not button.is_visible_in_tree() or not button.has_focus(): return
	play_event(&"ui_focus")

func set_cinematic_quiet(enabled: bool) -> void:
	# Local presentation duck; buses/user volume and room streams retain their assignments.
	if is_instance_valid(_ambience): _ambience.volume_db = -16.0 if enabled else 0.0


func set_battle_duck(enabled: bool) -> void:
	# Presentation gain only: preserve the stream and its playback position.
	if is_instance_valid(_music): _music.volume_db=-12.0 if enabled else 0.0

func present_ending_audio(ending: String, credits: bool = false) -> void:
	var key := ending + ("_credits" if credits else "")
	if _ending == key: return
	_ending = key
	if is_instance_valid(_ending_tween): _ending_tween.kill()
	stop_effects()
	_ending_tween=create_tween()
	_ending_tween.set_parallel(true)
	_ending_tween.tween_property(_music,"volume_db",-80.0,0.8)
	_ending_tween.tween_property(_ambience,"pitch_scale",0.5 if ending=="dead_pulse" else 1.0,2.5)
	_ending_tween.tween_property(_ambience,"volume_db",-80.0,3.0 if ending=="dead_pulse" else 0.8)
	await _ending_tween.finished
	if not is_inside_tree() or _ending != key: return
	_set_track(_ambience,null)
	if ending=="dead_pulse":
		_set_track(_music,null)
		return # No credits fanfare after DEAD PULSE.
	_set_track(_music,load("res://audio/music/Vital_Soul_Pacifist_Ending_Music_Box_Trimmed.ogg"))
	_music.volume_db=-8.0 if ending=="vital_soul" else -16.0
func clear_ending_audio() -> void:
	_ending=""
	if is_instance_valid(_ending_tween): _ending_tween.kill()
	if is_instance_valid(_music): _music.volume_db=0.0
	if is_instance_valid(_ambience):
		_ambience.volume_db=0.0
		_ambience.pitch_scale=1.0
	_refresh_tracks()
