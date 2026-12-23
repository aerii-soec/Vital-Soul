class_name BattleTheatrePatterns
extends RefCounted
## Seeded cached theatre geometry, sampled from the same clock on every peer.
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var marks: Array[Dictionary] = []
var poses: Array[Dictionary] = []
var params: Dictionary = {}
var pattern := ""
var _seed := 0
var _interval := 1.15
func configure(id: String, seed_value: int, parameters: Dictionary) -> void:
	pattern = id
	_seed = seed_value
	params = parameters.duplicate(true)
	if not params.has("speed"): params["speed"] = 160.0 * float(params.get("motion_scale",1.0))
	records.clear()
	poses.clear()
	update_marks(params.get("attention_marks",[]))
	if id not in AudienceAttention.PATTERNS or bool(params.get("curtain_call",false)): return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var level := clampi(int(params.get("attention_tier",0)),0,2)
	if level < int(params.get("min_attention_tier",0)):
		params["suppressed"] = true
		return
	var hard := bool(params.get("hard",false))
	var speed := float(params.get("speed",160))
	var interval := maxf(0.05,float(params.get("interval",1.1)) - (level * 0.12 if bool(params.get("attention_cadence",true)) else 0.0))
	_interval = interval
	var warning := maxf(0.0,float(params.get("warning_time",0.9)))
	var count := clampi(int(params.get("count",12)),1,16)
	var layers := 2 + level + (1 if hard else 0)
	if params.get("controlled",false): layers = 2 + (1 if level == 2 else 0)
	layers = clampi(int(params.get("layers",layers)),1,5)
	var sweep_direction: int = rng.randi_range(0,3) if id == "spotlight_sweep" else 0
	for wave in range(count):
		var gap := posmod(int(params.get("route_seed",seed_value)) + wave,5)
		var at := wave * interval
		if id == "feather_fan":
			var fan_shift := rng.randf_range(-16,16)
			for lane in range(7):
				if lane in [gap,gap + 1]: continue
				var x := clampf(18 + lane * 42.0 + fan_shift,0,288)
				_add("circle",Vector2(x,-12),Vector2.ZERO,5,at,warning,1.1,"hypnotic_feather",Vector2(rng.randf_range(-14,14),float(params.get("speed",160))),wave)
			if hard or level > 0:
				_add("circle",Vector2(288 if wave % 2 == 0 else 0,20 + wave % 3 * 36),Vector2.ZERO,5,at + 0.3,warning,1.9,"feather",Vector2(-speed if wave % 2 == 0 else speed,0),wave)
			if level == 2 and not bool(params.get("controlled",false)):
				_add("circle",Vector2(0 if wave % 2 == 0 else 288,92 - wave % 3 * 36),Vector2.ZERO,5,at + 0.6,warning,1.9,"feather",Vector2(speed if wave % 2 == 0 else -speed,0),wave)
		elif id == "spotlight_sweep":
			# Seeded edge changes keep host geometry and client warnings identical.
			# Each wave keeps one direction; the next cannot repeat it.
			if wave > 0: sweep_direction = posmod(sweep_direction + rng.randi_range(1,3),4)
			var sweep_speed := speed + level * 20
			for layer in range(mini(layers,3)):
				var spawn_position := float(rng.randi_range(12,100) if sweep_direction < 2 else rng.randi_range(12,276))
				var origin := Vector2(-18,spawn_position)
				var velocity := Vector2(sweep_speed,0)
				var extent := Vector2(18,20)
				match sweep_direction:
					1:
						origin = Vector2(306,spawn_position)
						velocity = Vector2(-sweep_speed,0)
					2:
						origin = Vector2(spawn_position,-18)
						velocity = Vector2(0,sweep_speed)
						extent = Vector2(20,18)
					3:
						origin = Vector2(spawn_position,130)
						velocity = Vector2(0,-sweep_speed)
						extent = Vector2(20,18)
				_add("rect",origin,extent,0,at + layer * 0.16,warning,2.1,"stage_light",velocity,wave)
		elif id == "charm_parade":
			var actors := mini(layers,3)
			for actor in range(actors):
				var origin := Vector2(48 + actor * 92,28 + wave % 2 * 52)
				_add("circle",origin,Vector2.ZERO,17,at + actor * 0.16,warning,0.4,"gaze_burst",Vector2.ZERO,wave)
		elif id == "center_stage":
			for layer in range(layers):
				var x := 28 + posmod(wave + layer * 2,6) * 46
				_add("circle",Vector2(x,-12),Vector2.ZERO,5,at + layer * 0.12,warning,1.3,"hypnotic_feather",Vector2(0,speed + level * 20),wave)
		elif id == "eyes_on_me":
			var lane := posmod(wave + seed_value,3)
			_add("rect",Vector2(48 + lane * 96,56),Vector2(60 + level * 6,88),0,at,warning,0.4,"gaze_zone",Vector2.ZERO,wave)
			for layer in range(layers):
				_add("circle",Vector2(16 + posmod(wave * 2 + layer * 3,7) * 42,-10),Vector2.ZERO,5,at + 0.2,warning,1.1,"hypnotic_feather",Vector2(0,speed),wave)
	var copy_count := mini(3,1 + level + (1 if hard else 0)) if id in ["charm_parade","eyes_on_me"] else 0
	copy_count = clampi(int(params.get("copies",copy_count)),0,3)
	for index in range(copy_count): poses.append({"position":Vector2.ZERO,"visible":true})
