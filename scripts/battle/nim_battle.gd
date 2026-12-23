class_name BattleNim
extends RefCounted
const PATTERNS := ["nim_soulbound_threads","nim_moonveil_waltz","nim_four_separate_lives","nim_echoes_of_vital","nim_the_convergence","nim_shattered_reflection"]
const EXTRA := ["nim_intervention","nim_void_opening"]
const NAMES := ["SOULBOUND THREADS","MOONVEIL WALTZ","FOUR SEPARATE LIVES","ECHOES OF VITAL","THE CONVERGENCE","SHATTERED REFLECTION"]
const CENTER := Vector2(144,56)
static func enabled(packet: Dictionary) -> bool:
	return bool(packet.get("params",{}).get("nim_theme",false))
static func component(packet: Dictionary, time: float) -> Dictionary:
	var p: Dictionary = packet.get("params",{})
	if not p.has("segments"): return {"pattern":String(packet.get("pattern_id","")),"params":p,"time":time,"offset":0.0,"until":float(packet.get("duration",10))}
	var result := {"pattern":"","params":{},"time":0.0,"offset":0.0,"until":0.0}
	for segment in p.segments:
		if time >= float(segment.offset) and time < float(segment.until):
			if not result.pattern.is_empty(): continue
			result = {"pattern":String(segment.pattern),"params":segment.params,"time":time-float(segment.offset),"offset":segment.offset,"until":segment.until}
	return result
static func component_for(packet: Dictionary, time: float, wanted: String) -> Dictionary:
	var p: Dictionary=packet.get("params",{})
	if not p.has("segments"):
		var single:=component(packet,time)
		return single if single.pattern==wanted else {}
	for segment in p.segments:
		if String(segment.pattern)==wanted and time>=float(segment.offset) and time<float(segment.until):
			return {"pattern":wanted,"params":segment.params,"time":time-float(segment.offset),"offset":segment.offset,"until":segment.until}
	return {}
static func stage(packet: Dictionary, time: float) -> Dictionary:
	for step in packet.get("params",{}).get("nim_stages",[]):
		if time >= float(step.at) and time < float(step.until): return step
	return {}
static func chambers(packet: Dictionary, time: float) -> bool:
	return component(packet,time).pattern == PATTERNS[2]
static func phase(model: BattleModel) -> int:
	var ratio := float(model.enemy_health) / maxf(1,model.enemy_max_health)
	var health_phase := 1 if ratio > 0.75 else 2 if ratio > 0.5 else 3 if ratio > 0.25 else 4
	var peaceful_phase := 2 if int(model.enemy_state.get("peace_step",0)) >= 3 else 1
	return maxi(health_phase,peaceful_phase)
static func pool(enemy: BattleEnemyDefinition, model: BattleModel) -> Array[BattleAttackDefinition]:
	var size := 3 if phase(model) == 1 else 5 if phase(model) == 2 else 6
	var result: Array[BattleAttackDefinition] = []
	for attack in enemy.attacks:
		if PATTERNS.find(String(attack.pattern_id)) < size: result.append(attack)
	return result
static func prepare(p: Dictionary, model: BattleModel, pattern: String = "") -> Dictionary:
	p["nim_theme"] = true
	if pattern in [PATTERNS[0],PATTERNS[4]]:
		var key: String="first_threads" if pattern==PATTERNS[0] else "first_convergence"
		p[key]=not bool(model.enemy_state.get(key+"_seen",false))
		model.enemy_state[key+"_seen"]=true
	p["nim_roster"] = []
	for member in model.members: p.nim_roster.append({"peer_id":member.peer_id,"slot":member.slot})
	p["nim_events"] = []
	p["nim_break_until"] = 0.0
	p["nim_phase"] = phase(model)
	model.enemy_state["nim_phase"] = p.nim_phase
	p["nim_pull_scale"] = float(model.enemy_state.get("next_pull_scale",1))
	model.enemy_state["next_pull_scale"] = 1.0
	if p.has("segments"):
		p["nim_stages"] = []
		for segment in p.segments:
			segment.params["nim_roster"] = p.nim_roster
			segment.params["nim_phase"] = p.nim_phase
			var name := String(segment.get("nim_stage",""))
			if not name.is_empty(): p.nim_stages.append({"at":segment.offset,"until":segment.until,"name":name})
	return p
