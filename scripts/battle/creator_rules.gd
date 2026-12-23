class_name BattleCreatorRules
extends RefCounted
## Host records bounded history/events; both sides render the same locked event paths.
var history: Array[Dictionary] = []
var echoes: Dictionary = {}
var _sample_at := 0.0
var _event_at := 0.0
var _component_offset := -1.0
var _previous: Dictionary = {}
var _pool: Array[Dictionary] = []
var _active: Array[Dictionary] = []
func reset() -> void:
	history.clear()
	echoes.clear()
	_previous.clear()
	_sample_at = 0
	_event_at = 0
	_component_offset = -1
	_pool.clear()
	for _i in range(272): _pool.append({"shape":"circle","center":Vector2.ZERO,"radius":5.0,"size":Vector2.ZERO,"damaging":false,"kind":"","for_peer":0})
func tick(packet: Dictionary, time: float, model: BattleModel, intents: Dictionary) -> bool:
	var component := BattleJherome.component(packet,time)
	var pattern := String(component.pattern)
	if float(component.offset) != _component_offset:
		_component_offset = component.offset
		history.clear()
		echoes.clear()
		_previous.clear()
		_event_at = time + 1
		_sample_at = time
	if time >= _sample_at:
		_sample_at = time + 0.1
		var points: Dictionary = {}
		for m in model.members:
			if m.health > 0: points[m.peer_id] = m.position
		history.append({"time":time,"points":points})
		while history.size() > 36: history.pop_front()
	if pattern == "echoes_of_the_written":
		echoes.clear()
		var copies := clampi(int(component.params.get("echo_copies",4)),1,4)
		var spacing := clampf(float(component.params.get("echo_spacing",0.35)),0.15,0.45)
		for member in model.members:
			if member.health <= 0: continue
			var ghosts: Array[Vector2] = []
			for copy in range(copies):
				var delayed := time - float(component.params.get("echo_delay",1.4)) - copy * spacing
				var point := Vector2.ZERO
				var found := false
				for sample in history:
					if float(sample.time) <= delayed and sample.points.has(member.peer_id):
						point = sample.points[member.peer_id]
						found = true
				if found: ghosts.append(point)
			if not ghosts.is_empty(): echoes[member.peer_id] = ghosts
	if time < _event_at or pattern not in ["echoes_of_the_written","authors_decree"]: return false
	_event_at = time + maxf(0.4,float(component.params.get("event_interval",0.50 if component.params.get("hard",false) else 0.70)))
	var events: Array = packet.params.get("creator_events",[]).filter(func(event: Dictionary) -> bool: return time < float(event.until))
	var changed := false
	for member in model.members:
		if member.health <= 0: continue
		var key := member.peer_id
		if pattern == "echoes_of_the_written" and echoes.has(key):
			var ghosts: Array = echoes[key]
			for ghost in ghosts:
				var origin: Vector2 = ghost
				events.append({"kind":"echo_ink","peer":key,"at":time,"until":minf(float(component.until),time + float(component.params.get("echo_lifetime",2.5))),"from":origin,"to":member.position,"fan":clampi(int(component.params.get("echo_fan",1)),1,2),"speed":float(component.params.get("echo_speed",260)),"warning":float(component.params.get("event_warning",0.7))})
			changed = true
		elif pattern == "authors_decree":
			var decree := BattleJherome.decree(component.params,float(component.time))
			var rule := String(decree.name)
			var moved := Vector2(_previous.get(key,member.position)).distance_to(member.position)
			var active_window := not bool(decree.preparing)
			var intended: Vector2 = intents.get(key,{}).get("movement",Vector2.ZERO)
			if active_window and (rule == "STILL" and moved > float(component.params.get("still_deadzone",2.5)) and intended.length() > 0.2 or rule == "MOVE" and moved < float(component.params.get("move_minimum",2.5))):
				events.append({"kind":"decree_ink","peer":key,"at":time,"until":minf(float(component.until),time + (1.8 if component.params.get("mercy",false) else 1.2)),"from":member.position,"to":member.position,"warning":float(component.params.get("event_warning",0.7))})
				changed = true
		_previous[key] = member.position
	var budget := 128 if pattern == "echoes_of_the_written" else 24
	while events.size() > budget: events.pop_front()
	packet.params["creator_events"] = events
	return changed
func hazards(packet: Dictionary, time: float) -> Array[Dictionary]:
	_active.clear()
	if _pool.is_empty(): reset()
	var cursor := 0
	for event in packet.get("params",{}).get("creator_events",[]):
		var age := time - float(event.at)
		if age < 0 or time >= float(event.until) or cursor >= _pool.size(): continue
		for shot in range(int(event.get("fan",1))):
			if cursor >= _pool.size(): break
			var h: Dictionary = _pool[cursor]
			cursor += 1
			h.kind = event.kind
			h.for_peer = int(event.peer)
			h.radius = 9.0 if event.kind == "decree_ink" else 4.0
			var direction := Vector2(event.from).direction_to(event.to)
			if direction.is_zero_approx(): direction = Vector2.RIGHT
			# Separate visible warning points predict the two fixed parallel shots.
			h.center = Vector2(event.from) + direction.orthogonal() * (shot - (int(event.get("fan",1)) - 1) * 0.5) * 16
			var warning := float(event.get("warning",0.7))
			h.damaging = age >= warning
			if event.kind == "echo_ink" and age >= warning: h.center += direction * (age - warning) * float(event.get("speed",260))
			_active.append(h)
	var component := BattleJherome.component(packet,time)
	if component.pattern == "echoes_of_the_written":
		for peer in echoes:
			var ghosts: Array = echoes[peer]
			for copy in range(ghosts.size()):
				if cursor >= _pool.size(): break
				var h: Dictionary = _pool[cursor]
				cursor += 1
				h.kind = "written_echo"
				h.center = ghosts[copy]
				h.radius = 7.0
				h.for_peer = int(peer)
				var spacing := clampf(float(component.params.get("echo_spacing",0.35)),0.15,0.45)
				h.damaging = not component.params.get("mercy",false) and float(component.time) >= float(component.params.get("echo_delay",1.4)) + copy * spacing + 0.8
				_active.append(h)
	return _active
