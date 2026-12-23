class_name BattleYael
extends RefCounted
## Pure encounter rules. Only the host controller prepares the shared packet.
const PATTERNS := ["lazy_orbit","gravity_nap","cant_be_bothered","snooze_button","dream_drizzle","accidental_apocalypse"]
const LABELS := ["HALF ASLEEP","DROWSY","STIRRING","AWAKE","CALAMITY"]
static func enabled(packet: Dictionary) -> bool:
	return bool(packet.get("params",{}).get("yael_theme",false))
static func tier(value: float) -> int: return clampi(floori(value / 25),0,4)
static func after_actions(model: BattleModel) -> void:
	var gain := float(model.enemy_state.get("damage_stir",0))
	model.enemy_state["damage_stir"] = 0.0
	for member in model.members:
		if member.health > 0 and member.command == BattleModel.Command.FIGHT: gain += 24
	# No passive gain from time or successful dodging. Quiet suppresses one cycle.
	if bool(model.enemy_state.get("quiet_cycle",false)): gain *= 0.2
	model.enemy_state["quiet_cycle"] = false
	model.enemy_state["awakening"] = clampf(float(model.enemy_state.get("awakening",0)) + gain,0,100)
	var progress := int(model.enemy_state.get("peace_steps",0))
	model.enemy_state["rest_ready"] = progress >= 3 and float(model.enemy_state.awakening) <= 30
	if float(model.enemy_state.awakening) >= 100 and not model.final_attack_triggered:
		model.final_attack_pending = true
		model.log.append("Both eyes open. WAKE UP — REALITY COLLAPSE.")
static func pool(enemy: BattleEnemyDefinition, model: BattleModel) -> Array[BattleAttackDefinition]:
	var awake := float(model.enemy_state.get("awakening",0))
	var allowed := ["lazy_orbit","dream_drizzle","cant_be_bothered"]
	if awake >= 25: allowed.append("gravity_nap")
	if awake >= 50: allowed.append("snooze_button")
	if awake >= 75: allowed.append("accidental_apocalypse")
	var result: Array[BattleAttackDefinition] = []
	for attack in (enemy.aggressive_attacks if awake >= 50 else enemy.attacks):
		if String(attack.pattern_id) in allowed: result.append(attack)
	return result
static func component(pattern: String, base: Dictionary, awakening: float) -> Dictionary:
	var p := base.duplicate(true)
	p["awakening"] = clampf(awakening,0,100)
	p["yael_theme"] = true
	# Authored values remain the baseline; tier multipliers deliberately build on them.
	p["speed"] = float(p.get("speed",100)) * (1 + tier(awakening) * 0.18)
	p["interval"] = maxf(0.18,float(p.get("interval",1)) / (1 + tier(awakening) * 0.16))
	p["aim_interval"] = maxf(0.65,float(p.get("aim_interval",1.5)) / (1 + tier(awakening) * 0.12))
	p["portal_pairs"] = clampi(int(p.get("portal_pairs",2 if awakening >= 25 else 1)),1,2)
	p["dream_layers"] = clampi(int(p.get("dream_layers",2 if awakening >= 25 else 1)),1,2)
	if pattern == "accidental_apocalypse": p["meteor_echo"] = awakening >= 75
	if awakening >= 75: p["gravity_changes"] = true
	return p
static func prepare(pattern: String, source: Dictionary, model: BattleModel, final: bool = false) -> Dictionary:
	var p := source.duplicate(true)
	p["yael_theme"] = true
	p["arena_morph"] = true
	p["awakening"] = float(model.enemy_state.get("awakening",0))
	p["arena_steps"] = []
	if final:
		var seen: Dictionary = {}
		for segment in p.get("segments",[]):
			var at := float(segment.params.get("arena_at",segment.offset))
			if seen.has(at): continue
			seen[at] = true
			var step := BattleArenaMorph.morph_to(String(segment.params.get("arena_preset","LARGE")),at + (1.65 if at == 0 else 0.65),0.65 if p.awakening < 75 else 0.4)
			step["rotation"] = float(segment.params.get("rotation",0))
			p.arena_steps.append(step)
		p.arena_steps.append(BattleArenaMorph.morph_to("STANDARD",float(p.duration) - 1.1,1.0))
	else:
		p = component(pattern,p,float(p.awakening))
		var step := BattleArenaMorph.morph_to("LARGE" if pattern in ["gravity_nap","snooze_button"] else "STANDARD",0.8,0.65)
		step["rotation"] = 90.0 if p.awakening >= 50 and pattern == "cant_be_bothered" else 0.0
		p.arena_steps.append(step)
		if p.awakening >= 75:
			var shift := BattleArenaMorph.morph_to("LARGE",5.5,0.8)
			shift["rotation"] = 180.0
			p.arena_steps.append(shift)
		p.arena_steps.append(BattleArenaMorph.morph_to("STANDARD",float(p.get("active_duration",12)) - 1.1,1.0))
	return p
