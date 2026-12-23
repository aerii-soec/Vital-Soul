class_name BattleVitalRules
extends RefCounted
## Host-only meter, target locks and per-identity anchor validation.
var _component := ""
var _sample_at := 0.0
var _pressure_at := 0.0
var _previous: Dictionary={}
var _claim_started := false
func reset() -> void:
	_component=""
	_sample_at=0
	_pressure_at=0
	_previous.clear()
	_claim_started=false
func geometry(packet: Dictionary, time: float) -> Dictionary:
	var c:=BattleVital.component(packet,time)
	var steps: Array=[]
	if c.id in ["dead_world","dead_pulse"]:
		for i in range(ceili(float(c.time)/3)+1):
			var shape:=BattleArenaMorph.set_size(Vector2(180,112))
			shape.center=Vector2(90 if posmod(int(c.params.get("region_seed",c.seed))+i,2)==0 else 198,56)
			shape.at=i*3.0+0.6
			shape.seconds=0.4
			shape.warning=1.0
			steps.append(shape)
	elif c.stage=="FINAL REFUSAL":
		steps=[BattleArenaMorph.morph_to("SMALL",1,0.6)]
	return BattleArenaMorph.sample(steps,float(c.time))
func force(packet: Dictionary, time: float, model: BattleModel, member: BattleParticipant, speed: float) -> Vector2:
	var c:=BattleVital.component(packet,time)
	if BattleVital.chambers(packet,time) or time<float(packet.params.get("vital_release_until",0)): return Vector2.ZERO
	if c.id in ["five_connection","five_end","no_connection"]: return Vector2.ZERO
	if c.id=="final_refusal" and time>float(c.until)-2: return Vector2.ZERO
	if c.id=="lost_climax" and time>float(c.until)-1: return Vector2.ZERO
	var fraction := 0.0
	var sign_value := 1.0
	if BattleVital.route(model)=="pacifist" and c.id in ["return_protocol","recombination"]: fraction=0.4 if c.id=="return_protocol" else 0.65
	elif BattleVital.route(model)=="neutral":
		if c.id=="one_before_four": fraction=0.4; sign_value=1 if floori(float(c.time)/2)%2==0 else -1
		if c.id in ["original_claim","lost_climax"]: fraction=0.65
		if c.stage=="ALMOST VITAL": fraction=0.5
	elif c.id in ["keep_away","refusal","final_refusal"]: fraction=0.65; sign_value=-1
	for anchor in packet.params.get("vital_anchors",[]):
		if int(anchor.peer)==member.peer_id and anchor.get("broken",false): fraction*=0.35
	if c.id in ["original_claim","lost_climax"]:
		match member.slot:
			0: fraction*=0.95
			1: fraction*=0.45+0.55*maxf(0,sin(float(c.time)*3))
			2: fraction*=0.55 if fposmod(float(c.time),2.0)<1.2 else 1.0
			3: fraction*=1.0 if fposmod(float(c.time),1.4)<0.3 else 0.25
	var direction: Vector2=member.position.direction_to(BattleVital.CENTER)
	if direction==Vector2.ZERO: direction=Vector2.DOWN
	return direction*speed*fraction*sign_value
func action(packet: Dictionary, time: float, model: BattleModel, member: BattleParticipant) -> bool:
	if member.health<=0 or member.focus_action_cooldown>0: return false
	for item in packet.params.get("vital_anchors",[]):
		if int(item.peer)!=member.peer_id or item.get("broken",false): continue
		if member.position.distance_to(item.point)>23: return false
		item.broken=true
		member.focus_action_cooldown=0.3
		if BattleVital.route(model)=="pacifist":
			model.enemy_state.coexistence=minf(85,float(model.enemy_state.coexistence)+3)
			model.enemy_state.pressure=maxf(0,float(model.enemy_state.pressure)-20)
		else: model.enemy_state.overlap=maxf(0,float(model.enemy_state.overlap)-20)
		return true
	return false
