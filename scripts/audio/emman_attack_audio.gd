extends Node
## Local sound/beat cues from the already-replicated attack schedule.
## Never evaluates hazards, sends RPCs, or reads individual Soul collisions.
signal beat_impact(strength: float, seconds: float)
signal presentation_reset()
const EVENTS: Dictionary = {
	"bass_drop": &"emman_bass_drop", "waveform": &"emman_waveform",
	"spotlight": &"emman_spotlight", "tentacle_mix": &"emman_tentacle_mix",
	"eight_track_grid": &"emman_eight_track_grid"
}
const MAX_LATE := 0.12
const MIN_EVENT_GAP := 0.08
const MAX_CUES_PER_FRAME := 3
const BEAT_SHAKES: Dictionary = {
	&"emman_bass_drop": Vector2(3.0,0.18),
	&"emman_waveform": Vector2(1.0,0.10),
	&"emman_spotlight": Vector2(0.8,0.10),
	&"emman_tentacle_mix": Vector2(2.0,0.14),
	&"emman_eight_track_grid": Vector2(2.4,0.16)
}
var _key := ""
var _battle_id := -1
var _turn := -1
var _duration := 0.0
var _finale := false
var _events: Array[Dictionary] = []
var _cursor := 0
var _last_played: Dictionary = {}
var _elapsed := 0.0
var _clock_msec := 0
var _waiting_for_clock := true
@onready var controller: Node = get_parent().get_node("Controller")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	controller.state_changed.connect(_state_changed)
	controller.positions_changed.connect(_frame)
	get_tree().root.focus_exited.connect(_suspend)
	_state_changed(controller.view)

func _state_changed(state: Dictionary) -> void:
	var emman: bool = controller.enemy != null and controller.enemy.enemy_id == &"emman"
	if not bool(state.get("active",false)) or not emman or int(state.get("phase",-1)) != BattleModel.Phase.DODGE:
		var finished := _key != "" and _finale and emman and int(state.get("phase",-1)) == BattleModel.Phase.EVALUATE_RESULTS and _now() >= _duration - MAX_LATE
		var living := false
		for member in state.get("members",[]):
			if int(member.health) > 0: living = true; break
		_clear()
		if finished and living: AudioManager.play_attack_event(&"emman_finale_finish",-7.0)
		return
	var attack: Dictionary = state.get("attack",{})
	var key := String(attack.get("attack_id",""))
	if key.is_empty() or key == _key: return # Marker locks must not replay the rhythm.
	_clear()
	_key = key
	_battle_id = int(state.battle_id)
	_turn = int(state.turn)
	_duration = float(attack.get("duration",0))
	_finale = bool(state.get("final_attack_active",false))
	var parameters: Dictionary = attack.get("params",{})
	if String(attack.get("pattern_id","")) == "boss_final_sequence":
		_add(0,&"emman_finale_start",-9.0)
		for segment in parameters.get("segments",[]):
			_stream(String(segment.pattern),segment.params,float(segment.offset),minf(_duration,float(segment.until)))
	else:
		_stream(String(attack.get("pattern_id","")),parameters,0,_duration)
	_events.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.at) < float(b.at))
	_frame(controller.soul_frame)

func _add(at: float, event: StringName, gain: float = -10.0) -> void:
	_events.append({"at":at,"event":event,"gain":gain})

func _stream(pattern: String, parameters: Dictionary, offset: float, until: float) -> void:
	if not EVENTS.has(pattern): return
	var warning := float(parameters.get("warning_time",1.0))
	var count := clampi(int(parameters.get("count",1)),0,32)
	var interval := maxf(0.01,float(parameters.get("interval",1.0)))
	# One soft warning per component; impacts keep the rhythm during dense overlap.
	if offset < until: _add(offset,&"emman_warning",-17.0)
	if pattern != "spotlight":
		for index in range(count):
			var at := offset + index * interval + warning
			if at < until: _add(at,EVENTS[pattern])
			if pattern == "waveform" and bool(parameters.get("double",false)) and at + 0.3 < until:
				_add(at + 0.3,EVENTS[pattern],-13.0)
	if pattern in ["spotlight","tentacle_mix"]:
		for target_time in parameters.get("target_times",[]):
			var at := offset + float(target_time) + warning
			if at < until: _add(at,EVENTS[pattern],-11.0)

func _frame(frame: Dictionary) -> void:
	if _key.is_empty() or int(frame.get("battle_id",-1)) != _battle_id or int(frame.get("turn",-1)) != _turn: return
	if get_tree().paused or _inactive(): return
	var elapsed := float(frame.get("attack_elapsed",0))
	# Phase cleanup publishes elapsed=0 before the reliable phase snapshot arrives.
	if not _waiting_for_clock and elapsed < _elapsed - 0.25: return
	_elapsed = elapsed
	_clock_msec = Time.get_ticks_msec()
	if _waiting_for_clock:
		while _cursor < _events.size() and float(_events[_cursor].at) < elapsed - MAX_LATE: _cursor += 1
		_waiting_for_clock = false
		set_process(true)

func _now() -> float:
	return _elapsed + (Time.get_ticks_msec() - _clock_msec) / 1000.0 if _clock_msec > 0 else 0.0

func _process(_delta: float) -> void:
	if get_tree().paused or _inactive(): _suspend(); return
	var now := _now()
	var played := 0
	while _cursor < _events.size() and float(_events[_cursor].at) <= now:
		var cue: Dictionary = _events[_cursor]
		_cursor += 1
		if now - float(cue.at) > MAX_LATE or played >= MAX_CUES_PER_FRAME: continue
		var event := StringName(cue.event)
		if float(cue.at) - float(_last_played.get(event,-1000.0)) < MIN_EVENT_GAP: continue
		_last_played[event] = float(cue.at)
		AudioManager.play_attack_event(event,float(cue.gain))
		# Visual feedback still runs when the SFX bus is muted or a stream is empty.
		if BEAT_SHAKES.has(event):
			var impact: Vector2 = BEAT_SHAKES[event]
			beat_impact.emit(impact.x * (1.25 if _finale else 1.0),impact.y)
		played += 1
	if _cursor >= _events.size(): set_process(false)

func _inactive() -> bool:
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.is_app_inactive(): return true
	return false

func _suspend() -> void:
	presentation_reset.emit()
	_waiting_for_clock = true
	set_process(false)
	AudioManager.stop_attack_effects()

func _clear() -> void:
	presentation_reset.emit()
	set_process(false)
	if not _key.is_empty(): AudioManager.stop_attack_effects()
	_key = ""
	_events.clear()
	_last_played.clear()
	_cursor = 0
	_elapsed = 0
	_clock_msec = 0
	_waiting_for_clock = true

func _exit_tree() -> void:
	AudioManager.stop_attack_effects()
