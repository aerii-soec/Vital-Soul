class_name BattleAttackPatterns
extends RefCounted

const ARENA_SIZE := BattleModel.ARENA_SIZE

# A live attack owns its records; host and renderer keep separate instances.
# RNG samples are generated once in exactly the original spawn-index order.
class Timeline extends RefCounted:
	var active: Array[Dictionary] = []
	var _records: Array[Dictionary] = []
	var _origins: PackedVector2Array = []
	var _pattern: String
	var _count: int
	var _interval: float
	var _speed: float
	var _radius: float
	var _thickness: float
	var _warning: float
	var _maximum: float
	var _lifetime: float

	func configure(pattern: String, seed: int, params: Dictionary) -> void:
		active.clear()
		_records.clear()
		_origins.clear()
		_pattern = pattern
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		_count = maxi(0, int(params.get("count", 18 if pattern == "falling" else 16 if pattern == "horizontal" else 4)))
		_interval = float(params.get("interval", 0.22 if pattern == "falling" else 0.27 if pattern == "horizontal" else 0.9))
		_speed = float(params.get("speed", 80.0 if pattern == "falling" else 100.0 if pattern == "horizontal" else 55.0))
		_radius = float(params.get("radius", 5.0))
		_thickness = float(params.get("thickness", 8.0))
		_warning = float(params.get("warning_time", 0.45))
		_maximum = float(params.get("max_radius", 105.0))
		if pattern not in ["falling", "horizontal", "expanding"]:
			_count = 0
			return
		for _index in range(_count):
			var origin: Vector2
			match pattern:
				"falling": origin = Vector2(rng.randf_range(_radius, ARENA_SIZE.x - _radius), 0)
				"horizontal": origin = Vector2(0, rng.randf_range(_radius, ARENA_SIZE.y - _radius))
				"expanding": origin = Vector2(rng.randf_range(36.0, ARENA_SIZE.x - 36.0), rng.randf_range(28.0, ARENA_SIZE.y - 28.0))
			_origins.append(origin)
			_records.append({"shape": "ring" if pattern == "expanding" else "circle", "center": origin, "radius": _radius, "thickness": _thickness, "damaging": true})
		_lifetime = 0.0
		if _speed > 0:
			_lifetime = (_maximum if pattern == "expanding" else ARENA_SIZE.y + 2 * _radius if pattern == "falling" else ARENA_SIZE.x + 2 * _radius) / _speed

	func evaluate(elapsed: float) -> Array[Dictionary]:
		active.clear()
		var first := 0
		var last := _count - 1
		if _interval > 0 and _speed > 0:
			# Include boundary neighbors, then use the original arithmetic/inequalities.
			# This avoids changing a hazard at floating-point spawn/expiry boundaries.
			first = maxi(0, int(floor((elapsed - _lifetime) / _interval)) - 1)
			last = mini(last, int(floor(elapsed / _interval)) + 1)
		for index in range(first, last + 1):
			var age := elapsed - float(index) * _interval
			if age < 0: continue
			var record: Dictionary = _records[index]
			match _pattern:
				"falling":
					var y := -_radius + age * _speed
					if y > ARENA_SIZE.y + _radius: continue
					record.center = Vector2(_origins[index].x, y)
				"horizontal":
					var x := -_radius + age * _speed if index % 2 == 0 else ARENA_SIZE.x + _radius - age * _speed
					if x < -_radius or x > ARENA_SIZE.x + _radius: continue
					record.center = Vector2(x, _origins[index].y)
				"expanding":
					var radius := age * _speed
					if radius > _maximum: continue
					record.radius = radius
					record.damaging = age >= _warning
			active.append(record)
		return active


static func build_hazards(
	pattern_id: String,
	elapsed: float,
	seed: int,
	params: Dictionary
) -> Array[Dictionary]:
	match pattern_id:
		"falling":
			return _falling(elapsed, seed, params)

		"horizontal":
			return _horizontal(elapsed, seed, params)

		"expanding":
			return _expanding(elapsed, seed, params)

	return []


