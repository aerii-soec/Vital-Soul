class_name BattleIllusions
extends RefCounted
## Cached seeded presentation/hazards. Focus never changes truth or damage.
const PATTERNS := ["fox_pack","false_memory","vanishing_act","memory_maze","copycat"]
const EMPTY := {}
const ANCHORS := [{"id":"left","position":Vector2(48,92)},{"id":"right","position":Vector2(240,92)}]
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var poses: Array[Dictionary] = []
var _presentation: Dictionary = {}
var _pattern := ""
var _seed := 0
var _params: Dictionary = {}
var _broken: Array = []
func configure(pattern: String, seed_value: int, params: Dictionary) -> void:
	_pattern = pattern
	_seed = seed_value
	_params = params.duplicate(true)
	if not _params.has("speed"): _params["speed"] = (320.0 if params.get("honest",false) else 190.0) * float(params.get("motion_scale",1.0))
	_broken = params.get("broken_anchors",[])
	records.clear()
	poses.clear()
	var honest := bool(params.get("honest",false))
	var copies := 1 if honest else clampi(int(params.get("copies",5)),2,7)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var safe := int(params.get("safe_lane",rng.randi_range(0,2)))
	var count := clampi(int(params.get("count",8)),1,16)
	var warning := float(params.get("warning_time",1.05))
	var interval := float(params.get("interval",1.8))
	var geometry_scale := maxf(0.1,float(params.get("geometry_scale",1.0)))
	for copy in range(copies): poses.append({"position":Vector2.ZERO,"real":false,"visible":true})
	_presentation = {"poses":poses,"anchors":ANCHORS if bool(params.get("anchors",false)) and not honest else [],"honest":honest,"broken":_broken}
	for wave in range(count):
		var source := rng.randi_range(0,copies - 1)
		var real_count := mini(copies - 1, 4 if bool(params.get("hard",false)) else 3)
		var safe_column := posmod(safe + wave, 3)
		if pattern == "false_memory" and bool(params.get("zigzag", false)):
			# Move to an adjacent lane and back, never wrap across the full arena.
			safe_column = safe if wave % 2 == 0 else (0 if safe == 1 else 1)
		for copy in range(copies):
			var real := honest or posmod(copy - source, copies) < real_count
			var slot := (copy + wave * 2) % copies if pattern in ["vanishing_act","copycat"] else copy
			var origin := Vector2(slot * 288.0 / maxf(1,copies - 1),-12 if wave % 2 == 0 else 124)
			var shape := "circle"
			var extent := Vector2.ZERO
			var radius := float(params.get("radius",12.0))
			var hold := float(params.get("hold_time",1.25))
			if pattern == "false_memory":
				radius = float(params.get("radius",34.0))
				origin = Vector2(48 + copy % 3 * 96,28 + (copy / 3) % 2 * 56)
				real = copy % 3 != safe_column
				shape = "ring" if wave % 3 == 0 else "rect" if wave % 3 == 1 else "circle"
				if shape == "rect": extent = Vector2(float(params.get("width",88)),float(params.get("height",72)))
				hold = float(params.get("hold_time",minf(0.40, interval * 0.45)))
			elif pattern == "memory_maze":
				shape = "rect"
				# Two solid walls fill the arena height around a moving 56px gap.
				# Remaining copies are harmless geometry inside that route.
				origin = Vector2(144,56)
				extent = Vector2(28,112)
				real = copy < 2
				hold = float(params.get("hold_time",interval + 0.1))
			if honest:
				shape = "rect"
				extent = Vector2(float(params.get("width",14)),float(params.get("height",38)))
				origin = Vector2(-14,20 + posmod(wave + safe,3) * 36)
			extent *= geometry_scale
			radius *= geometry_scale
			records.append({"shape":shape,"center":origin,"origin":origin,"size":extent,"base_size":extent,"radius":radius,"base_radius":radius,"thickness":float(params.get("thickness",6.0)) * geometry_scale,"damaging":false,"kind":"illusion","illusion_fake":not real,"primary":copy == source,"source":copy,"at":wave * interval,"warning":warning,"hold":hold,"wave":wave,"honest":honest,"for_peer":0})
