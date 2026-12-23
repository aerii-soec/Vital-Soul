class_name BattleFracturePatterns
extends RefCounted
const PATTERNS := ["fracture_thrust","shatter_drive","cracked_guard","winged_lunge","rupture_spiral","molten_fracture","stone_impale"]
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var params: Dictionary = {}
var geometry: Dictionary = {}
static func prepare(pattern: String, source: Dictionary) -> Dictionary:
	var result := source.duplicate(true)
	var targeted := pattern in ["fracture_thrust","winged_lunge","stone_impale"]
	var count := clampi(int(result.get("count",3)),1,16)
	# Explicit target schedules remain authored; automatic streams are only built once.
	if result.has("target_times"):
		if not result.has("primary_indices"):
			result["primary_indices"] = []
			if targeted:
				for index in range(mini(count,result.target_times.size())): result.primary_indices.append(index)
		return result
	var events: Array[Dictionary] = []
	var start := float(result.get("start_delay",1.8))
	var duration := float(result.get("active_duration",12))
	var warning := maxf(float(result.get("warning_time",1)),float(result.get("pursuit_warning",0.8)))
	if targeted:
		for wave in range(count):
			var at := start + wave * maxf(0.05,float(result.get("interval",3.2)))
			if at + warning < duration: events.append({"at":at,"stream":0,"ordinal":wave})
	var pursuit_interval := float(result.get("pursuit_interval",0))
	if pursuit_interval > 0:
		var at := start + 0.37
		while at + warning + float(result.get("pursuit_hold",0.45)) < duration and events.size() < 40:
			events.append({"at":at,"stream":1,"ordinal":0})
			at += maxf(0.5,pursuit_interval)
	events.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.at) < float(b.at))
	result["target_times"] = []
	result["primary_indices"] = []
	result["pursuit_indices"] = []
	for event in events:
		var index: int = result.target_times.size()
		var at := maxf(float(event.at),float(result.target_times[-1]) + 0.001) if index > 0 else float(event.at)
		result.target_times.append(at)
		if int(event.stream) == 0: result.primary_indices.append(index)
		else: result.pursuit_indices.append(index)
	return result
func configure(pattern: String, seed_value: int, source: Dictionary) -> void:
	params = source.duplicate(true)
	records.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := clampi(int(params.get("count",3)),1,16)
	var interval := maxf(0.05,float(params.get("interval",3.2)))
	var warning := maxf(0.0,float(params.get("warning_time",1)))
	for wave in range(count):
		var at := float(params.get("start_delay",1.8)) + wave * interval
		var target_index := -1
		if pattern in ["fracture_thrust","winged_lunge","stone_impale"]:
			var primary: Array = params.get("primary_indices",[])
			if wave < primary.size():
				target_index = int(primary[wave])
				if target_index >= params.get("target_times",[]).size(): continue
				at = float(params.target_times[target_index])
			elif not params.get("tactical_lanes",false): continue
		var position := Vector2(rng.randf_range(0.18,0.82),rng.randf_range(0.22,0.78))
		match pattern:
			"fracture_thrust","winged_lunge":
				add("rect",position,Vector2.ZERO,at,warning,1.8,pattern,target_index)
				if pattern == "winged_lunge": add("circle",position,Vector2(14,14),at + 0.35,warning,0.4,"wing_wind",-1)
			"stone_impale":
				add("circle",position,Vector2(12,12),at,warning,0.75,"stone_impale",target_index)
				for offset in [-1,1]: add("circle",Vector2(clampf(position.x + offset * 0.22,0.1,0.9),position.y),Vector2(10,10),at + absf(offset) * 0.4,warning,0.7,"stone_impale",-1)
			"shatter_drive":
				add("arc_ring",position,Vector2(6,6),at,warning,1.4,"shatter_wave",-1)
				if params.get("hard",false): add("arc_ring",Vector2(1 - position.x,1 - position.y),Vector2(5,5),at + 0.5,warning,1.4,"shatter_wave",-1)
			"rupture_spiral":
				add("sector",Vector2(0.25 + wave % 3 * 0.25,0.5),Vector2(58,58),at,warning,1.65,"rupture_spiral",-1)
				if params.get("hard",false): add("sector",Vector2(0.75 - wave % 3 * 0.25,0.5),Vector2(46,46),at + 0.55,warning,1.0,"rupture_spiral",-1)
			"molten_fracture":
				var branches := clampi(int(params.get("molten_branches",2 if params.get("hard",false) else 1)),1,3)
				for branch in range(branches):
					var lane := posmod(wave * 2 + branch * 2 + seed_value,5)
					add("rect",Vector2(0.12 + lane * 0.19,0.32 + branch * 0.27),Vector2(32,24),at + branch * 0.25,warning,float(params.get("molten_hold",2.0)),"molten_ground",-1)
					records[-1]["branch"] = branch

			"cracked_guard":
				# A defensive stance with supporting spikes, no contact/projectile guard.
				add("circle",position,Vector2(11,11),at,warning,0.7,"stone_impale",-1)
	for index in params.get("pursuit_indices",[]):
		if int(index) >= params.get("target_times",[]).size(): continue
		add("circle",Vector2(0.5,0.5),Vector2(float(params.get("pursuit_radius",13)),0),float(params.target_times[int(index)]),float(params.get("pursuit_warning",0.8)),float(params.get("pursuit_hold",0.45)),"fracture_pursuit",int(index))
	for record in records:
		record["phase"] = rng.randf_range(0,TAU)
		record["reverse"] = rng.randi_range(0,1) == 1
		record["vertical"] = String(params.get("arena_preset","")) in ["TALL","NARROW_VERTICAL"]
		if record.kind == "winged_lunge": record.vertical = rng.randi_range(0,1) == 1
	var supporting := String(params.get("combo",""))
	if not supporting.is_empty() and supporting in PATTERNS:
		var extra := BattleFracturePatterns.new()
		var support := params.duplicate(true)
		support.merge({"combo":"","count":clampi(int(params.get("support_count",4)),1,6),"interval":float(params.get("support_interval",1.8)),"pursuit_interval":0,"target_times":[],"primary_indices":[],"pursuit_indices":[],"hard":false,"warning_time":float(params.get("support_warning",0.85)),"tactical_lanes":true},true)
		extra.configure(supporting,seed_value + 359,support)
		for record in extra.records:
			record.target_index = -1
			record.at = float(record.at) + 0.6
			records.append(record)