static func meter_label(value: float) -> String:
	return "STABLE SEPARATION" if value < 25 else "DRAWING TOGETHER" if value < 50 else "UNSTABLE" if value < 75 else "CRITICAL" if value < 100 else "CONVERGENCE BREAK"
static func gain(kind: String) -> float:
	match kind:
		"nim_thread": return 10
		"nim_echo": return 10
		"nim_overlap": return 15
		"nim_core": return 20
		"nim_crescent": return 5
	return 0
static func claim_act(model: BattleModel, act: BattleActDefinition) -> bool:
	if not model.is_act_available(act): return false
	if act.act_id == &"spare":
		for member in model.members:
			if member.health>0 and member.command==BattleModel.Command.FIGHT: return false
		return model.enemy_spareable and bool(model.enemy_state.get("nim_choices_complete",false))
	if int(model.enemy_state.get("act_turn",-1)) == model.turn: return false
	for member in model.members:
		if member.health > 0 and member.command == BattleModel.Command.FIGHT:
			model.log.append("Nim cannot hear the promise over an attack. Speak together next turn.")
			return false
	model.enemy_state["act_turn"] = model.turn
	return true
static func after_act(model: BattleModel, id: StringName) -> void:
	if id == &"reassure": model.enemy_state.convergence = maxf(0,float(model.enemy_state.convergence)-10)
	if id == &"resist":
		model.enemy_state.convergence = maxf(0,float(model.enemy_state.convergence)-20)
		model.enemy_state.next_pull_scale = 0.7
static func after_actions(model: BattleModel) -> void:
	model.enemy_state["convergence"] = clampf(float(model.enemy_state.get("convergence",0)),0,100)
	if model.final_attack_completed:
		model.enemy_state["peace_stage"] = "TRUST" if model.enemy_spareable else "PROMISE_AVAILABLE"
	elif int(model.enemy_state.get("peace_step",0)) >= 4: model.enemy_state["peace_stage"] = "FINAL_DESPERATION"
static func complete_final(model: BattleModel) -> void:
	model.final_attack_completed = true
	model.enemy_state["nim_exhausted"] = true
	model.enemy_state["convergence_survived"] = true
	model.enemy_state["peace_stage"] = "PROMISE_AVAILABLE"
	model.log = ["Nim breaks her own spell. The four Souls remain themselves."]
static func cue(packet: Dictionary, time: float) -> String:
	var phase := stage(packet,time)
	if phase.is_empty():
		var c := component(packet,time)
		if c.pattern == PATTERNS[0] and c.params.get("first_threads",false):
			if float(c.time)<3: return "Stay apart... please."
			if float(c.time)<6: return "You don't understand what happens when you become one."
		if c.pattern == PATTERNS[4]:
			if not c.params.get("first_convergence",false): return "I cannot let you make the same mistake."
			if float(c.time) < 3: return "DO YOU FEEL IT?!"
			if float(c.time) < 6: return "THAT PULL?!"
			return "THIS IS WHAT I'M TRYING TO SAVE YOU FROM!"
		if c.pattern==PATTERNS[1] and float(c.time)<4: return "I once thought beauty could hide what we had done."
		if c.pattern==PATTERNS[2]: return "You are four lives now." if float(c.time)<5 else "Four dreams. Four futures. Don't throw that away."
		if c.pattern==PATTERNS[3]: return "Before you had names..." if float(c.time)<3 else "Before you had choices..." if float(c.time)<6 else "...there was only him."
		if c.pattern==PATTERNS[5]: return "We thought we could decide what life should be." if float(c.time)<5 else "I won't make that mistake again."
		return ""
	var age := time-float(phase.at)
	match String(phase.name):
		"SEPARATION": return "You are four lives now." if age < 6 else "Four dreams. Four futures."
		"ATTRACTION": return "Stay apart... please."
		"RESISTANCE": return "I won't let the Pulse choose for you."
		"ALMOST ONE":
			if age < 3.5: return "YOU ARE NOT PIECES OF SOMEONE ELSE!"
			if age < 7: return "YOU ARE ALIVE!"
			if age < 10.5: return "YOU ARE YOUR OWN PEOPLE!"
			return "SO WHY ARE YOU SO WILLING TO DISAPPEAR?!"
		"NIM'S INTERVENTION": return "No! Not like this." if age < 4 else "I will not let you disappear."
	return ""
