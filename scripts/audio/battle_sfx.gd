extends Node
## Local presentation. Observe the same snapshots as EnemyPresentation and
## the visible groups from the last draw. Never run the hazard timeline twice.
signal hazard_onset(pattern: String, elapsed: float)
const Phase := BattleModel.Phase
const Command := BattleModel.Command
const Fight := preload("res://scripts/battle/fight_effects.gd")
const Catalog := preload("res://scripts/audio/sfx_catalog.gd")
# Emman's five patterns and finale keep their own beat scheduler. Final
# sequences yield their real component keys from the presentation pass.
const SHOTS := {
	"falling": &"shot_bolt",
	"horizontal": &"shot_bolt",
	"relay_rail": &"shot_bolt",
	"copycat": &"shot_bolt",
	"fracture_thrust": &"shot_bolt",
	"nim_moonveil_waltz": &"shot_bolt",
	"vital_claim_of_spark": &"shot_bolt",
	"expanding": &"shot_wave",
	"resonance_rings": &"shot_wave",
	"still_point": &"shot_wave",
	"groundbreaker": &"shot_wave",
	"nim_the_convergence": &"shot_wave",
	"vital_return_protocol": &"shot_wave",
	"vital_final_disconnection": &"shot_wave",
	"plate_drop": &"shot_crockery",
	"rolling_servings": &"shot_tray",
	"table_rush": &"shot_tray",
	"scanline": &"shot_scan",
	"calibration_grid": &"shot_scan",
	"diagnostic_sweep": &"shot_scan",
	"vital_original_shape": &"shot_scan",
	"loose_components": &"shot_gear",
	"cracked_guard": &"shot_gear",
	"broken_music_box": &"shot_gear",
	"phase_break": &"shot_arc",
	"echo_cross": &"shot_arc",
	"vital_recombination": &"shot_arc",
	"vital_original_claim": &"shot_arc",
	"vital_dead_pulse": &"shot_arc",
	"gentle_current": &"shot_wash",
	"ripple_path": &"shot_wash",
	"drift_orbs": &"shot_wash",
	"undertow": &"shot_wash",
	"vital_memory_tide": &"shot_wash",
	"vital_claim_of_heart": &"shot_wash",
	"mothers_thread": &"shot_vine",
	"memory_bloom": &"shot_vine",
	"shared_burden": &"shot_thread",
	"separate_paths": &"shot_thread",
	"gather_release": &"shot_thread",
	"puppets_lament": &"shot_thread",
	"nim_soulbound_threads": &"shot_thread",
	"vital_heart_of_veyra": &"shot_thread",
	"vital_five_connection": &"shot_thread",
	"vital_cut_the_thread": &"shot_thread",
	"false_memory": &"shot_mirror",
	"memory_maze": &"shot_mirror",
	"nim_shattered_reflection": &"shot_mirror",
	"nim_echoes_of_vital": &"shot_mirror",
	"vital_claim_of_mind": &"shot_mirror",
	"vital_not_my_memory": &"shot_mirror",
	"fox_pack": &"shot_shade",
	"vanishing_act": &"shot_shade",
	"forgotten_audience": &"shot_shade",
	"echoes_of_the_written": &"shot_shade",
	"vital_one_before_four": &"shot_shade",
	"feather_fan": &"shot_wing",
	"charm_parade": &"shot_wing",
	"winged_lunge": &"shot_wing",
	"nim_intervention": &"shot_wing",
	"vital_four_names": &"shot_wing",
	"spotlight_sweep": &"shot_light",
	"center_stage": &"shot_light",
	"eyes_on_me": &"shot_light",
	"empty_stage": &"shot_light",
	"vital_five_end": &"battle_peace",
	"iron_rush": &"shot_rush",
	"relentless_combo": &"shot_rush",
	"horn_lock": &"shot_rush",
	"breaking_line": &"shot_rush",
	"vital_claim_of_will": &"shot_rush",
	"vital_keep_away": &"shot_rush",
	"shatter_drive": &"shot_rupture",
	"rupture_spiral": &"shot_rupture",
	"stone_impale": &"shot_rupture",
	"accidental_apocalypse": &"shot_rupture",
	"vital_lost_climax": &"shot_rupture",
	"molten_fracture": &"shot_fire",
	"vital_refusal": &"shot_fire",
	"gravity_nap": &"shot_portal",
	"cant_be_bothered": &"shot_portal",
	"snooze_button": &"shot_portal",
	"nim_four_separate_lives": &"shot_portal",
	"orbital_interference": &"shot_stars",
	"lazy_orbit": &"shot_stars",
	"dream_drizzle": &"shot_stars",
	"vital_remember_me": &"shot_stars",
	"porcelain_tears": &"shot_puppet",
	"desperate_grasp": &"shot_puppet",
	"unfinished_manuscript": &"shot_page",
	"corrupted_paragraph": &"shot_page",
	"authors_decree": &"shot_page",
	"creator_trials": &"shot_page",
	"inkstroke_barrage": &"shot_ink",
	"creator_racetrack": &"shot_ink",
	"the_final_sentence": &"shot_ink",
	"redacted_reality": &"shot_void",
	"nim_void_opening": &"soul_arrive",
	"vital_empty_names": &"shot_void",
	"vital_dead_world": &"shot_void",
	"vital_no_connection": &"soul_vanish",
	"vital_final_refusal": &"shot_void",
}
const SWINGS := {"will": &"swing_will", "heart": &"swing_heart", "mind": &"swing_mind", "spark": &"swing_spark"}
var _battle := -1
var _phase := -1
var _turn := -1
var _tier := -1
var _boss := ""
var _tuning := 1.0
var _hit_serial := 0
var _enemy_hp := 0
var _hp := 0
var _cap := 0
var _protected := false
var _final := false
var _living := false
var _point := Vector2.INF
var _direction := Vector2.ZERO
var _move_at := -2.0
var _still_at := -2.0
var _queue: Array[Dictionary] = []
var _art: BattleAttackFX
var _last_frame := -1.0
var _quiet_stage := ""
var _defer_release := false
var _next_group := 0.0
var _next_tell := 0.0
var _last_shot := {}
var _last_tell := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(false)
	get_tree().root.focus_exited.connect(_discard_pending)