func add(shape: String, normalized: Vector2, size: Vector2, at: float, warning: float, hold: float, kind: String, target: int) -> void:
	if records.size() >= 96: return
	records.append({"shape":shape,"uv":normalized,"size":size,"radius":size.x,"at":at,"warning":warning,"hold":hold,"kind":kind,"target_index":target,"damaging":false,"for_peer":0})
func update(source: Dictionary) -> void:
	for key in ["targets","anchor_used"]:
		if source.has(key): params[key] = source[key]
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	if geometry.is_empty(): geometry = BattleArenaMorph.sample([],0)
	var bounds: Rect2 = geometry.bounds
	var scale_factor := float(params.get("geometry_scale",1))
	for record in records:
		var age := elapsed - float(record.at)
		if age < 0 or age > float(record.warning) + float(record.hold): continue
		if params.get("anchor_used",false) and record.kind == "molten_ground" and int(record.get("branch",0)) == 0: continue
		var point := BattleArenaMorph.local_point(record.uv,geometry,14)
		var index := int(record.target_index)
		if index >= 0:
			var targets: Array = params.get("targets",[])
			if index >= targets.size() or Vector2(targets[index]).x < -100: continue
			point = BattleArenaMorph.clamp_point(targets[index],geometry,14)
		record.center = point
		record.damaging = age >= float(record.warning) and (not geometry.moving or bool(params.get("live_during_morph",false)))
		var moving := maxf(0,age - float(record.warning))
		match String(record.kind):
			"fracture_thrust","winged_lunge":
				var vertical: bool = record.vertical
				var thickness := float(params.get("width",params.get("thrust_thickness",14)) if vertical else params.get("height",params.get("thrust_thickness",14))) * scale_factor
				var axis_length := bounds.size.y if vertical else bounds.size.x
				var speed := float(params.get("speed",260)) * (1.25 if params.get("strongest",false) else 1.0)
				var distance := moving * speed
				var travel := axis_length + 12 - distance if record.reverse else -12 + distance
				if distance > axis_length + 32: continue
				if age < float(record.warning):
					record.size = Vector2(thickness,axis_length) if vertical else Vector2(axis_length,thickness)
					record.center = Vector2(point.x,bounds.get_center().y) if vertical else Vector2(bounds.get_center().x,point.y)
				else:
					record.size = Vector2(thickness,float(params.get("thrust_length",24))) if vertical else Vector2(float(params.get("thrust_length",24)),thickness)
					record.center = Vector2(point.x,bounds.position.y + travel) if vertical else Vector2(bounds.position.x + travel,point.y)

			"shatter_wave":
				record.center = BattleArenaMorph.local_point(record.uv,geometry)
				record.radius = moving * float(params.get("speed",220)) * 0.55 + 8
				record.thickness = float(params.get("thickness",5)) * scale_factor
				record.gap_angle = float(record.phase)
				record.gap_width = float(params.get("wave_gap",1.6))
			"rupture_spiral":
				record.radius = float(params.get("radius",minf(bounds.size.x,bounds.size.y) * float(params.get("spiral_radius_ratio",0.46)))) * scale_factor
				record.start_angle = float(record.phase) + moving * float(params.get("speed",220)) / 90
				record.span = float(params.get("spiral_span",0.7))
			"molten_ground": record.size = Vector2(float(params.get("width",32)),float(params.get("height",24))) * scale_factor
			"fracture_pursuit": record.radius = float(params.get("pursuit_radius",13)) * scale_factor
			_: record.radius = float(params.get("radius",float(record.size.x))) * scale_factor
		active.append(record)
	return active
