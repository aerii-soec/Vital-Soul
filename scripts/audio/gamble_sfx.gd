extends RefCounted
## One record per local roll. The host record is read-only and the overlay
## supplies its own real stop count and presentation clock.
const STOPS := [&"gamble_reel_stop", &"gamble_stop_two", &"gamble_stop_three"]
var _open := false
var _started := false
var _stops := 0
var _last_tick := -1
var _applied := false
var _revealed := false

func begin(record: Dictionary) -> void:
	if not _open:
		_open = true
		if not record.has("symbols"): AudioManager.play_event(&"gamble_open")
	if record.has("symbols") and not _started:
		_started = true
		if float(record.get("elapsed", 0)) < 0.15: AudioManager.play_event(&"gamble_spin")

func spin(record: Dictionary, time: float, duration: float, stopped: int) -> void:
	for i in range(_stops, stopped):
		if time - duration * (0.38 + i * 0.18) >= 0.16: continue
		AudioManager.play_event(STOPS[i])
		var event := &"gamble_bad_lock" if record.symbols[i] == "SKULL" else &"gamble_lock"
		AudioManager.play_event(event, -3.0, 0.95 + 0.05 * i)
	if stopped == 3 and _stops < 3: AudioManager.effects.stop(&"gamble_reel")
	_stops = maxi(_stops, stopped)
	if _stops == 3: return
	var ramp := smoothstep(0.0, 0.14, time)
	var coast := smoothstep(duration * 0.43, duration * 0.74, time)
	AudioManager.effects.loop(&"gamble_reel", -3.0 * coast, 0.78 + ramp * 0.38 - coast * 0.48)
	var tick := floori(time * 10.0)
	if tick > _last_tick:
		_last_tick = tick
		if tick % (2 if _stops == 0 else 3) == 1: AudioManager.play_event(&"gamble_tick")

static func _beneficial(effect: Dictionary) -> bool:
	return effect.get("id", "") in ["heal", "full_heal", "guard", "fight_up", "mobility", "cleanse"]

static func result_event(record: Dictionary) -> StringName:
	if record.outcome == "JACKPOT": return &"gamble_jackpot"
	if record.outcome == "BUST": return &"gamble_bust"
	if record.get("triple", false): return &"gamble_triple"
	if "SKULL" in record.get("pairs", []) or not record.effects.any(_beneficial): return &"gamble_negative"
	if not record.get("pairs", []).is_empty(): return &"gamble_pair"
	if "SKULL" in record.symbols: return &"gamble_mixed"
	return &"gamble_positive"

func reveal(record: Dictionary, resolved: bool) -> void:
	if not _revealed:
		_revealed = true
		AudioManager.play_event(result_event(record))
	if resolved and not _applied:
		_applied = true
		if record.outcome != "BUST" and record.effects.any(_beneficial):
			AudioManager.play_event(&"gamble_reward", -3.0)

func close(feedback := true) -> void:
	if _open:
		AudioManager.effects.stop(&"gamble_reel")
		AudioManager.effects.stop(&"gamble_spin")
		if feedback: AudioManager.play_event(&"gamble_close", -4.0 if _revealed else 0.0)
	_open = false
	_started = false
	_stops = 0
	_last_tick = -1
	_applied = false
	_revealed = false
