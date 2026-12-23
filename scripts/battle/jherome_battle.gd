class_name BattleJherome
extends RefCounted
const MERCY = preload("res://scripts/battle/creator_mercy.gd")
const CORRUPTION = preload("res://scripts/battle/creator_corruption.gd")
const PATTERNS := ["inkstroke_barrage","unfinished_manuscript","corrupted_paragraph","authors_decree","redacted_reality","echoes_of_the_written"]
const EXTRA := ["creator_racetrack","creator_trials","the_final_sentence"]
static func enabled(packet: Dictionary) -> bool: return bool(packet.get("params",{}).get("creator_theme",false))
static func roster(model: BattleModel) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for member in model.members:
		result.append({"peer_id":member.peer_id,"slot":member.slot,"rank":result.size()})
	return result
static func component(packet: Dictionary, elapsed: float) -> Dictionary:
	for segment in packet.get("params",{}).get("segments",[]):
		if elapsed >= float(segment.offset) and elapsed < float(segment.until):
			return {"pattern":String(segment.pattern),"params":segment.params,"time":elapsed - float(segment.offset),"offset":float(segment.offset),"until":float(segment.until)}
	return {"pattern":String(packet.get("pattern_id","")),"params":packet.get("params",{}),"time":elapsed,"offset":0.0,"until":float(packet.get("duration",0))}
const OPENING_PLANS := {
	1:[{"seconds":5.0,"boxes":[1]},{"seconds":5.0,"boxes":[2]},{"seconds":5.0,"boxes":[3]},{"seconds":5.0,"boxes":[4]}],
	2:[{"seconds":8.0,"boxes":[1,2]},{"seconds":8.0,"boxes":[3,4]}],
	3:[{"seconds":10.0,"boxes":[1,2,3]},{"seconds":10.0,"boxes":[4,4,4],"shared_seed":true}],
	4:[{"seconds":10.0,"boxes":[1,2,3,4]}]}
