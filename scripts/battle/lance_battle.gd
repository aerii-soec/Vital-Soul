class_name BattleLance
extends RefCounted
const ARENAS := {"fracture_thrust":"NARROW_HORIZONTAL","shatter_drive":"DIAMOND","cracked_guard":"LARGE","winged_lunge":"TALL","rupture_spiral":"SMALL","molten_fracture":"LARGE","stone_impale":"SHIFT_RIGHT"}
static func enabled(packet: Dictionary) -> bool: return bool(packet.get("params",{}).get("arena_morph",false))
static func pool(enemy: BattleEnemyDefinition, model: BattleModel) -> Array[BattleAttackDefinition]:
	var ratio := float(model.enemy_health) / model.enemy_max_health
	var allowed: Array = ["fracture_thrust","cracked_guard","stone_impale"] if ratio > 0.7 else ["fracture_thrust","shatter_drive","cracked_guard","winged_lunge","stone_impale"] if ratio > 0.35 else BattleFracturePatterns.PATTERNS
	var result: Array[BattleAttackDefinition] = []
	for attack in (enemy.attacks if ratio > 0.7 else enemy.aggressive_attacks):
		if String(attack.pattern_id) in allowed and not (attack.pattern_id == &"cracked_guard" and int(model.enemy_state.get("guard_actions",0)) > 0): result.append(attack)
	return result
static func prepare(pattern: String, params: Dictionary, model: BattleModel, final: bool = false) -> Dictionary:
	var pressure := BattleFracturePressure.advance(model.enemy_state,final)
	params["arena_morph"] = true
	params["pressure"] = pressure
	params["anchor_used"] = false
	params["anchors_used"] = []
	params["arena_steps"] = []
	if final:
		var seen: Dictionary = {}
		var finish := 0.0
		for segment in params.get("segments",[]):
			finish = maxf(finish,float(segment.until))
			var start := float(segment.offset)
			if not segment.params.has("arena_preset") or seen.has(start): continue
			seen[start] = true
			var preset := String(segment.params.arena_preset)
			var seconds := clampf(float(segment.params.get("morph_seconds",0.22)),0.18,0.4)
			if segment.params.get("strongest",false):
				# Keep the last corridor settled/repositioned before its long thrust cue.
				var step := BattleArenaMorph.morph_to(preset,start + 0.65,seconds,true)
				step["reposition"] = true
				params.arena_steps.append(step)
				continue
			var followup := String(segment.params.get("followup_preset",{"NARROW_HORIZONTAL":"SHIFT_LEFT","NARROW_VERTICAL":"WIDE","TALL":"SHIFT_RIGHT","LARGE":"DIAMOND","DIAMOND":"WIDE","SMALL":"LARGE","SHIFT_LEFT":"SHIFT_RIGHT","SHIFT_RIGHT":"SHIFT_LEFT","WIDE":"TALL"}.get(preset,"STANDARD")))
			var previous_at := -1.0
			for wave in range(clampi(int(segment.params.get("count",2)),1,4)):
				var local_at := float(segment.params.get("start_delay",0.25)) + wave * float(segment.params.get("interval",0.9))
				var primary: Array = segment.params.get("primary_indices",[])
				var times: Array = segment.params.get("target_times",[])
				if wave < primary.size() and int(primary[wave]) < times.size(): local_at = float(times[int(primary[wave])])
				var at := start + local_at + float(segment.params.get("warning_time",0.8)) + float(segment.params.get("morph_followup_delay",0.12))
				at = maxf(at,previous_at + maxf(0.65,seconds + 0.2))
				if at + seconds >= float(segment.until) - 0.1: break
				var step := BattleArenaMorph.morph_to(preset if wave % 2 == 0 else followup,at,seconds,true)
				step["warning"] = maxf(0.4,float(segment.params.get("morph_warning",0.45)))
				if segment.pattern == "cracked_guard" and wave % 2 == 0: step = BattleArenaMorph.block_regions(step,[Rect2(0.43,0.3,0.14,0.2)])
				params.arena_steps.append(step)
				previous_at = at
		params.arena_steps.append(BattleArenaMorph.morph_to("STANDARD",finish - 0.3,0.22,true))
		params.arena_steps.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.at) < float(b.at))
	else:
		if pressure >= 34:
			params["combo"] = {"shatter_drive":"fracture_thrust","winged_lunge":"stone_impale","molten_fracture":"winged_lunge","rupture_spiral":"shatter_drive"}.get(pattern,"")
		params = BattleFracturePatterns.prepare(pattern,params)
		params["targets"] = []
		for _time in params.get("target_times",[]): params.targets.append(Vector2(-999,-999))
		var preset := String(params.get("arena_preset",ARENAS.get(pattern,"STANDARD")))
		params.arena_steps.append(BattleArenaMorph.morph_to(preset,0.65,1.0 if pressure < 34 else 0.8 if pressure < 67 else 0.6))
		if pattern == "cracked_guard": params.arena_steps[0] = BattleArenaMorph.block_regions(params.arena_steps[0],[Rect2(0.43,0.3,0.14,0.2)])
		if pattern == "rupture_spiral":
			params.arena_steps[0] = BattleArenaMorph.morph_to("STANDARD",0.65)
			params.arena_steps.append(BattleArenaMorph.morph_to("WIDE",3.4,1.2))
			params.arena_steps.append(BattleArenaMorph.morph_to("SMALL",6.5,1.2))
		elif pressure >= 67:
			params.arena_steps.append(BattleArenaMorph.morph_to("SHIFT_LEFT" if preset != "SHIFT_LEFT" else "SHIFT_RIGHT",6.5,0.7))
		params.arena_steps.append(BattleArenaMorph.morph_to("STANDARD",10.8,0.9))
	if pattern == "cracked_guard":
		model.enemy_state["guard_actions"] = model.members.size()
		model.enemy_state["guard_damage_bank"] = 0.0
	return params
static func anchor_positions(geometry: Dictionary) -> Array[Vector2]:
	return [BattleArenaMorph.local_point(Vector2(0.15,0.8),geometry,14),BattleArenaMorph.local_point(Vector2(0.85,0.8),geometry,14)]
static func guard_at(packet: Dictionary, elapsed: float) -> bool:
	if packet.get("pattern_id","") == "cracked_guard": return true
	for segment in packet.get("params",{}).get("segments",[]):
		if segment.pattern == "cracked_guard" and elapsed >= float(segment.offset) and elapsed < float(segment.until): return true
	return false
