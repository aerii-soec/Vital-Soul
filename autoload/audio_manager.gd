extends Node
## Presentation only: no RPCs, gameplay mutation, frame polling or filename guessing.
const LIBRARY: GameAudioLibrary = preload("res://audio/audio_library.tres")
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _voice_index := 0
var _attack_voices: Array[AudioStreamPlayer] = []
var _attack_voice_index := 0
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
var _last_focus := -1000

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Local menu UI remains audible during offline pause.
	_music = _player("Music", "Music")
	_ambience = _player("Ambience", "Music")
	for index in range(4): _voices.append(_player("Effect%d" % index, "SFX"))
	# A bounded pool keeps layered attacks from cutting off dialogue/UI effects.
	for index in range(4): _attack_voices.append(_player("AttackEffect%d" % index, "SFX"))
	DialogueManager.presentation_changed.connect(_dialogue_changed)
	# Choice buttons can be replaced in the same frame. Connect while the
	# button is alive so no deferred callback receives a freed node.
	get_tree().node_added.connect(_attach_ui)
	get_tree().root.focus_exited.connect(stop_effects)

func _player(node_name: String, bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus
	add_child(player)
	return player

func play_event(event: StringName) -> void:
	var stream: AudioStream = LIBRARY.get(String(event)) as AudioStream
	if stream == null: return
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.is_app_inactive(): return
	var player := _voices[_voice_index]
	_voice_index = (_voice_index + 1) % _voices.size()
	player.stop()
	player.stream = stream
	player.play()

func play_attack_event(event: StringName, gain_db: float = -10.0) -> void:
	var stream: AudioStream = LIBRARY.get(String(event)) as AudioStream
	if stream == null: return
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.is_app_inactive(): return
	var player := _attack_voices[_attack_voice_index]
	_attack_voice_index = (_attack_voice_index + 1) % _attack_voices.size()
	player.stop()
	player.stream = stream
	player.volume_db = gain_db
	player.play()

func stop_attack_effects() -> void:
	for voice in _attack_voices: voice.stop()

func stop_effects() -> void:
	for voice in _voices: voice.stop()
	stop_attack_effects()

func show_menu() -> void:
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
	_room_id = room.get_instance_id()
	_room_music = music
	_room_ambience = ambience
	room.tree_exiting.connect(_room_exited.bind(_room_id), CONNECT_ONE_SHOT)
	_refresh_tracks()

func _room_exited(id: int) -> void:
	if id != _room_id: return
	_room_id = 0
	# Room replacement includes a frame/network gap with no room in the tree.
	# Keep playback until enter_room() selects the destination's tracks or
	# show_menu() explicitly clears them, rather than stopping between rooms.

func present_battle(active: bool, track: AudioStream) -> void:
	if not active: set_battle_silence(false)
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
	if not is_instance_valid(node) or not node is BaseButton: return
	var pressed := _ui_pressed.bind(node)
	var focused := _ui_focused.bind(node)
	if not node.pressed.is_connected(pressed): node.pressed.connect(pressed)
	if not node.focus_entered.is_connected(focused): node.focus_entered.connect(focused)

func _ui_pressed(button: BaseButton) -> void:
	if button.is_visible_in_tree() and not button.disabled and not button.is_in_group("semantic_audio"):
		play_event(&"ui_confirm")

func _ui_focused(button: BaseButton) -> void:
	if not button.is_visible_in_tree() or button.disabled or Time.get_ticks_msec() - _last_focus < 80: return
	_last_focus = Time.get_ticks_msec()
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