const FINAL_ROTATIONS := [[1,2,3,4],[2,3,4,1],[3,4,1,2],[4,1,2,3]]
static func rounds(count: int, final: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if final:
		for boxes in FINAL_ROTATIONS: result.append({"seconds":15.0,"boxes":boxes.slice(0,clampi(count,1,4))})
	else:
		for round in OPENING_PLANS[clampi(count,1,4)]: result.append(round.duplicate(true))
	return result
static func prepare_pattern(pattern: String, base: Dictionary, duration: float) -> Dictionary:
	var p := base.duplicate(true)
	p["creator_theme"] = true
	p["pattern"] = pattern
	p["active_duration"] = duration
	if not p.has("target_times"):
		p["target_times"] = []
		if pattern in ["creator_racetrack","inkstroke_barrage","unfinished_manuscript","redacted_reality"]:
			var at := 0.4
			while at + float(p.get("warning_time",0.9)) + 0.4 < duration and p.target_times.size() < 24:
				p.target_times.append(at)
				at += maxf(0.6,float(p.get("aim_interval",0.9 if pattern == "creator_racetrack" else 2.6)))
	p["targets"] = []
	for _time in p.target_times: p.targets.append(Vector2(-999,-999))
	return p
static func prepare(p: Dictionary, model: BattleModel, final: bool = false) -> Dictionary:
	p["creator_theme"] = true
	if MERCY.enabled(model): p["mercy"] = true
	p["arena_morph"] = true
	p["creator_roster"] = roster(model)
	p["creator_events"] = []
	p["arena_steps"] = []
	var specs: Array = p.get("segments",[])
	if specs.is_empty(): specs = [{"pattern":p.get("pattern",""),"offset":0.0,"until":p.get("active_duration",12),"params":p}]
	for spec in specs:
		var offset := float(spec.offset)
		var pattern := String(spec.pattern)
		if pattern == "creator_trials":
			if MERCY.enabled(model): MERCY.personal_parameters(spec.params,model.members.size())
			else:
				spec.params["rounds"] = rounds(model.members.size(),final)
				spec.params["hard"] = final
			continue
		var presets := ["WIDE","TALL","STANDARD"] if pattern == "inkstroke_barrage" else ["LARGE","SHIFT_LEFT","LARGE"] if pattern == "unfinished_manuscript" else ["STANDARD","WIDE","SMALL"]
		if pattern == "creator_racetrack" or MERCY.enabled(model): presets = ["WIDE","STANDARD","WIDE"]
		for index in range(3):
			var at := offset + 0.9 + index * maxf(2.0,(float(spec.until) - offset - 2) / 3)
			if MERCY.enabled(model) and at + 1.0 >= float(spec.until): continue
			var step := BattleArenaMorph.morph_to(presets[index],at,0.9 if MERCY.enabled(model) else 0.6)
			if pattern == "redacted_reality":
				var blocked_regions: Array[Rect2] = []
				var width := 0.12 if MERCY.enabled(model) else 0.22
				blocked_regions.append(Rect2(0,0,width,1) if index % 2 == 0 else Rect2(1.0 - width,0,width,1))
				step = BattleArenaMorph.block_regions(step,blocked_regions)
				if MERCY.enabled(model): p.arena_steps.append(BattleArenaMorph.morph_to(presets[index],at + 1.1,0.6))
			if pattern == "the_final_sentence":
				step = BattleArenaMorph.morph_to("WIDE" if MERCY.enabled(model) else ["WIDE","DIAMOND","SMALL"][index],at,0.9 if MERCY.enabled(model) else 0.65)
				if model.enemy_state.get("route_variant","") == "genocide" and index > 0:
					var redactions: Array[Rect2] = [Rect2(0,0,0.16,0.25),Rect2(0.84,0.75,0.16,0.25)]
					step = BattleArenaMorph.block_regions(step,redactions)
			p.arena_steps.append(step)
	p.arena_steps.append(BattleArenaMorph.morph_to("STANDARD",float(p.get("duration",p.get("active_duration",12))) - 0.8,0.65))
	p.arena_steps.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.at) < float(b.at))
	CORRUPTION.configure(p,model,final)
	return p
static func opening(enemy: BattleEnemyDefinition, model: BattleModel, seed_value: int) -> Dictionary:
	var p := {"segments":[],"target_times":[],"targets":[],"duration":10.0}
	var race := prepare_pattern("creator_racetrack",enemy.attack_parameters_for_turn("creator_racetrack",enemy.opening_attack.parameters,1),10)
	var indices: Array[int] = []
	for at in race.target_times:
		indices.append(p.target_times.size())
		p.target_times.append(at)
		p.targets.append(Vector2(-999,-999))
	p.segments.append({"pattern":"creator_racetrack","offset":0.0,"until":10.0,"params":race,"seed":seed_value,"target_indices":indices})
	var trial_rounds := rounds(model.members.size(),false)
	for round in trial_rounds: p.duration += float(round.seconds) + 0.5
	p.segments.append({"pattern":"creator_trials","offset":10.0,"until":p.duration,"params":{"rounds":trial_rounds,"hard":false},"seed":seed_value + 2027,"target_indices":[]})
	return prepare(p,model)

static func decree(params: Dictionary, time: float) -> Dictionary:
	if params.has("decree_steps"):
		var step: Dictionary = params.decree_steps[0]
		for entry in params.decree_steps:
			if time >= float(entry.at): step = entry
		return {"name":String(step.name),"preparing":time - float(step.at) < (0.8 if step.name == "INVERT" else 0.9)}
	var period := maxf(2.8,float(params.get("rule_period",4.5)))
	return {"name":["STILL","MOVE","REVERSE"][floori(time / period) % 3],"preparing":fposmod(time,period) < float(params.get("rule_warning",0.9))}
