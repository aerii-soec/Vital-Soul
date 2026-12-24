extends "res://tests/battle_fx_test.gd"
## Reuse the shipped battle fixtures, including alternate routes, combined
## phases, personal chambers and the highest-density hazard sets.
var _live := {}
var _told := {}
var _introductions := {}
var _finals := {}
var _observed := {}
var _max_voices := 0
var _extra: Array[float] = []
var _history := BattleCreatorRules.new()
var _stages := {}
var _material := {}
var _heavy := {}
const SHAKE := preload("res://scripts/battle/battle_screen_shake.gd")

func _onset(pattern: String, time: float) -> void:
	if not SHAKE.HEAVY.has(pattern): return
	var shake = battle.get_node("BattleScreenShake")
	if not is_equal_approx(shake._next_release, time + SHAKE.RELEASE_COOLDOWN): return
	_heavy[pattern] = true
	check(shake._remaining > 0 and shake._arena_only, "Heavy release did not move just the arena " + pattern)
	check(arena._presentation_offset == arena.get_node("Players").position, "Detached Souls " + pattern)

func publish(phase: BattleModel.Phase) -> void:
	if not battle._sound.hazard_onset.is_connected(_onset):
		battle._sound.hazard_onset.connect(_onset)
	var mix = root.get_node("AudioManager").effects
	if phase == BattleModel.Phase.START: mix.stop_all()
	super.publish(phase)
	if phase == BattleModel.Phase.START:
		var theme := String(arena.fx_theme.id)
		var id := String(battle._sound._boss)
		check(mix.Catalog.SAMPLES.has(StringName("boss_" + id)), "Missing introduction " + theme)
		check(mix.Catalog.SAMPLES.has(StringName("wound_" + id)), "Missing damage " + theme)
		check(mix.Catalog.SAMPLES.has(StringName("warn_" + id)) or id == "emman", "No warning for " + theme)
		_introductions[theme] = true
	if phase == BattleModel.Phase.DODGE and controller.model.final_attack_active:
		var id := String(arena.fx_theme.id)
		_finals[id] = true
		check(battle._sound._final, "Final state " + id)
	if phase == BattleModel.Phase.IDLE:
		check(not mix._loops[&"heartbeat"].playing and not mix._loops[&"gamble_reel"].playing, "Loop leaked after encounter")
		check(battle._sound._queue.is_empty(), "Pending hit or charge after teardown")

func exercise(packet: Dictionary, tag: String) -> void:
	_extra.clear()
	_history.reset()
	controller._creator_rules.echoes.clear()
	if packet.get("pattern_id") in ["still_point", "echoes_of_the_written"]:
		for i in range(1, 36): _extra.append(i * 0.15)
	for part in packet.get("params", {}).get("segments", []):
		if part.pattern not in ["nim_intervention", "vital_lost_climax", "vital_dead_pulse", "vital_final_refusal"]: continue
		for i in range(1, 13): _extra.append(float(part.offset) + i * 0.5)
	_extra.sort()
	await super.exercise(packet, tag)

func sample(packet: Dictionary, time: float) -> void:
	while not _extra.is_empty() and _extra[0] <= time:
		var t: float = _extra.pop_front()
		if not is_equal_approx(t, time): await _observe(packet, t)
	await _observe(packet, time)

func _observe(packet: Dictionary, time: float) -> void:
	if packet.pattern_id == "echoes_of_the_written":
		# Exercise local ghosts from the host history without mutating a packet.
		_history.tick(packet.duplicate(true), time, controller.model, {})
		controller._creator_rules.echoes = _history.echoes.duplicate(true)
	await super.sample(packet, time)
	var fx: BattleAttackFX = arena._effects
	for key in fx.sound_groups:
		if fx.sound_groups[key] > 0: _live[key] = true
		else: _told[key] = true
	if fx._main in ["vital_five_end", "vital_no_connection", "nim_void_opening"]: _stages[fx._main] = true
	for key in battle._sound._last_shot: _material[key] = true
	var mix = root.get_node("AudioManager").effects
	var count := 0
	for slot in mix._voices:
		if slot.player.playing and slot.group == "Combat": count += 1
	_max_voices = maxi(_max_voices, count)
	check(count <= mix.GROUP_CAP.Combat, "Unbounded combat audio")
	for key in mix._last:
		if String(key).begins_with("shot_"): _observed[key] = true

func run() -> void:
	await super.run()
	print("VS05 routes ", _introductions.size(), ", finales ", _finals.size(), ", visible live groups ", _live.size(),
		", telegraph groups ", _told.size(), ", material events ", _observed.size(), ", peak combat voices ", _max_voices)
	var missing := BattleAttackMarks.MARKS.keys().filter(func(k): return not (_live.has(k) or _stages.has(k) or _material.has(k) or k == "boss_final_sequence"))
	print("VS05 sampled quiet stages ", _stages.keys(), ", unobserved patterns ", missing)
	check(_introductions.size() == encounters and _finals.size() == encounters - 1, "Missing route or finale")
	check(_observed.size() == 23 and _max_voices > 0, "Incomplete material playback")
	for pattern in SHAKE.HEAVY:
		check(_heavy.has(pattern), "No heavy release in attack batches " + pattern)
	check(missing.is_empty(), "Missing pattern coverage " + str(missing))
	quit(int(failures > 0))