static func overlaps_soul(
	hazard: Dictionary,
	soul_position: Vector2,
	soul_radius: float
) -> bool:
	if not bool(hazard.get("damaging", true)):
		return false

	match String(hazard.get("shape", "")):
		"circle":
			var center: Vector2 = hazard.center
			var radius: float = float(hazard.radius)

			return soul_position.distance_to(center) <= radius + soul_radius

		"ring":
			var center: Vector2 = hazard.center
			var radius: float = float(hazard.radius)
			var thickness: float = float(hazard.thickness)

			var distance := soul_position.distance_to(center)

			return absf(distance - radius) <= thickness * 0.5 + soul_radius

	return false


static func _falling(
	elapsed: float,
	seed: int,
	params: Dictionary
) -> Array[Dictionary]:
	var hazards: Array[Dictionary] = []

	var rng := RandomNumberGenerator.new()
	rng.seed = seed

	var count := int(params.get("count", 18))
	var interval := float(params.get("interval", 0.22))
	var speed := float(params.get("speed", 80.0))
	var radius := float(params.get("radius", 5.0))

	for i in range(count):
		# Always generate X, even before this projectile is active.
		# This guarantees the RNG sequence stays deterministic.
		var x := rng.randf_range(
			radius,
			ARENA_SIZE.x - radius
		)

		var age := elapsed - float(i) * interval

		if age < 0.0:
			continue

		var y := -radius + age * speed

		if y > ARENA_SIZE.y + radius:
			continue

		hazards.append({
			"shape": "circle",
			"center": Vector2(x, y),
			"radius": radius,
			"damaging": true,
		})

	return hazards


static func _horizontal(
	elapsed: float,
	seed: int,
	params: Dictionary
) -> Array[Dictionary]:
	var hazards: Array[Dictionary] = []

	var rng := RandomNumberGenerator.new()
	rng.seed = seed

	var count := int(params.get("count", 16))
	var interval := float(params.get("interval", 0.27))
	var speed := float(params.get("speed", 100.0))
	var radius := float(params.get("radius", 5.0))

	for i in range(count):
		var y := rng.randf_range(
			radius,
			ARENA_SIZE.y - radius
		)

		var age := elapsed - float(i) * interval

		if age < 0.0:
			continue

		var from_left := i % 2 == 0

		var x: float

		if from_left:
			x = -radius + age * speed
		else:
			x = ARENA_SIZE.x + radius - age * speed

		if x < -radius or x > ARENA_SIZE.x + radius:
			continue

		hazards.append({
			"shape": "circle",
			"center": Vector2(x, y),
			"radius": radius,
			"damaging": true,
		})

	return hazards


static func _expanding(
	elapsed: float,
	seed: int,
	params: Dictionary
) -> Array[Dictionary]:
	var hazards: Array[Dictionary] = []

	var rng := RandomNumberGenerator.new()
	rng.seed = seed

	var count := int(params.get("count", 4))
	var interval := float(params.get("interval", 0.9))
	var speed := float(params.get("speed", 55.0))
	var thickness := float(params.get("thickness", 8.0))
	var warning_time := float(params.get("warning_time", 0.45))
	var max_radius := float(params.get("max_radius", 105.0))

	for i in range(count):
		var center := Vector2(
			rng.randf_range(36.0, ARENA_SIZE.x - 36.0),
			rng.randf_range(28.0, ARENA_SIZE.y - 28.0)
		)

		var age := elapsed - float(i) * interval

		if age < 0.0:
			continue

		var radius := age * speed

		if radius > max_radius:
			continue

		hazards.append({
			"shape": "ring",
			"center": center,
			"radius": radius,
			"thickness": thickness,
			"damaging": age >= warning_time,
		})

	return hazards
