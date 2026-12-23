class_name BattleNimRules
extends RefCounted
## Host-owned sparse history/event locks. Clients replay compact locked paths.
var history: Array[Dictionary] = []
var _sample_at := 0.0
var _event_at := 0.0
var _echo_events := 0
var _core_at := 0.0
var _component := ""
var _thread_since: Dictionary = {}
var _resolved_core := false
func reset() -> void:
	history.clear()
	_thread_since.clear()
	_sample_at = 0
	_event_at = 0
	_echo_events = 0
	_core_at = 0
	_component = ""
	_resolved_core = false
static func points(model: BattleModel) -> Dictionary:
	var positions: Dictionary = {}
	for member in model.members:
		if member.health > 0: positions[member.peer_id] = member.position
	return positions
func attraction(packet: Dictionary, time: float, model: BattleModel, member: BattleParticipant, speed: float) -> Vector2:
	var c := BattleNim.component(packet,time)
	if time < float(packet.params.get("nim_pull_broken_until",0)) or c.pattern in BattleNim.EXTRA or BattleNim.chambers(packet,time): return Vector2.ZERO
	var strong: bool = c.pattern == BattleNim.PATTERNS[4] or not BattleNim.stage(packet,time).is_empty()
	var light: bool = c.pattern in [BattleNim.PATTERNS[0],BattleNim.PATTERNS[5]] or int(packet.params.get("nim_phase",1)) >= 3
	if not strong and not light: return Vector2.ZERO
	if c.pattern == BattleNim.PATTERNS[4] and float(c.time) >= float(c.until)-float(c.offset)-0.8: return Vector2.ZERO
	var state := {"mode":"point","point":BattleNim.CENTER,"start":0.35 if strong else 0.18,"end":0.67 if strong else 0.43,"ramp_seconds":8.0,"max_fraction":0.72}
	if not strong and model.members.size() > 1: state.mode = "centroid"
	var scale := float(packet.params.get("nim_pull_scale",1)) * (1.12 if float(model.enemy_state.get("convergence",0)) >= 75 else 1.0)
	state.start = float(c.params.get("pull_start",state.start))*scale
	state.end = float(c.params.get("pull_end",state.end))*scale
	state.max_fraction = clampf(float(c.params.get("max_pull_fraction",0.72)),0,0.78)
	return SoulAttraction.force(member.position,member.peer_id,points(model),state,float(c.time),speed)
func tick(packet: Dictionary, time: float, model: BattleModel) -> bool:
	var c := BattleNim.component(packet,time)
	var key := "%s:%s" % [c.offset,c.pattern]
	if key != _component:
		_component = key
		history.clear()
		_thread_since.clear()
		_echo_events = 0
		_event_at = time + 1.6
		_sample_at = time
		_core_at = time + 1.25
		_resolved_core = false
	if time < float(packet.params.get("nim_break_until",0)): return false
	var changed := false
	var events: Array = packet.params.get("nim_events",[])
	for index in range(events.size()-1,-1,-1):
		if time >= float(events[index].until): events.remove_at(index); changed = true
	var living := points(model)
	var echo_component := BattleNim.component_for(packet,time,BattleNim.PATTERNS[3])
	if not echo_component.is_empty():
		if time >= _sample_at:
			_sample_at = time + 0.25
			history.append({"at":time,"points":living})
			while history.size() > 14: history.pop_front()
		if time >= _event_at and history.size() >= 6 and _echo_events < int(echo_component.params.get("count",12)):
			_event_at = time + maxf(0.4,float(echo_component.params.get("echo_interval",1.6)))
			_echo_events += 1
			for peer in living:
				var path: Array[Vector2] = []
				for sample in history:
					if sample.points.has(peer) and float(sample.at) <= time-0.25: path.append(sample.points[peer])
				if path.size() < 2: continue
				if path.size() > 4: path.assign(path.slice(path.size()-4))
				events.append({"kind":"nim_echo","peer":peer,"points":path,"at":time,"until":minf(float(echo_component.until),time+2.75),"warning":0.8,"step":clampf(0.25*125.0/maxf(1,float(echo_component.params.get("speed",125))),0.12,0.4),"drift":true})
			changed = true
	if time>=float(packet.params.get("nim_pull_broken_until",0)) and (c.pattern in [BattleNim.PATTERNS[0],BattleNim.PATTERNS[4]] or String(BattleNim.stage(packet,time).get("name","")) == "RESISTANCE"):
		var keys := living.keys()
		for i in range(keys.size()):
			var peer := int(keys[i])
			var a: Vector2 = living[peer]
			var b: Vector2 = BattleNim.CENTER if keys.size() == 1 else living[keys[(i+1)%keys.size()]]
			var close := a.distance_to(b) < (32 if keys.size() == 1 else 38)
			if not close: _thread_since.erase(peer); continue
			if not _thread_since.has(peer): _thread_since[peer] = time
			if time-float(_thread_since[peer]) >= 0.9:
				_thread_since[peer] = time + 1.0
				events.append({"kind":"nim_thread","a":a,"b":b,"at":time,"until":minf(float(c.until),time+1.0),"warning":0.75})
				changed = true
	if c.pattern == BattleNim.PATTERNS[4]:
		if time>=float(packet.params.get("nim_pull_broken_until",0)) and time >= _core_at and float(c.time) < float(c.until)-float(c.offset)-0.8:
			_core_at = time + 0.85
			for member in model.members:
				if member.health > 0 and member.position.distance_to(BattleNim.CENTER) < 25:
					model.enemy_state.convergence = minf(100,float(model.enemy_state.convergence)+15)
					changed = true
		if float(c.time) >= float(c.until)-float(c.offset)-0.8 and not _resolved_core:
			_resolved_core = true
			model.enemy_state["convergence_survived"] = model.alive()
			model.enemy_state.convergence = maxf(0,float(model.enemy_state.convergence)-5)
			changed = true
	if c.pattern == BattleNim.PATTERNS[5] and time >= _event_at:
		_event_at = time + 1.8
		for peer in living:
			events.append({"kind":"nim_overlap","center":living[peer],"at":time,"until":minf(float(c.until),time+1.4),"warning":1.0})
		changed = true
	while events.size() > 32: events.pop_front()
	packet.params["nim_events"] = events
	return changed
func add_hit(model: BattleModel, kind: String) -> void:
	model.enemy_state.convergence = minf(100,float(model.enemy_state.get("convergence",0))+BattleNim.gain(kind))
func break_spell(packet: Dictionary, time: float, model: BattleModel) -> void:
	model.enemy_state.convergence = 45.0
	model.enemy_state["nim_break_serial"] = int(model.enemy_state.get("nim_break_serial",0))+1
	packet.params["nim_break_until"] = time + 1.25
	packet.params["nim_cancel_before"] = time + 1.25
	packet.params["nim_pull_broken_until"] = float(BattleNim.component(packet,time).until)
	packet.params["nim_events"] = []
	history.clear()
	_thread_since.clear()
	model.log = ["No! Not like this. Nim destroys her own spell."]
func frame(model: BattleModel, packet: Dictionary, time: float) -> Dictionary:
	return {"alive_peers":model.members.filter(func(m: BattleParticipant) -> bool: return m.health>0).map(func(m: BattleParticipant) -> int: return m.peer_id),"convergence":float(model.enemy_state.get("convergence",0)),"break_serial":int(model.enemy_state.get("nim_break_serial",0)),"break_until":float(packet.get("params",{}).get("nim_break_until",0)),"chambers":BattleNim.chambers(packet,time),"exhausted":bool(model.enemy_state.get("nim_exhausted",false))}