func tick(packet: Dictionary, time: float, delta: float, model: BattleModel) -> bool:
	var c:=BattleVital.component(packet,time)
	var key := "%s:%s" % [c.id,c.offset]
	var changed := false
	var anchors: Array=packet.params.get("vital_anchors",[])
	if key!=_component:
		if not _component.is_empty() and BattleVital.route(model)=="pacifist" and ("four_names" in _component or "recombination" in _component):
			model.enemy_state.coexistence=minf(85,float(model.enemy_state.coexistence)+5)
		_component=key
		_sample_at=time
		_pressure_at=time+1.3
		_previous.clear()
		anchors.clear()
		_claim_started=c.id in ["recombination","original_claim","lost_climax"]
		if _claim_started:
			for member in model.members:
				if member.health>0: anchors.append({"peer":member.peer_id,"slot":member.slot,"point":BattleVital.anchor(member.slot),"broken":false})
		changed=true
	var events: Array=packet.params.get("vital_events",[])
	for i in range(events.size()-1,-1,-1):
		if time>=float(events[i].until): events.remove_at(i); changed=true
	if time>=_sample_at:
		_sample_at=time+1.6
		for member in model.members:
			if member.health<=0: continue
			if c.id=="claim_of_mind":
				var previous: Vector2=_previous.get(member.peer_id,member.position)
				var predicted: Vector2=(member.position+(member.position-previous).limit_length(30)).clamp(Vector2(15,15),Vector2(273,97))
				events.append({"at":time,"until":minf(float(c.until),time+1.8),"point":predicted,"warning":1.3,"radius":14.0,"peer":member.peer_id})
			_previous[member.peer_id]=member.position
		changed=true
	while events.size()>16: events.pop_front()
	packet.params.vital_events=events
	packet.params.vital_anchors=anchors
	packet.params["vital_downed"]=[]
	for member in model.members:
		member.focus_action_cooldown=maxf(0,member.focus_action_cooldown-delta)
		if member.health<=0: packet.params.vital_downed.append(member.peer_id)
	if time>=_pressure_at:
		_pressure_at=time+0.9
		for member in model.members:
			if member.health<=0: continue
			var inner := member.position.distance_to(BattleVital.CENTER)<30
			if BattleVital.route(model)=="pacifist":
				if c.id in ["return_protocol","recombination"] and inner: model.enemy_state.pressure=minf(100,float(model.enemy_state.pressure)+15)
				if c.id=="memory_tide" and member.position.distance_to(BattleVital.anchor(member.slot,time))<18:
					var flag := "memory_%s_%s" % [model.turn,member.slot]
					if not model.enemy_state.get(flag,false):
						model.enemy_state[flag]=true
						model.enemy_state.coexistence=minf(85,float(model.enemy_state.coexistence)+3)
			elif BattleVital.route(model)=="neutral":
				if c.id in ["original_claim","lost_climax"] and inner: model.enemy_state.overlap=minf(100,float(model.enemy_state.overlap)+12)
				if c.id=="claim_of_heart":
					for other in model.members:
						if other.peer_id!=member.peer_id and other.health>0 and other.position.distance_to(member.position)<20: model.enemy_state.overlap=minf(100,float(model.enemy_state.overlap)+4)
		if _claim_started and float(c.time)>4:
			for item in anchors:
				if not item.get("broken",false):
					var field: String="pressure" if BattleVital.route(model)=="pacifist" else "overlap"
					model.enemy_state[field]=minf(100,float(model.enemy_state.get(field,0))+3)
		if BattleVital.route(model)=="genocide" and c.id=="final_disconnection": model.enemy_state.severance=minf(99,float(model.enemy_state.severance)+3)
		changed=true
	return changed
func hit(model: BattleModel, kind: String) -> void:
	if kind=="vital_break": return
	if BattleVital.route(model)=="neutral": model.enemy_state.overlap=minf(100,float(model.enemy_state.overlap)+(15 if kind in ["vital_memory_core","vital_prediction"] else 8))
	elif BattleVital.route(model)=="genocide": model.enemy_state.severance=minf(100,float(model.enemy_state.severance)+(10 if kind=="vital_will" else 5))
	elif kind=="vital_pulse": model.enemy_state.pressure=minf(100,float(model.enemy_state.pressure)+6)
func break_identity(packet: Dictionary, time: float, model: BattleModel) -> bool:
	var r:=BattleVital.route(model)
	if r=="genocide": return false
	var field := "pressure" if r=="pacifist" else "overlap"
	if float(model.enemy_state.get(field,0))<100: return false
	model.enemy_state[field]=45.0
	if r=="pacifist": model.enemy_state.coexistence=maxf(0,float(model.enemy_state.coexistence)-5)
	packet.params["vital_break_until"]=time+1.2
	packet.params["vital_release_until"]=float(BattleVital.component(packet,time).until)
	packet.params["vital_cancel_before"]=float(BattleVital.component(packet,time).offset)+0.01
	packet.params.vital_events=[]
	model.enemy_state["identity_break_until"]=time+1.2
	model.log=["Vital breaks the recombination. Four names remain." if r=="pacifist" else "VITAL... No. Four names force their way back."]
	return true