func _exit_tree() -> void:
	if _battle >= 0 and is_instance_valid(AudioManager.effects): AudioManager.effects.end_battle()

func _discard_pending() -> void:
	_queue.clear()
	_point = Vector2.INF
	_direction = Vector2.ZERO

func _reset() -> void:
	_discard_pending()
	_art = null
	_battle = -1
	_phase = -1
	_tier = -1
	_turn = -1
	_final = false
	_living = false
	_protected = false
	set_process(false)

func _later(seconds: float, event: StringName, gain := 0.0, pitch := 1.0) -> void:
	if seconds <= 0.0:
		AudioManager.play_event(event, gain, pitch)
		return
	_queue.append({"when": seconds, "event": event, "gain": gain, "pitch": pitch})
	set_process(true)

func _signature(prefix: String, gain := 0.0, pitch := 1.0, delay := 0.0) -> void:
	var event := StringName(prefix + _boss)
	if Catalog.EVENTS.has(event): _later(delay, event, gain, pitch * _tuning)

func present(state: Dictionary, theme: BattleFXTheme, tier: int, art: BattleAttackFX, peer: int) -> void:
	if not state.get("active", false) or theme == null:
		_reset()
		return
	var first := _battle != int(state.battle_id)
	if first:
		if _battle >= 0: AudioManager.effects.end_battle()
		_reset()
		_battle = int(state.battle_id)
		_boss = String(theme.id)
		_tuning = 1.0
		if _boss.begins_with("jherome_"):
			_tuning = 0.81 if _boss.ends_with("genocide") else 1.18
			_boss = "jherome"
	_art = art
	var phase := int(state.phase)
	var changed := _phase != phase or _turn != int(state.turn)
	var me: Dictionary = {}
	for member in state.members:
		if int(member.peer_id) == peer:
			me = member
			break
	_health(me, state, first)
	if changed:
		if _phase == Phase.ENEMY_ATTACK:
			_queue.clear()
			AudioManager.effects.stop(&"final_charge")
			AudioManager.effects.stop(&"final_warning")
			AudioManager.effects.stop(StringName("warn_" + _boss))
		if _phase == Phase.DODGE:
			if _living and phase in [Phase.EVALUATE_RESULTS, Phase.COMMAND_SELECTION]:
				AudioManager.play_event(&"final_fade" if _final and _boss != "emman" else &"soul_vanish")
			_final = false
		if not first and phase == Phase.RESOLVE_PLAYER_ACTIONS:
			_actions(state, me)
		if phase == Phase.START:
			AudioManager.play_event(&"battle_start", -4.0)
			_signature("boss_", 0, 1, 0.085)
		elif phase == Phase.ENEMY_ATTACK:
			_prepare(state)
		elif phase == Phase.DODGE:
			_begin_dodge(state, first)
		elif phase in [Phase.END, Phase.DEATH]:
			_queue.clear()
			AudioManager.effects.health(0, true)
			if not first and _phase != Phase.DEATH: _outcome(String(state.get("outcome", "")))
	if not first and _tier >= 0 and tier != _tier and phase not in [Phase.END, Phase.DEATH]:
		_later(0.15, &"battle_phase", -3.0, _tuning)
		_signature("boss_", -5, 1.07, 0.225)
	_hit_serial = int(state.get("enemy_hit_serial", 0))
	_enemy_hp = int(state.get("enemy_health", 0))
	_tier = tier
	_turn = int(state.turn)
	_phase = phase
	set_process(not _queue.is_empty() or phase == Phase.DODGE and _boss != "emman")