func _add(shape: String, origin: Vector2, extent: Vector2, radius: float, at: float, warning: float, hold: float, kind: String, velocity: Vector2, wave: int) -> void:
	if records.size() >= 144: return
	var geometry_scale := maxf(0.1,float(params.get("geometry_scale",1.0)))
	extent = Vector2(float(params.get("width",extent.x)),float(params.get("height",extent.y))) * geometry_scale
	radius = float(params.get("radius",radius)) * geometry_scale
	records.append({"shape":shape,"center":origin,"origin":origin,"size":extent,"radius":radius,"at":at,"warning":warning,"hold":hold,"kind":kind,"damaging":false,"velocity":velocity,"wave":wave,"for_peer":0,"hypnotic":kind == "hypnotic_feather"})
func update_marks(values: Array) -> void:
	marks.clear()
	for value in values.slice(0,8):
		marks.append({"shape":"circle","center":value.position,"radius":18.0,"at":value.at,"warning":1.0,"hold":0.55,"kind":"gaze_retake","damaging":false,"for_peer":0})
func append_marks(elapsed: float, output: Array[Dictionary]) -> void:
	for record in marks:
		var age := elapsed - float(record.at)
		if age < 0 or age > 1.55: continue
		record.damaging = age >= 1.0
		output.append(record)
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	for record in records:
		var age := elapsed - float(record.at)
		if age < 0 or age >= float(record.warning) + float(record.hold): continue
		var moving := maxf(0,age - float(record.warning))
		record.center = record.origin + record.velocity * moving
		if String(record.kind) in ["feather","hypnotic_feather"]:
			record.center.x += sin(moving * 5 + int(record.wave)) * 10
		# Entry-edge warnings stay visible before off-arena shots/sweeps enter.
		if age < float(record.warning): record.center = Vector2(record.center).clamp(Vector2(8,8),Vector2(280,104))
		record.damaging = age >= float(record.warning)
		active.append(record)
	append_marks(elapsed,active)
	return active
func presentation(elapsed: float) -> Dictionary:
	if bool(params.get("suppressed",false)): return {}
	for index in range(poses.size()): poses[index].position = Vector2(48 + index * 92 + sin(elapsed * 1.8 + index) * 12,28)
	var gaze := posmod(floori(elapsed / _interval) + _seed,3) if pattern == "eyes_on_me" else floori(elapsed / (2.4 - int(params.get("attention_tier",0)) * 0.4)) % 3
	return {"poses":poses,"tier":int(params.get("attention_tier",0)),"gaze":gaze}