func set_broken(ids: Array) -> void:
	_broken = ids
	_presentation["broken"] = ids
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	# Final-sequence windows use the same elapsed clock on host and clients.
	if _pattern == "false_memory":
		for window in _params.get("maze_windows", []):
			if elapsed >= float(window.at) and elapsed < float(window.until):
				return active
	for record in records:
		var age := elapsed - float(record.at)
		if age < 0 or age >= float(record.warning) + float(record.hold): continue
		if not _broken.is_empty() and bool(record.illusion_fake) and not bool(_params.get("preserve_decoys",false)): continue
		var moving := maxf(0,age - float(record.warning))
		record.center = record.origin
		if record.honest:
			var travel := moving * float(_params.get("speed",320))
			record.center = Vector2(-14 + travel if int(record.wave) % 2 == 0 else 302 - travel,record.origin.y)
		elif _pattern in ["fox_pack","vanishing_act","copycat"]:
			record.center.y += moving * float(_params.get("speed",190)) * (1 if int(record.wave) % 2 == 0 else -1)
			record.center.x = clampf(record.origin.x + sin(moving * 8 + int(record.wave) * 1.7 + int(record.source)) * 30,0,288)
		elif _pattern == "memory_maze":
			var gap_x := _route_x(elapsed)
			# Full-height walls leave this route as the only escape; preserve Soul clearance.
			var half_gap := maxf(BattleModel.SOUL_RADIUS + 2,float(_params.get("gap_width",56.0)) * 0.5 / maxf(0.1,float(_params.get("geometry_scale",1.0))))
			var source := int(record.source)
			if source == 0:
				record.size.x = maxf(0,gap_x - half_gap)
				record.center.x = record.size.x * 0.5
			elif source == 1:
				record.size.x = maxf(0,288 - gap_x - half_gap)
				record.center.x = gap_x + half_gap + record.size.x * 0.5
			else:
				record.center.x = gap_x + sin(elapsed * 4 + source) * 12
		if _pattern == "false_memory":
			var scale_factor := maxf(0.1,float(_params.get("geometry_scale",1.0)))
			var expansion := moving * float(_params.get("speed",190)) * 0.65
			if record.shape == "ring": record.radius = (float(_params.get("ring_start_radius",24)) + expansion) * scale_factor
			elif age >= float(record.warning):
				# Speed drives solid-zone expansion as well as rings; never compound scale.
				record.radius = minf(float(record.base_radius),(9 + expansion) * scale_factor)
				record.size = Vector2(record.base_size) * clampf((9 + expansion) / 34.0,0.25,1.0)
			else:
				record.radius = record.base_radius
				record.size = record.base_size
		record.damaging = age >= float(record.warning) and not bool(record.illusion_fake)
		record["route_erased"] = false
		# Breaking an anchor reduces empowered Copycat to one carrier next wave.
		if not _broken.is_empty() and _pattern == "copycat" and not bool(record.primary): record.damaging = false
		active.append(record)
	return active
func _route_x(elapsed: float) -> float:
	return route_x(_params,_seed,elapsed)
static func route_x(parameters: Dictionary, seed_value: int, elapsed: float) -> float:
	# Shared sampling keeps the protected refuge aligned with the actual moving maze.
	var route_speed := float(parameters.get("speed",190)) * 32.0 / 190.0
	var phase := fposmod((elapsed + float(parameters.get("route_offset",0))) * route_speed + posmod(int(parameters.get("route_seed",seed_value)),384),384)
	return 48 + (phase if phase <= 192 else 384 - phase)
func presentation(elapsed: float) -> Dictionary:
	var wave := maxi(0,floori(elapsed / float(_params.get("interval",1.8))))
	for copy in range(poses.size()):
		var pose: Dictionary = poses[copy]
		var slot := (copy + wave * 2) % poses.size() if _pattern in ["vanishing_act","copycat"] else copy
		pose.position = Vector2(24 + slot * 240.0 / maxf(1,poses.size() - 1),28)
		if _pattern in ["vanishing_act","copycat"]: pose.position.x += sin(elapsed * 3 + copy) * 8
		pose.real = bool(_params.get("honest",false))
		for record in records:
			if int(record.wave) == wave and int(record.source) == copy and not bool(record.illusion_fake): pose.real = true; break
		pose.visible = bool(_params.get("preserve_decoys",false)) or _broken.is_empty() or pose.real
		if _pattern == "vanishing_act" and fmod(elapsed,float(_params.get("interval",1.8))) < 0.10: pose.visible = false
		# False Memory sometimes contains only decoys; empowered warnings remain marked.
		if _pattern == "false_memory": pose.real = false
	return _presentation
static func enabled(packet: Dictionary) -> bool:
	return String(packet.get("pattern_id","")) in PATTERNS or (String(packet.get("pattern_id","")) == "boss_final_sequence" and bool(packet.get("params",{}).get("illusion_theme",false)))
static func anchors_at(packet: Dictionary, elapsed: float) -> Array:
	var params: Dictionary = packet.get("params",{})
	if String(packet.get("pattern_id","")) == "boss_final_sequence":
		for segment in params.get("segments",[]):
			if elapsed >= float(segment.offset) and elapsed < float(segment.until) and bool(segment.params.get("anchors",false)) and not bool(segment.params.get("honest",false)): return ANCHORS
		return []
	return ANCHORS if bool(params.get("anchors",false)) and not bool(params.get("honest",false)) else []
