extends Node
## AudioManager's local SFX voices. No music players or gameplay RNG here.
const Catalog := preload("res://scripts/audio/sfx_catalog.gd")
const SHARED := 12
const SPATIAL := 4
const GROUP_CAP := {"UI": 3, "Dialogue": 2, "Footsteps": 2, "Environment": 3, "Gamble": 4, "Combat": 7}
const LOOP_IDS := [&"gamble_reel", &"heartbeat"]
var _voices: Array[Dictionary] = []
var _loops := {}
var _last := {}
var _variants := {}
var _random := RandomNumberGenerator.new()
var _library: Resource
var _suspended := false
var _health := 1.0
var _critical := false
var _danger := false
var _pulse_gain := -80.0
var _pulse_rate := 1.0
var _pulse_level := -80.0
var _pulse_target := 1.0

func setup(library: Resource) -> void:
	_library = library
	_random.randomize()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(false)
	for i in SHARED + SPATIAL:
		var player
		if i < SHARED:
			player = AudioStreamPlayer.new()
		else:
			player = AudioStreamPlayer2D.new()
			player.max_distance = 530.0
			player.attenuation = 1.45
			player.panning_strength = 0.72
		player.name = "Voice%d" % i
		add_child(player)
		_voices.append({"player":player, "id":&"", "group":"", "priority":0, "at":-1})
	for id in LOOP_IDS:
		var player := AudioStreamPlayer.new()
		player.name = String(id)
		add_child(player)
		var stream := Catalog.SAMPLES[id][0].duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		player.stream = stream
		player.bus = Catalog.EVENTS[id][0]
		_loops[id] = player
	SaveManager.setting_changed.connect(_setting)
	_setting("ui_volume", SaveManager.get_setting("ui_volume", 1.0))
	_setting("dialogue_volume", SaveManager.get_setting("dialogue_volume", 1.0))

func _setting(key: String, value: Variant) -> void:
	if key == "critical_audio":
		health(_health, true)
	elif key in ["ui_volume", "dialogue_volume"]:
		var bus := AudioServer.get_bus_index("UI" if key == "ui_volume" else "Dialogue")
		if bus >= 0:
			var level := clampf(float(value), 0, 1)
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(level, 0.0001)))
			AudioServer.set_bus_mute(bus, level <= 0)

func _sample(id: StringName, variation: int) -> AudioStream:
	# Preserve editor overrides on the existing GameAudioLibrary.
	if _library != null and id in _library:
		var custom := _library.get(id) as AudioStream
		if custom != null: return custom
	var sources: Array = Catalog.SAMPLES[id]
	if sources.size() == 1: return sources[0]
	var next := variation
	if next < 0:
		next = _random.randi_range(0, sources.size() - 2)
		var previous := int(_variants.get(id, -1))
		if previous < 0: next = _random.randi_range(0, sources.size() - 1)
		elif next >= previous: next += 1
	_variants[id] = next
	return sources[posmod(next, sources.size())]

func play(id: StringName, gain := 0.0, pitch := 1.0, at := Vector2.INF, variation := -1) -> void:
	if _suspended or not Catalog.EVENTS.has(id): return
	var settings: Array = Catalog.EVENTS[id]
	if id in LOOP_IDS:
		loop(id, gain, pitch)
		return
	var group: String = settings[0]
	# The pause panel can save the campaign while simulation is suspended.
	var always := group in ["UI", "Dialogue"] or id in [&"world_save", &"world_load"]
	if get_tree().paused and not always: return
	var now := Time.get_ticks_msec()
	if variation < 0 and now - int(_last.get(id, -10000)) < int(settings[2]): return
	var spatial := at.is_finite()
	var selected := _slot(spatial, id, group, int(settings[3]), int(settings[5]))
	if selected < 0: return
	var slot := _voices[selected]
	var player = slot.player
	var stream := _sample(id, variation)
	if stream == null: return
	player.stop()
	player.process_mode = Node.PROCESS_MODE_ALWAYS if always else Node.PROCESS_MODE_PAUSABLE
	if spatial: player.global_position = at
	player.bus = group
	player.stream = stream
	var jitter := float(settings[4]) if variation < 0 else 0.0
	player.pitch_scale = clampf(pitch * (1.0 + _random.randf_range(-jitter, jitter)), 0.45, 2.0)
	var wobble := _random.randf_range(-1.0, 0.25) if jitter > 0 else 0.0
	# Combat transients have headroom in the samples. Let them reach unity
	# before the shared SFX limiter and the player's volume control.
	var ceiling := 0.0 if group == "Combat" else -4.0
	player.volume_db = clampf(float(settings[1]) + gain + wobble, -80.0, ceiling)
	slot.id = id
	slot.group = group
	slot.priority = settings[3]
	slot.at = now
	_last[id] = now
	player.play()

