class_name BattleMomentum
extends RefCounted
## One host-owned momentum/obstacle model; Brace is per participant.
const OBSTACLES := [{"id":"west_high","position":Vector2(8,24),"health":2},{"id":"east_high","position":Vector2(280,24),"health":2},{"id":"west_low","position":Vector2(8,88),"health":2},{"id":"east_low","position":Vector2(280,88),"health":2},{"id":"final_plate","position":Vector2(280,56),"health":1}]
var obstacles: Array[Dictionary] = []
var _processed: Dictionary = {}
var _committed: Dictionary = {}
var stagger_until := 0.0
var final_redirected := false
static func enabled(packet: Dictionary) -> bool:
	return String(packet.get("pattern_id","")) in BattleMomentumPatterns.PATTERNS or bool(packet.get("params",{}).get("momentum_theme",false))
static func tier(value: float) -> int: return 0 if value < 34 else 1 if value < 67 else 2
func reset() -> void:
	obstacles.assign(OBSTACLES.duplicate(true))
	final_redirected = false
	begin_attack()
func begin_attack() -> void:
	_processed.clear()
	_committed.clear()
	stagger_until = 0
func prepare(params: Dictionary, model: BattleModel, final_attack: bool = false) -> Dictionary:
	params["momentum_theme"] = true
	params["momentum_obstacles"] = obstacles.duplicate(true)
	params["momentum_stops"] = {}
	model.enemy_state["momentum"] = clampf(float(model.enemy_state.get("momentum",35)),0,100)
	if final_attack: model.enemy_state.momentum = maxf(85,float(model.enemy_state.momentum))
	params["momentum_tier"] = tier(float(model.enemy_state.momentum))
	for segment in params.get("segments",[]): segment.params["momentum_tier"] = params.momentum_tier
	return params
func commit(elapsed: float, packet: Dictionary, model: BattleModel) -> bool:
	var changed := false
	for index in range(packet.params.get("segments",[]).size()):
		var segment: Dictionary = packet.params.segments[index]
		if elapsed < float(segment.offset) or _committed.has(index): continue
		_committed[index] = true
		segment.params["momentum_tier"] = tier(float(model.enemy_state.get("momentum",35)))
		changed = true
	return changed
func tick(elapsed: float, packet: Dictionary, model: BattleModel, hazards: Array[Dictionary]) -> bool:
	var changed := false
	for hazard in hazards:
		if hazard.get("kind","") != "iron_rush" or not hazard.damaging or _processed.has(hazard.charge_id): continue
		var nearest: Dictionary = {}
		var distance := INF
		for obstacle in obstacles:
			if int(obstacle.health) <= 0: continue
			if obstacle.id == "final_plate" and not _final_rush_active(packet,elapsed): continue
			var offset: Vector2 = Vector2(obstacle.position) - Vector2(hazard.origin)
			var along := offset.dot(hazard.direction)
			if along < 0 or along > float(hazard.length): continue
			var line_point: Vector2 = Vector2(hazard.origin) + Vector2(hazard.direction) * along
			if line_point.distance_squared_to(obstacle.position) <= pow(12 + float(hazard.radius),2) and along < distance:
				nearest = obstacle
				distance = along
		if not nearest.is_empty() and float(hazard.progress) >= distance:
			_processed[hazard.charge_id] = true
			nearest.health = maxi(0,int(nearest.health) - 1)
			packet.params.momentum_stops[hazard.charge_id] = {"position":nearest.position,"at":elapsed}
			model.enemy_state["momentum"] = maxf(0,float(model.enemy_state.get("momentum",35)) - 22)
			model.enemy_state["staggered_once"] = true
			stagger_until = elapsed + 0.7
			if _final_rush_active(packet,elapsed):
				nearest.health = 0
				final_redirected = true
				model.enemy_state.momentum = 0
			packet.params["momentum_obstacles"] = obstacles.duplicate(true)
			changed = true
		elif float(hazard.progress) >= float(hazard.length):
			_processed[hazard.charge_id] = true
			model.enemy_state["momentum"] = 0 if _final_rush_active(packet,elapsed) else minf(100,float(model.enemy_state.get("momentum",35)) + 7)
			changed = true
	return changed
static func _final_rush_active(packet: Dictionary, elapsed: float) -> bool:
	for segment in packet.get("params",{}).get("segments",[]):
		if elapsed >= float(segment.offset) and elapsed < float(segment.until) and segment.params.get("final_rush",false): return true
	return false
static func force_at(hazards: Array[Dictionary], point: Vector2) -> Vector2:
	var force := Vector2.ZERO
	for hazard in hazards:
		if hazard.get("kind","") != "ground_wave" or not hazard.damaging: continue
		var distance := point.distance_to(hazard.center)
		if absf(distance - float(hazard.radius)) > 14: continue
		var angle := Vector2(hazard.center).angle_to_point(point)
		if absf(wrapf(angle - float(hazard.gap_angle),-PI,PI)) <= float(hazard.gap_width) * 0.5: continue
		force += Vector2(hazard.center).direction_to(point) * float(hazard.get("push",26))
	return force.limit_length(30)
func snapshot(model: BattleModel, packet: Dictionary, elapsed: float) -> Dictionary:
	if not enabled(packet): return {}
	return {"momentum":roundi(float(model.enemy_state.get("momentum",35))),"staggered":elapsed < stagger_until,"final_redirected":final_redirected}