func _health(me: Dictionary, state: Dictionary, first: bool) -> void:
	var hp := int(me.get("health", 0))
	var cap := int(state.get("final_hp_cap", 0))
	var protected := bool(me.get("hit_invulnerable", false))
	_living = hp > 0 and int(state.phase) not in [Phase.END, Phase.DEATH]
	if not first:
		if hp == 0 and _hp > 0 and not me.is_empty():
			AudioManager.play_event(&"soul_break")
		elif cap == _cap and hp > _hp and _hp > 0:
			AudioManager.play_event(&"battle_heal")
		elif _phase == Phase.DODGE and protected and not _protected and hp == _hp and me.get("defending", false):
			AudioManager.play_event(&"battle_guard")
	# Damage itself remains on BattleView's existing damage/haptic edge.
	if first or hp != _hp or cap != _cap or not _living:
		var ratio := float(hp) / maxi(1, int(me.get("max_health", 1)))
		AudioManager.effects.health(ratio if _living else 0.0, first or cap != _cap)
	_hp = hp
	_cap = cap
	_protected = protected

func _actions(state: Dictionary, me: Dictionary) -> void:
	if me.get("defending", false): AudioManager.play_event(&"battle_defend")
	var fighters := 0
	var baseline := 0
	for member in state.members:
		if int(member.health) <= 0 or int(member.command) != Command.FIGHT: continue
		var identity := PlayableCharacters.clean_id(String(member.get("character_id", PlayableCharacters.for_slot(member.slot))))
		_later(fighters * Fight.STAGGER, SWINGS.get(identity, &"swing_will"), -2.0 if fighters else 0.0)
		fighters += 1
		baseline += int(member.get("fight_damage", 2))
	if fighters == 0: return
	var hits := int(state.get("enemy_hit_serial", 0)) - _hit_serial
	if hits <= 0:
		_later(Fight.TRAVEL, &"impact_block" if _boss == "lance" else &"impact_miss")
		return
	# The wire carries a party hit serial, not individual damage attribution.
	var hp := int(state.enemy_health)
	var amount := _enemy_hp - hp
	var event := &"impact_hit"
	if hp <= 0: event = &"impact_final"
	elif amount > baseline: event = &"impact_heavy"
	elif amount < baseline: event = &"impact_soft"
	_later(Fight.TRAVEL, event)
	_signature("wound_", -1, 1.0, Fight.TRAVEL + (mini(fighters, hits) - 1) * Fight.STAGGER)

func _prepare(state: Dictionary) -> void:
	var final := bool(state.get("final_attack_pending", false))
	var remaining := float(state.get("remaining", 1.8 if final else 0.8))
	if remaining < 0.18: return
	if final:
		if remaining > 1.04: AudioManager.play_event(&"final_warning")
		_later(maxf(0.0, remaining - 0.94), &"final_charge", -2.0, _tuning)
	else:
		AudioManager.play_event(&"battle_enemy_attack", 0.0, _tuning)
	if _boss == "emman": _signature("boss_", -6, 1.08, 0.08)
	else: _signature("warn_", 0, 0.85 if final else 1.0, minf(0.22, remaining * 0.22))

