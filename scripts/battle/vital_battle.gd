class_name BattleVital
extends RefCounted
const CENTER := Vector2(144,56)
const IDENTITIES := ["will","heart","mind","spark"]
const POOLS := {
"pacifist":["return_protocol","original_shape","memory_tide","four_names","heart_of_veyra","recombination"],
"neutral":["one_before_four","claim_of_will","claim_of_heart","claim_of_mind","claim_of_spark","remember_me","original_claim"],
"genocide":["keep_away","cut_the_thread","not_my_memory","empty_names","dead_world","refusal","final_disconnection"]}
const EXTRA := ["five_connection","five_end","lost_climax","no_connection","dead_pulse","final_refusal"]
const FINALS := {"pacifist":"FIVE HEARTBEATS","neutral":"THE LIFE I LOST","genocide":"I WILL NOT BECOME YOU"}
static func enabled(packet: Dictionary) -> bool: return packet.get("params",{}).get("vital_theme",false)
static func is_enemy(enemy: BattleEnemyDefinition) -> bool: return enemy != null and String(enemy.enemy_id).begins_with("vital_")
static func route(model: BattleModel) -> String: return String(model.enemy_state.get("vital_route",""))
static func component(packet: Dictionary, time: float) -> Dictionary:
	for part in packet.get("params",{}).get("segments",[]):
		if time>=float(part.offset) and time<float(part.until): return {"id":String(part.pattern).trim_prefix("vital_"),"time":time-float(part.offset),"offset":float(part.offset),"until":float(part.until),"params":part.params,"stage":String(part.get("vital_stage","")),"seed":int(part.seed)}
	return {"id":String(packet.get("pattern_id","")).trim_prefix("vital_"),"time":time,"offset":0.0,"until":float(packet.get("duration",10)),"params":packet.get("params",{}),"stage":"","seed":int(packet.get("seed",0))}
static func chambers(packet: Dictionary, time: float) -> bool: return component(packet,time).id=="four_names"
static func anchor(slot: int, time: float = 0) -> Vector2:
	return [Vector2(56,28),Vector2(232,28),Vector2(56,84),Vector2(232,84)][clampi(slot,0,3)] + Vector2(sin(time*0.6+slot)*7,0)
static func prepare(p: Dictionary, model: BattleModel) -> Dictionary:
	p["vital_theme"]=true
	p["vital_route"]=route(model)
	p["vital_roster"]=[]
	for member in model.members: p.vital_roster.append({"peer_id":member.peer_id,"slot":member.slot})
	p["vital_events"]=[]
	p["vital_anchors"]=[]
	p["vital_break_until"]=0.0
	var stage_seeds: Dictionary={}
	for part in p.get("segments",[]):
		var stage_id:=String(part.get("vital_stage",""))
		if not stage_seeds.has(stage_id): stage_seeds[stage_id]=int(part.seed)
		part.params["region_seed"]=stage_seeds[stage_id]
	return p
static func pool(enemy: BattleEnemyDefinition, model: BattleModel) -> Array[BattleAttackDefinition]:
	var size := enemy.attacks.size()
	if route(model)=="genocide":
		var ratio := float(model.enemy_health)/maxi(1,model.enemy_max_health)
		size=3 if ratio>0.7 else 5 if ratio>0.4 else 7
	elif route(model)=="neutral": size=3 if model.turn<3 else 5 if model.turn<5 else 7
	var result: Array[BattleAttackDefinition]=[]
	for i in range(size): result.append(enemy.attacks[i])
	return result
static func claim_act(model: BattleModel, act: BattleActDefinition) -> bool:
	if not model.is_act_available(act): return false
	if int(model.enemy_state.get("act_turn",-1))==model.turn: return false
	if route(model)=="pacifist":
		for member in model.members:
			if member.health>0 and member.command==BattleModel.Command.FIGHT: return false
	model.enemy_state["act_turn"]=model.turn
	return true
