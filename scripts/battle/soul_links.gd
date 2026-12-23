class_name BattleSoulLinks
extends RefCounted
## Battle-only distance pressure. Never changes movement or transfers normal hits.
const PATTERNS := ["mothers_thread", "shared_burden", "separate_paths", "memory_bloom", "gather_release"]
const EMPTY: Dictionary = {}
const NO_STEPS: Array = []
const ANCHORS := [Vector2(104,32), Vector2(184,80), Vector2(120,78), Vector2(192,34)]
var records: Array[Dictionary] = []
var _parameters: Dictionary = {}
var _members: Array[BattleParticipant] = []
var _hits: Array[int] = []
var _step_index := -1
var _alive_mask := -1
var _grace_until := 0.0
var _elapsed := 0.0
var _formation := ""
var _paths := false

static func prepare(pattern: String, parameters: Dictionary, seed_value: int, duration: float) -> Dictionary:
	var result := parameters.duplicate(true)
	var steps: Array[Dictionary] = []
	var shifts := int(result.get("link_shifts",0))
	for index in range(shifts + 1):
		steps.append({"at":index * duration / (shifts + 1),"formation":"chain" if pattern in ["separate_paths","memory_bloom"] else "pairs",
			"rotation":(seed_value + index) % 2,"max_distance":float(result.get("link_distance",164)),
			"tension_seconds":2.2,"grace":1.4,"paths":pattern == "separate_paths","moving_paths":bool(result.get("moving_paths",false)),"gather":pattern == "gather_release","command_seconds":float(result.get("command_seconds",3.2)),"release_warning":float(result.get("warning_time",1.3)),"min_release_distance":36.0})
	result["link_steps"] = steps
	return result

static func configuration(parameters: Dictionary, elapsed: float) -> Dictionary:
	var selected: Dictionary = EMPTY
	for step in parameters.get("link_steps",NO_STEPS):
		if float(step.at) > elapsed: break
		selected = step
	return selected

static func upcoming(parameters: Dictionary, elapsed: float) -> Dictionary:
	for step in parameters.get("link_steps",NO_STEPS):
		if float(step.at) > elapsed and float(step.at) - elapsed <= 1.4: return step
	return EMPTY

static func echo_position(config: Dictionary, elapsed: float, lane_index: int = 1) -> Vector2:
	var time := elapsed * 0.18
	var index := int(floor(time)) % ANCHORS.size()
	var free := Vector2(ANCHORS[index]).lerp(ANCHORS[(index + 1) % ANCHORS.size()],smoothstep(0,1,fmod(time,1)))
	var path := Vector2(60 + (lane_index + 2) % 4 * 56 + sin(elapsed * 0.65) * 8,56 + sin(elapsed * 0.85) * 24)
	var blend := smoothstep(0,1.4,elapsed - float(config.get("at",0)))
	if bool(config.get("paths",false)): return free.lerp(path,blend)
	if bool(config.get("previous_paths",false)): return path.lerp(free,blend)
	return free

static func lane_for(peer_id: int, parameters: Dictionary) -> int:
	var roster: Array = parameters.get("link_roster",NO_STEPS)
	if roster.size() == 1: return 1
	for index in range(roster.size()):
		if int(roster[index].peer_id) == peer_id: return index
	return 1

static func lane_center(index: int, elapsed: float, moving: bool) -> float:
	return 60.0 + index * 56.0 + (sin(elapsed * 0.65) * 8 if moving else 0.0)

func clear() -> void:
	records.clear()
	_parameters = EMPTY
	_members = []
	_hits.clear()
	_step_index = -1
	_alive_mask = -1
	_elapsed = 0
	_formation = ""
	_paths = false

func configure(parameters: Dictionary, members: Array[BattleParticipant]) -> void:
	clear()
	_parameters = parameters
	_members = members