func _begin_dodge(state: Dictionary, first: bool) -> void:
	_point = Vector2.INF
	_direction = Vector2.ZERO
	_move_at = -2.0
	_still_at = -2.0
	_last_frame = -1.0
	_quiet_stage = ""
	_defer_release = false
	_next_group = 0.0
	_last_shot.clear()
	_last_tell.clear()
	_final = bool(state.get("final_attack_active", false)) or state.get("attack", {}).get("pattern_id", "") == "boss_final_sequence"
	_next_tell = 0.4 if _final else 0.0
	if first: return
	if _final and _boss == "nim" and BattleNim.component(state.attack, 0.0).pattern == "nim_void_opening":
		_defer_release = true
		return
	if _living: AudioManager.play_event(&"soul_arrive", -3.0)
	if _final and _boss != "emman":
		AudioManager.play_event(&"final_release", 0.0, _tuning)
		_signature("boss_", -4, 0.93, 0.08)

func _outcome(result: String) -> void:
	match result:
		"cancelled": return
		"peaceful":
			AudioManager.play_event(&"battle_peace")
			_signature("boss_", -6, 1.12, 0.10)
		"killed", "victory", "defeated":
			AudioManager.play_event(&"battle_finish")
			_signature("wound_", -1, 0.75, 0.09)
		_: AudioManager.play_event(&"battle_end")

func motion(frame: Dictionary, peer: int) -> void:
	if not _living or _phase != Phase.DODGE: return
	var p: Vector2 = frame.get("positions", {}).get(str(peer), Vector2.INF)
	var t := float(frame.get("attack_elapsed", 0.0))
	var previous := _point
	_point = p
	if not p.is_finite() or not previous.is_finite(): return
	var travel := p - previous
	if travel.length_squared() < 0.25:
		if t - _still_at > 0.16: _direction = Vector2.ZERO
		return
	_still_at = t
	if travel.length_squared() > 576.0:
		_direction = Vector2.ZERO
		return
	var next := travel.normalized()
	if t - _move_at > 0.48 and (_direction == Vector2.ZERO or next.dot(_direction) < -0.72):
		AudioManager.play_event(&"soul_dodge")
		_move_at = t
	_direction = next

func _process(delta: float) -> void:
	for i in range(_queue.size() - 1, -1, -1):
		var cue := _queue[i]
		cue.when -= delta
		if cue.when <= 0:
			_queue.remove_at(i)
			if cue.when >= -0.22: AudioManager.play_event(cue.event, cue.gain, cue.pitch)
	if _phase == Phase.DODGE and _boss != "emman": _groups()
	elif _queue.is_empty(): set_process(false)

func _groups() -> void:
	var t := _art._time
	if t <= _last_frame: return
	var previous_frame := _last_frame
	_last_frame = t
	# Three authored components are intentionally safe. Their transitions are
	# audible without inventing a projectile impact in an empty arena.
	if _art._main in ["nim_void_opening", "vital_five_end", "vital_no_connection"]:
		if _quiet_stage != _art._main:
			_quiet_stage = _art._main
			if t - _art._stage_at < 0.3: AudioManager.play_event(SHOTS[_quiet_stage], -5.0)
		return
	_quiet_stage = ""
	if _defer_release and not _art._main.is_empty():
		_defer_release = false
		if t - _art._stage_at < 0.3: AudioManager.play_event(&"final_release", -3.0)
	# Compare consecutive visible batches. Measuring time since the last
	# warning pixel suppressed the next lock-on, and a slow frame could
	# replay a sustained beam. The cooldowns only gate actual onsets.
	for id in _art.sound_groups:
		var count: int = _art.sound_groups[id]
		if count < 0:
			if t >= _next_tell and _last_tell.get(id, -2.0) != previous_frame:
				_signature("warn_", -2, 1.10)
				_next_tell = t + 1.1
			_last_tell[id] = t
			continue
		if not SHOTS.has(id): continue
		# Two distinct Vital climaxes intentionally overlap their base move
		# from the same timestamp. One grouped accent belongs to the climax.
		var material := id
		if id == "vital_dead_world" and "vital_dead_pulse" in _art._active: material = "vital_dead_pulse"
		if id == "vital_refusal" and "vital_final_refusal" in _art._active: material = "vital_final_refusal"
		var prev: Vector2 = _last_shot.get(material, Vector2(-2, 0))
		var onset := not is_equal_approx(prev.x, previous_frame) or count > prev.y
		# Feed the shake from visual onsets, independent of volume and voice limits.
		if onset: hazard_onset.emit(material, t)
		if onset and t >= _next_group:
			AudioManager.play_event(SHOTS[material], -2.0 if count >= 12 else 0.0, _tuning)
			_next_group = t + 0.19
		_last_shot[material] = Vector2(t, count)