static func environment(packet: Dictionary, elapsed: float, position: Vector2, geometry: Dictionary) -> Dictionary:
	var p: Dictionary = packet.get("params",{})
	var pattern := String(packet.get("pattern_id",""))
	var local_time := elapsed
	if pattern == "boss_final_sequence":
		var found := false
		for segment in p.get("segments",[]):
			if elapsed >= float(segment.offset) and elapsed < float(segment.until):
				# Each authored clip gives every overlapping component the same field.
				p = segment.params
				pattern = String(p.get("field_pattern",segment.pattern))
				local_time = elapsed - float(segment.offset)
				found = true
				break
		if not found: return {"flow":Vector2.ZERO,"speed_scale":1.0,"cue":"FROZEN DREAM" if elapsed < 1.6 else "REALITY STABLE"}
	var start := float(p.get("start_delay",1.4))
	var cue := ""
	var force := Vector2.ZERO
	var move_scale := 1.0
	var center := BattleArenaMorph.local_point(Vector2(0.5,0.5),geometry,16)
	var gravity_mode := String(p.get("gravity_mode","CENTER_PULL" if pattern == "gravity_nap" else "NONE"))
	var gravity_warning := false
	if p.get("gravity_changes",false) and gravity_mode != "NONE":
		var cycle := fposmod(local_time - start,2.6)
		gravity_warning = local_time >= start and cycle < 0.65
		if floori(maxf(0,local_time - start) / 2.6) % 2 == 1:
			gravity_mode = {"LEFT":"RIGHT","RIGHT":"LEFT","UP":"DOWN","DOWN":"UP","CENTER_PULL":"CUSTOM_POINT","CUSTOM_POINT":"CENTER_PULL"}.get(gravity_mode,gravity_mode)
	if gravity_mode != "NONE":
		cue = "GRAVITY: " + gravity_mode
		if local_time >= start and not gravity_warning:
			var directions := {"DOWN":Vector2.DOWN,"UP":Vector2.UP,"LEFT":Vector2.LEFT,"RIGHT":Vector2.RIGHT}
			if gravity_mode in ["CENTER_PULL","CUSTOM_POINT"]:
				if gravity_mode == "CUSTOM_POINT": center = BattleArenaMorph.local_point(p.get("gravity_point",Vector2(0.65,0.4)),geometry,18)
				var distance := position.distance_to(center)
				# Broad outer resistance lane; pull never exceeds normal joystick speed.
				force = position.direction_to(center) * minf(24,float(p.get("gravity_strength",21))) * (0.35 if distance > 65 else 1.0)
			else: force = Vector2(directions.get(gravity_mode,Vector2.ZERO)) * minf(24,float(p.get("gravity_strength",18)))
	if pattern == "snooze_button" or bool(p.get("time_slow",false)):
		var phase := fposmod(local_time - start,4.0)
		var slow := local_time >= start and phase >= 1.0 and phase < 3.1
		move_scale = 0.7 if slow else 1.0
		var clock_cue := "SOUL TIME: 70%" if slow else "CLOCK: SLOW INCOMING" if local_time < start or phase < 1.0 else "SOUL TIME: NORMAL"
		cue = clock_cue if cue.is_empty() else cue + " | " + clock_cue
	if local_time < start or gravity_warning: cue = "WARNING: " + cue
	return {"flow":force,"speed_scale":move_scale,"cue":cue,"center":center,"collapse":p.get("collapse",false)}

static func audio_cue(packet: Dictionary, elapsed: float) -> String:
	if not enabled(packet) or packet.get("pattern_id","") != "boss_final_sequence": return ""
	if elapsed < 1.6: return "FROZEN"
	for segment in packet.get("params",{}).get("segments",[]):
		if segment.params.get("ending",false) and elapsed >= float(segment.offset) and elapsed < float(segment.offset) + 2.3: return "COMPRESS"
	return ""
