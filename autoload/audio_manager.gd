extends Node
## Presentation only: no RPCs, gameplay mutation, frame polling or filename guessing.
const LIBRARY: GameAudioLibrary = preload("res://audio/audio_library.tres")
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _voice_index := 0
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
	DialogueManager.presentation_changed.connect(_dialogue_changed)
	get_tree().node_added.connect(_attach_ui.call_deferred)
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

func stop_effects() -> void:
	for voice in _voices: voice.stop()

func show_menu() -> void:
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
	_room_music = null
	_room_ambience = null
	_refresh_tracks()

func present_battle(active: bool, track: AudioStream) -> void:
	_battle = active
	_battle_music = track if track != null else LIBRARY.default_battle_music
	_refresh_tracks()

func _refresh_tracks() -> void:
	var track := LIBRARY.menu_music if _menu else _battle_music if _battle and _battle_music != null else _room_music
	_set_track(_music, track)
	_set_track(_ambience, _room_ambience if not _menu and not _battle else null)

func _set_track(player: AudioStreamPlayer, stream: AudioStream) -> void:
	if player.stream == stream: return # State snapshots must not restart music.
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
