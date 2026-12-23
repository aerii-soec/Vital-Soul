class_name BattleMomentumPatterns
extends RefCounted
## Cached physical attack choreography. Targets/obstacle outcomes come from host packets.
const PATTERNS := ["iron_rush","groundbreaker","relentless_combo","horn_lock","breaking_line"]
const EMPTY := {}
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var parameters: Dictionary = {}
var _seed := 0
var _pattern := ""
var _presentation: Dictionary = {}
var _target_cursor := 0
static func prepare_targets(pattern: String, params: Dictionary, seed_value: int) -> Dictionary:
	if params.has("target_times"): return params
	var times: Array[float] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for wave in range(clampi(int(params.get("count",4)),1,16)):
		var at := wave * maxf(0.65,float(params.get("interval",2.8)))
		if pattern == "iron_rush" and not params.get("straight",false): times.append(at)
		elif pattern == "horn_lock" and not params.get("support_only",false): times.append(at + 1.6)
		elif pattern == "relentless_combo":
			var first := rng.randi_range(0,1) == 0
			if not params.get("support_only",false):
				times.append(at if first else at + 0.7)
				times.append(at + 2.6)
	params["target_times"] = times
	return params
func configure(pattern: String, seed_value: int, params: Dictionary) -> void:
	_pattern = pattern
	_seed = seed_value
	parameters = params.duplicate(true)
	records.clear()
	_target_cursor = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tier := clampi(int(params.get("momentum_tier",0)),0,2)
	var hard := bool(params.get("hard",false))
	var controlled := bool(params.get("controlled",false))
	var count := clampi(int(params.get("count",4)),1,16)
	var interval := maxf(0.65,float(params.get("interval",2.8)))
	var warning := maxf(0.0,float(params.get("warning_time",1.0)))
	var speed := float(params.get("speed",260)) * (1 + tier * 0.07)
	var size_scale := float(params.get("geometry_scale",1.0))
	var radius := float(params.get("radius",15)) * size_scale
	for wave in range(count):
		var at := wave * interval
		match pattern:
			"iron_rush": _rush(at,warning,speed,radius,wave,not bool(params.get("straight",false)))
			"groundbreaker":
				_slam(at,warning,speed * 0.50,wave,size_scale)
				if hard and not controlled: _slam(at + 0.5,warning,speed * 0.43,wave + 1,size_scale)
				if hard: _crack(at + 0.3,warning,wave,size_scale)
			"relentless_combo":
				var first_rush := rng.randi_range(0,1) == 0
				if not params.get("support_only",false): _rush(at if first_rush else at + 0.7,warning,speed,radius,wave,true)
				_sweep(at + 0.7 if first_rush else at,warning,wave,size_scale)
				_slam(at + 1.4,warning,speed * 0.5,wave,size_scale)
				if not params.get("support_only",false): _rush(at + 2.6,warning,speed * 1.05,radius,wave + 10,true)
			"horn_lock":
				_sweep(at,warning,wave,size_scale)
				if not params.get("support_only",false): _rush(at + 1.6,warning,speed,radius,wave,true)
			"breaking_line":
				for line in range(3 if hard else 2):
					var lane := posmod(wave + line + seed_value,3)
					if params.get("support_only",false):
						_add({"shape":"rect","center":Vector2(144,20 + lane * 36),"size":Vector2(288,float(params.get("height",10)) * size_scale),"kind":"breaking_strike","at":at + line * 0.6,"warning":warning,"hold":0.23,"order":line + 1})
					else: _rush(at + line * 1.5,warning,speed,radius,wave * 3 + line,false,lane)
	_presentation = {"active":true,"position":Vector2(144,18),"charging":false,"warning":false,"staggered":false}
func _add(record: Dictionary) -> void:
	if records.size() >= 96: return
	record["damaging"] = false
	record["for_peer"] = 0
	records.append(record)
func _rush(at: float, warning: float, speed: float, radius: float, wave: int, aimed: bool, lane: int = -1) -> void:
	var reverse := wave % 2 == 1 and not bool(parameters.get("final_rush",false))
	var origin := Vector2(306 if reverse else -18,56 if lane < 0 else 20 + lane * 36)
	var target_index := -1
	if aimed:
		var times: Array = parameters.get("target_times",[])
		if _target_cursor >= times.size(): return
		target_index = _target_cursor
		at = float(times[_target_cursor])
		_target_cursor += 1
	_add({"shape":"circle","center":origin,"radius":radius,"kind":"iron_rush","at":at,"warning":warning,"hold":2.8,"speed":maxf(1,speed),"origin":origin,"direction":Vector2.LEFT if reverse else Vector2.RIGHT,"length":324.0,"target_index":target_index,"aimed":aimed,"charge_id":"%d:%d" % [_seed,records.size()],"order":wave + 1,"progress":0.0,"end":Vector2(-18 if reverse else 306,origin.y)})
