class_name BattleFlowField
extends RefCounted
## Replicated attack schedule, sampled identically by host and presentation.
## No additional Soul mode, RPC stream, or input action.
const PATTERNS := ["gentle_current", "ripple_path", "drift_orbs", "undertow", "still_point"]
const EMPTY: Dictionary = {}
const NO_STEPS: Array = []
const DIRECTIONS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
const BLEND := 1.0
const MAX_STRENGTH := 34.0

static func prepare(pattern: String, parameters: Dictionary, seed_value: int, duration: float) -> Dictionary:
	var result := parameters.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var steps: Array[Dictionary] = []
	var count := int(result.get("flow_changes", 1)) + 1
	var direction := rng.randi_range(0, 3)
	for index in range(count):
		if index > 0: direction = (direction + (1 if rng.randi_range(0, 1) == 0 else 3)) % 4
		var strength := minf(MAX_STRENGTH, float(result.get("flow_strength", 18.0)))
		if pattern == "undertow": strength = lerpf(18, strength, float(index + 1) / count)
		steps.append({"at": index * duration / count, "vector": DIRECTIONS[direction] * strength,
			"zones": pattern == "still_point", "calm": Vector2(62 + (index + seed_value % 3) % 3 * 82, 56),
			"safe": Vector2(144,56) - DIRECTIONS[direction] * 30, "safe_radius": 14.0 if pattern == "undertow" else 0.0,
			"calm_radius": 24.0 if pattern == "still_point" else 0.0})
	result["flow_steps"] = steps
	return result

static func configuration(parameters: Dictionary, elapsed: float) -> Dictionary:
	var selected: Dictionary = EMPTY
	for step in parameters.get("flow_steps", NO_STEPS):
		if float(step.at) > elapsed: break
		selected = step
	return selected

static func upcoming(parameters: Dictionary, elapsed: float) -> Dictionary:
	for step in parameters.get("flow_steps", NO_STEPS):
		if float(step.at) > elapsed and float(step.at) - elapsed <= 1.2: return step
	return EMPTY

static func directional(parameters: Dictionary, elapsed: float) -> Vector2:
	var previous := Vector2.ZERO
	for step in parameters.get("flow_steps", NO_STEPS):
		if elapsed < float(step.at): break
		var target: Vector2 = step.vector
		if bool(step.get("stop", false)): return Vector2.ZERO
		var weight := smoothstep(0.0, BLEND, elapsed - float(step.at))
		if weight < 1: return previous.lerp(target, weight).limit_length(MAX_STRENGTH)
		previous = target
	return previous.limit_length(MAX_STRENGTH)

static func sample(parameters: Dictionary, elapsed: float, point: Vector2) -> Vector2:
	var config := configuration(parameters, elapsed)
	if config.is_empty(): return Vector2.ZERO
	var radius := float(config.get("calm_radius", 0))
	var center: Vector2 = config.get("calm", Vector2.ZERO)
	var vector := directional(parameters, elapsed)
	if bool(config.get("zones", false)): vector = vector.lerp(vector.rotated(PI * 0.5),smoothstep(132,156,point.x))
	if radius > 0:
		# Soft edge prevents a sudden impulse when entering/leaving the calm pocket.
		vector *= smoothstep(radius - 4, radius + 4, point.distance_to(center))
	return vector

static func displacement(parameters: Dictionary, begin: float, end: float) -> Vector2:
	# Exact integral of the shared smoothstep directional current; no frame history.
	var total := Vector2.ZERO
	var previous := Vector2.ZERO
	var steps: Array = parameters.get("flow_steps", NO_STEPS)
	for index in range(steps.size()):
		var step: Dictionary = steps[index]
		var start := float(step.at)
		var finish := float(steps[index + 1].at) if index + 1 < steps.size() else end
		var a := maxf(begin, start)
		var b := minf(end, finish)
		var target: Vector2 = step.vector
		if bool(step.get("stop", false)): target = Vector2.ZERO; previous = Vector2.ZERO
		if b > a:
			var u := clampf((a - start) / BLEND, 0, 1)
			var v := clampf((b - start) / BLEND, 0, 1)
			var integral := BLEND * ((v * v * v - 0.5 * pow(v, 4)) - (u * u * u - 0.5 * pow(u, 4))) + maxf(0, b - maxf(a, start + BLEND))
			total += previous * (b - a) + (target - previous) * integral
		previous = target
	return total