func reconcile(elapsed: float) -> void:
	_elapsed = elapsed
	var steps: Array = _parameters.get("link_steps",NO_STEPS)
	var current := -1
	for index in range(steps.size()):
		if float(steps[index].at) > elapsed: break
		current = index
	var mask := 0
	for member in _members:
		if member.health > 0: mask |= 1 << member.slot
	if current == _step_index and mask == _alive_mask: return
	var old_mask := _alive_mask
	_step_index = current
	_alive_mask = mask
	if current < 0 or not bool(steps[current].get("active",true)):
		records.clear()
		return
	var config: Dictionary = steps[current]
	var living: Array[BattleParticipant] = []
	for member in _members:
		if member.health > 0: living.append(member)
	var formation := "solo" if living.size() == 1 else "chain" if living.size() == 3 or config.get("formation","pairs") == "chain" else "cross_pairs" if living.size() == 4 and int(config.get("rotation",0)) % 2 == 1 else "pairs"
	var paths := bool(config.get("paths",false))
	var preserve := old_mask == mask and _formation == formation and not records.is_empty() and (living.size() != 1 or _paths == paths)
	_formation = formation
	_paths = paths
	if preserve: return
	records.clear()
	_grace_until = elapsed + float(config.get("grace",1.4))
	if living.size() == 1:
		_add(living[0].peer_id,0)
	elif living.size() == 3 or config.get("formation","pairs") == "chain":
		for index in range(living.size() - 1): _add(living[index].peer_id,living[index + 1].peer_id)
	elif living.size() == 4 and int(config.get("rotation",0)) % 2 == 1:
		_add(living[0].peer_id,living[2].peer_id)
		_add(living[1].peer_id,living[3].peer_id)
	elif living.size() >= 2:
		for index in range(0,living.size() - 1,2): _add(living[index].peer_id,living[index + 1].peer_id)

func _add(a: int, b: int) -> void:
	records.append({"a":a,"b":b,"tension":0.0,"cooldown":0.0,"burst_until":0.0,"proximity":false})

func _member(peer_id: int) -> BattleParticipant:
	for member in _members:
		if member.peer_id == peer_id: return member
	return null

func partner_point(peer_id: int) -> Vector2:
	var config := configuration(_parameters,_elapsed)
	for record in records:
		if int(record.a) == peer_id:
			var partner := _member(int(record.b))
			return partner.position if partner != null else echo_position(config,_elapsed,lane_for(peer_id,_parameters))
		if int(record.b) == peer_id:
			var partner := _member(int(record.a))
			if partner != null: return partner.position
	return echo_position(config,_elapsed,lane_for(peer_id,_parameters))

func tick(delta: float, elapsed: float) -> Array[int]:
	reconcile(elapsed)
	_hits.clear()
	if records.is_empty(): return _hits
	var config := configuration(_parameters,elapsed)
	var preferred := float(config.get("max_distance",164))
	var limit := float(config.get("tension_seconds",2.2))
	for record in records:
		var a := _member(int(record.a))
		var b := _member(int(record.b))
		if a == null: continue
		var point := b.position if b != null else echo_position(config,elapsed,lane_for(a.peer_id,_parameters))
		record.cooldown = maxf(0,float(record.cooldown) - delta)
		if elapsed < _grace_until or record.cooldown > 0: record.tension = 0.0; continue
		var distance_squared := a.position.distance_squared_to(point)
		var stretched := distance_squared > preferred * preferred
		var close := false
		var pressure_limit := limit
		if bool(config.get("gather",false)):
			var period := float(config.get("command_seconds",3.2))
			var age := elapsed - float(config.at)
			var warning := float(config.get("release_warning",1.3))
			var minimum := float(config.get("min_release_distance",36))
			close = int(age / period) % 2 == 1 and fmod(age,period) >= warning and distance_squared < minimum * minimum
			if close: pressure_limit = maxf(0.55,minf(1.1,period - warning - 0.12))
		record.proximity = close
		record.tension = clampf(float(record.tension) + delta / pressure_limit * (1.0 if stretched or close else -1.8),0,1)
		if float(record.tension) < 1: continue
		if a.peer_id not in _hits: _hits.append(a.peer_id)
		if b != null and b.peer_id not in _hits: _hits.append(b.peer_id)
		record.tension = 0.0
		record.cooldown = 2.0
		record.burst_until = elapsed + 0.35
	return _hits
