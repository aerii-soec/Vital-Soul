class_name BattleSoulResonance
extends RefCounted
## Battle-only interpretation of existing intent. No overworld or story writes.
enum Mode { FREE, RAIL, PHASE, ORBIT }
const NAMES := ["FREE", "RAIL", "PHASE", "ORBIT"]
const ANCHOR := Vector2(144, 56)
const RADII := [20.0, 34.0, 46.0]
const FREE_CONFIGURATION := {"mode": Mode.FREE}
const EMPTY_CONFIGURATION := {}
const NO_STEPS: Array = []
static func configuration_at(parameters: Dictionary, elapsed: float) -> Dictionary:
	var result: Dictionary = FREE_CONFIGURATION
	for step in parameters.get("resonance_steps", NO_STEPS):
		if elapsed >= float(step.at): result = step
	return result
static func upcoming(parameters: Dictionary, elapsed: float) -> Dictionary:
	for step in parameters.get("resonance_steps", NO_STEPS):
		if elapsed < float(step.at) and elapsed >= float(step.at) - 0.8: return step
	return EMPTY_CONFIGURATION
static func reset(member: BattleParticipant) -> void:
	member.bracing = false
	member.focused = false
	member.focus_action_cooldown = 0.0
	member.resonance_mode = Mode.FREE
	member.phased = false
	member.phase_cooldown = 0.0
	member.orbit_cooldown = 0.0
	member.transition_grace = 0.0
	member.orbit_angle = 0.0
	member.orbit_radius = 34.0
	member.orbit_ring = 1
static func apply(member: BattleParticipant, config: Dictionary) -> void:
	reset(member)
	member.resonance_mode = int(config.get("mode", Mode.FREE))
	var slot := clampi(member.slot,0,3)
	member.transition_grace = 0.5
	if member.resonance_mode == Mode.RAIL:
		member.position = Vector2(144, 24 + slot * 20) if config.get("axis", "horizontal") == "vertical" else Vector2(70 + slot * 48, 56)
	elif member.resonance_mode == Mode.ORBIT:
		member.orbit_angle = slot * TAU / 4.0
		member.position = ANCHOR + Vector2.from_angle(member.orbit_angle) * member.orbit_radius
static func move(member: BattleParticipant, intent: Vector2, delta: float, speed: float, config: Dictionary) -> void:
	var movement := intent.limit_length(1.0)
	match member.resonance_mode:
		Mode.RAIL:
			movement = Vector2(0, movement.y) if config.get("axis", "horizontal") == "vertical" else Vector2(movement.x, 0)
		Mode.ORBIT:
			member.orbit_angle = wrapf(member.orbit_angle + movement.x * 2.4 * member.gamble_status.move_multiplier() * delta, -PI, PI)
			if absf(movement.y) > 0.35 and member.orbit_cooldown <= 0:
				member.orbit_ring = clampi(member.orbit_ring + (1 if movement.y > 0 else -1), 0, 2)
				member.orbit_cooldown = 0.25
			member.orbit_radius = move_toward(member.orbit_radius, RADII[member.orbit_ring], speed * delta)
			member.position = ANCHOR + Vector2.from_angle(member.orbit_angle) * member.orbit_radius
			return
	member.position = (member.position + movement * speed * delta).clamp(Vector2.ONE * BattleModel.SOUL_RADIUS, BattleModel.ARENA_SIZE - Vector2.ONE * BattleModel.SOUL_RADIUS)
static func vulnerable(member: BattleParticipant, hazard: Dictionary) -> bool:
	if member.transition_grace > 0: return false
	if member.resonance_mode == Mode.PHASE and hazard.has("phase_kind"):
		return int(hazard.phase_kind) == (1 if member.phased else 0)
	return true