func _slam(at: float, warning: float, speed: float, wave: int, scale_factor: float) -> void:
	var angle := PI * 0.5 if parameters.get("controlled",false) else posmod(wave + _seed,4) * PI * 0.5
	_add({"shape":"arc_ring","center":Vector2(144,16) if parameters.get("controlled",false) else Vector2(72 + posmod(wave + _seed,3) * 72,44 + wave % 2 * 24),"radius":10.0,"kind":"ground_wave","at":at,"warning":warning,"hold":2.6,"speed":speed,"thickness":float(parameters.get("thickness",6)) * scale_factor,"gap_angle":angle,"gap_width":1.75 if parameters.get("controlled",false) else 1.4,"push":26.0})
func _sweep(at: float, warning: float, wave: int, scale_factor: float) -> void:
	for side in range(2):
		_add({"shape":"sector","center":Vector2(144,56),"radius":float(parameters.get("horn_radius",68)) * scale_factor,"kind":"horn_wedge","at":at + side * 0.15,"warning":warning,"hold":0.65,"start_angle":posmod(wave + _seed,4) * PI * 0.5 + side * PI,"span":0.8,"base_angle":posmod(wave + _seed,4) * PI * 0.5 + side * PI})
func _crack(at: float, warning: float, wave: int, scale_factor: float) -> void:
	_add({"shape":"rect","center":Vector2(48 + posmod(wave + _seed,3) * 96,92),"size":Vector2(48,16) * scale_factor,"kind":"trial_crack","at":at,"warning":warning,"hold":1.0})
func update(params: Dictionary) -> void:
	for key in ["targets","momentum_stops","momentum_obstacles"]:
		if params.has(key): parameters[key] = params[key]
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	_presentation.charging = false
	_presentation.warning = false
	_presentation.staggered = false
	for record in records:
		var age := elapsed - float(record.at)
		if age < 0 or age >= float(record.warning) + float(record.hold): continue
		var moving := maxf(0,age - float(record.warning))
		record.damaging = age >= float(record.warning)
		if record.kind == "iron_rush":
			var points: Array = parameters.get("targets",[])
			var target_index := int(record.target_index)
			var target: Vector2 = Vector2(144,56)
			if target_index >= 0:
				if target_index >= points.size() or Vector2(points[target_index]).x < 0: continue
				target = points[target_index]
			var direction: Vector2 = Vector2(record.origin).direction_to(target) if record.aimed else record.direction
			# Extend the locked line to the opposite edge; never chase after wind-up.
			var length := absf((306 if direction.x > 0 else -18) - float(record.origin.x)) / maxf(0.2,absf(direction.x))
			if absf(direction.y) > 0.001: length = minf(length,absf((130 if direction.y > 0 else -18) - float(record.origin.y)) / absf(direction.y))
			record.direction = direction
			record.length = length
			record.end = record.origin + direction * length
			var distance := minf(length,moving * float(record.speed))
			record.progress = distance
			record.center = record.origin + direction * distance
			var stops: Dictionary = parameters.get("momentum_stops",{})
			if stops.has(record.charge_id):
				if elapsed + float(parameters.get("timeline_offset",0)) - float(stops[record.charge_id].at) > 0.7: continue
				record.center = stops[record.charge_id].position
				record.damaging = false
				_presentation.staggered = true
			elif moving > length / float(record.speed) + 0.25: continue
			_presentation.position = Vector2(record.center).clamp(Vector2(8,8),Vector2(280,104))
			_presentation.charging = record.damaging
			_presentation.warning = age < float(record.warning)
		elif record.kind == "ground_wave": record.radius = 10 + moving * float(record.speed)
		elif record.kind == "horn_wedge": record.start_angle = float(record.base_angle) + moving * 0.8 * float(parameters.get("motion_scale",1.0))
		active.append(record)
	return active
func presentation() -> Dictionary: return _presentation