# Use free voices first. Replace only an equal or less important sound.
# When a category is full, replacements must come from that same category.
func _slot(spatial: bool, id: StringName, group: String, priority: int, limit: int) -> int:
	var first := SHARED if spatial else 0
	var end := SHARED + SPATIAL if spatial else SHARED
	var empty := -1
	var candidate := -1
	var same := -1
	var count := 0
	var instances := 0
	for i in _voices.size():
		var v := _voices[i]
		var compatible := i >= first and i < end
		if not v.player.playing:
			if compatible and empty == -1: empty = i
			continue
		if v.id == id: instances += 1
		if v.group == group: count += 1
		if not compatible or int(v.priority) > priority: continue
		if candidate == -1 or _older(v, _voices[candidate]): candidate = i
		if v.group == group and (same == -1 or _older(v, _voices[same])): same = i
	if instances >= limit: return -1
	if count >= int(GROUP_CAP[group]): return same
	return empty if empty >= 0 else candidate

static func _older(a: Dictionary, b: Dictionary) -> bool:
	return a.priority < b.priority or (a.priority == b.priority and a.at < b.at)

func loop(id: StringName, gain := 0.0, pitch := 1.0) -> void:
	if not _loops.has(id) or _suspended or get_tree().paused: return
	var player: AudioStreamPlayer = _loops[id]
	player.pitch_scale = clampf(pitch, 0.45, 2.0)
	player.volume_db = clampf(float(Catalog.EVENTS[id][1]) + gain, -80.0, -6.0)
	if not player.playing: player.play()

func stop(id: StringName) -> void:
	if _loops.has(id): _loops[id].stop()
	for slot in _voices:
		if slot.id == id: slot.player.stop()

func stop_group(group: String) -> void:
	for slot in _voices:
		if slot.group == group: slot.player.stop()
	for player in _loops.values():
		if player.bus == group: player.stop()

func stop_all() -> void:
	for slot in _voices: slot.player.stop()
	for player in _loops.values(): player.stop()
	_last.clear()
	set_process(false)

func suspend(value: bool) -> void:
	_suspended = value
	if value: stop_all()
	elif _critical: health(_health, true)

func end_battle() -> void:
	stop_group("Combat")
	stop_group("Gamble")
	_danger = false
	_critical = false
	_health = 1.0
	_pulse_gain = -80.0
	set_process(false)

func health(ratio: float, silent := false) -> void:
	_health = clampf(ratio, 0.0, 1.0)
	if _health <= 0 or not SaveManager.get_setting("critical_audio", true):
		_danger = false
		_critical = false
		_pulse_gain = -80.0
		stop(&"heartbeat")
		set_process(false)
		return
	var danger := _health <= (0.33 if _danger else 0.30)
	if not silent and danger and not _danger: play(&"danger")
	if not silent and not danger and _danger: play(&"recover")
	_danger = danger
	_critical = _health <= (0.225 if _critical else 0.20)
	var urgent := 1.0 - smoothstep(0.10, 0.20, _health)
	_pulse_target = lerpf(0.98, 1.34, urgent)
	_pulse_level = lerpf(-27, -22, urgent) if _critical else -65.0
	if _critical or _loops[&"heartbeat"].playing: set_process(true)

func _process(delta: float) -> void:
	if _suspended: return
	_pulse_gain = move_toward(_pulse_gain, _pulse_level, delta * 116)
	_pulse_rate = move_toward(_pulse_rate, _pulse_target, delta * 1.5)
	if _critical or _pulse_gain > -62:
		loop(&"heartbeat", _pulse_gain - float(Catalog.EVENTS[&"heartbeat"][1]), _pulse_rate)
	else:
		stop(&"heartbeat")
		_pulse_gain = -80.0
	if _pulse_gain == _pulse_level and _pulse_rate == _pulse_target or not _critical and _pulse_gain <= -62:
		set_process(false)
