class_name BattleYhuan
extends RefCounted
## Encounter rules only. No story writes or local authority in this helper.
const PATTERNS := ["puppets_lament","porcelain_tears","desperate_grasp","forgotten_audience","empty_stage","broken_music_box"]
const LABELS := ["LOOSE","PULLED","CONTROLLED","BOUND","FULL CONTROL"]
static func enabled(packet: Dictionary) -> bool:
	return bool(packet.get("params",{}).get("puppet_theme",false))
static func tier(value: float) -> int: return clampi(floori(value / 25),0,4)
static func after_actions(model: BattleModel) -> void:
	var communicating := false
	for member in model.members:
		if member.health <= 0: continue
		if member.command == BattleModel.Command.FIGHT:
			model.enemy_state.tension += 12.0
		if member.command == BattleModel.Command.ACT and member.act_id != &"spare": communicating = true
	if not communicating: model.enemy_state.tension += 4.0
	model.enemy_state.tension = clampf(float(model.enemy_state.tension),0,100)
	var progress := 0
	for key in ["listened","comforted","held_hand"]:
		if model.enemy_state.get(key,false): progress += 1
	model.enemy_state["stay_ready"] = progress >= 3 and float(model.enemy_state.tension) <= 35
	model.enemy_state["reachable_string"] = not model.final_attack_completed
	var states := ["AFRAID","RESISTING","LISTENING","UNSURE","TRUSTING","HOLDING_ON"]
	var trust := progress + (1 if float(model.enemy_state.tension) <= 25 else 0) + (1 if communicating else 0)
	model.enemy_state["puppet_state"] = "FREE" if model.final_attack_completed and model.enemy_state.get("stayed",false) else "FINAL_PERFORMANCE" if model.enemy_state.get("stayed",false) else states[clampi(trust,0,5)]
static func component(_pattern: String, source: Dictionary, tension: float) -> Dictionary:
	var p := source.duplicate(true)
	p["puppet_theme"] = true
	p["tension"] = clampf(tension,0,100)
	p["speed"] = float(p.get("speed",155)) * (1 + tier(tension) * 0.09)
	p["interval"] = maxf(0.36,float(p.get("interval",0.85)) / (1 + tier(tension) * 0.08))
	return p
static func prepare(source: Dictionary, model: BattleModel, final: bool = false) -> Dictionary:
	var p := source.duplicate(true)
	p["puppet_theme"] = true
	p["arena_morph"] = true
	p["tension"] = float(model.enemy_state.get("tension",35))
	p["knots_used"] = []
	p["untangle_until"] = 0.0
	p["hand_suppressed"] = bool(model.enemy_state.get("hand_cycle",false))
	model.enemy_state["hand_cycle"] = false
	p["arena_steps"] = []
	if final:
		var seen: Dictionary = {}
		for segment in p.get("segments",[]): segment.params["hand_suppressed"] = p.hand_suppressed
		for segment in p.get("segments",[]):
			var at := float(segment.params.get("arena_at",segment.offset))
			if seen.has(at): continue
			seen[at] = true
			var step := BattleArenaMorph.morph_to(String(segment.params.get("arena_preset","STANDARD")),at + 1.1,0.65)
			if String(segment.params.get("arena_preset","")) == "DIAMOND":
				# Two short partitions leave a broad connected central crossing.
				step = BattleArenaMorph.block_regions(step,[Rect2(0.46,0,0.08,0.18),Rect2(0.46,0.82,0.08,0.18)])
			p.arena_steps.append(step)
	else:
		p.arena_steps.append(BattleArenaMorph.morph_to("TALL",1.3,0.8))
		p.arena_steps.append(BattleArenaMorph.morph_to("SHIFT_LEFT" if model.turn % 2 == 0 else "SHIFT_RIGHT",5.0,0.7))
		p.arena_steps.append(BattleArenaMorph.morph_to("DIAMOND",8.0,0.8))
	p.arena_steps.append(BattleArenaMorph.morph_to("STANDARD",float(p.get("duration",p.get("active_duration",12))) - 1.1,0.8))
	return p
static func knot_positions(geometry: Dictionary) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for uv in [Vector2(0.25,0.35),Vector2(0.75,0.65)]: result.append(BattleArenaMorph.local_point(uv,geometry,18))
	return result
static func phase(packet: Dictionary, elapsed: float) -> String:
	var result := ""
	for step in packet.get("params",{}).get("puppet_phases",[]):
		if elapsed >= float(step.at): result = String(step.name)
	return result
static func pull(packet: Dictionary, elapsed: float, member: BattleParticipant, geometry: Dictionary) -> Vector2:
	if phase(packet,elapsed) != "FORCED DANCE" or elapsed < float(packet.params.get("untangle_until",0)): return Vector2.ZERO
	# Four distinct marked positions; force is bounded to a fraction of normal movement.
	var uv := Vector2(0.22 + (member.slot % 2) * 0.56,0.3 + (member.slot / 2) * 0.4)
	var target := BattleArenaMorph.local_point(uv,geometry,18)
	return member.position.direction_to(target) * (9.0 if float(packet.params.tension) < 25 else 18.0)