static func after_actions(model: BattleModel) -> void:
	var state := model.enemy_state
	if route(model)=="pacifist":
		state.coexistence=clampf(float(state.coexistence),0,100)
		if int(state.peace_step)>=5: state["final_ready"]=true
		if int(state.peace_step)>=6 and state.get("vital_affirmed",false) and model.final_attack_completed:
			state.coexistence=100.0
			model.enemy_friendly=true
	elif route(model)=="neutral":
		state.overlap=clampf(float(state.overlap),0,100)
		if int(state.peace_step)>=5: state["final_ready"]=true
	else:
		model.enemy_spareable=false
		model.enemy_friendly=false
static func complete_final(model: BattleModel) -> void:
	model.final_attack_completed=true
	model.enemy_state["vital_exhausted"]=true
	if route(model)=="pacifist": model.enemy_state.coexistence=maxf(85,float(model.enemy_state.coexistence))
	if route(model)=="genocide": model.enemy_state.severance=100.0
static func evaluate(model: BattleModel) -> bool:
	if model.members.is_empty(): model.outcome="cancelled"
	elif not model.alive(): model.outcome="defeat"
	elif not model.final_attack_completed: return false
	elif route(model)=="pacifist" and model.enemy_friendly: model.outcome="peaceful"
	elif route(model)=="neutral" and model.enemy_state.get("vital_decision_complete",false): model.outcome="defeated"
	elif route(model)=="genocide" and model.enemy_health<=0: model.outcome="killed"
	else: return false
	return true
static func meter(state: Dictionary) -> float:
	return float(state.get("coexistence",0) if state.get("vital_route","")=="pacifist" else state.get("overlap",0) if state.get("vital_route","")=="neutral" else state.get("severance",0))
static func meter_name(route_id: String) -> String:
	return "COEXISTENCE" if route_id=="pacifist" else "IDENTITY OVERLAP" if route_id=="neutral" else "SEVERANCE"
static func cue(packet: Dictionary, time: float) -> String:
	var c:=component(packet,time)
	if c.stage=="ALMOST ONE": return "Vital could let the Pulse restore him. Instead he tears himself free. Your four colors return."
	if c.stage=="VITAL RHYTHM": return "A fifth rhythm. Different. Compatible. Not a replacement."
	var cues := {"return_protocol":"I didn't do this. Move. I will break a lane open.","original_shape":"One shape cannot hold four lives.","memory_tide":"These memories are yours. Touch your color to reclaim them.","four_names":"Four names. Four lives. Keep them.","heart_of_veyra":"Near each other. Still yourselves.","recombination":"No. These aren't mine. They're yours. ACTION at your anchor.","one_before_four":"So much of me. Four lives I never lived.","claim_of_will":"I remember wanting to keep going. Was that me... or you?","claim_of_heart":"How can this feel so familiar?","claim_of_mind":"I can see where you will go. You can still choose differently.","claim_of_spark":"I remember being alive.","remember_me":"I remember this. You don't.","original_claim":"I was here before your names. ACTION breaks your claim lock.","keep_away":"Stay away from me.","cut_the_thread":"That connection does not give you a right to me.","not_my_memory":"No. I wasn't there. Those aren't mine.","empty_names":"Your names are yours. Not mine.","dead_world":"There's almost nothing left.","refusal":"I am not just the thing you get to become.","final_disconnection":"Keep your lives. I am cutting mine free.","five_connection":"Five lines. Nothing pulling. We can remain ourselves.","five_end":"Five heartbeats. Together. Apart. Still alive.","lost_climax":"I was alive. I cannot take your lives without your consent.","no_connection":"Even without me, you are yourselves.","dead_pulse":"I would rather end as myself... than wake up as what you became.","final_refusal":"One remaining line. I will cut it myself."}
	return String(cues.get(c.id,c.stage))

static func linked_safe(model: BattleModel, member: BattleParticipant) -> bool:
	for other in model.members:
		if other.peer_id!=member.peer_id and other.health>0:
			var distance:=member.position.distance_to(other.position)
			if distance>=15 and distance<=46: return true
	if model.members.size()<4:
		for slot in range(4):
			var occupied:=false
			for other in model.members:
				if other.slot==slot: occupied=true
			if not occupied:
				var distance:=member.position.distance_to(anchor(slot))
				if distance>=15 and distance<=46: return true
	return false
