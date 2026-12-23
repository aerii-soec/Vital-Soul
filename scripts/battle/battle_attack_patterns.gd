class_name BattleAttackPatterns
extends RefCounted

const ARENA_SIZE := BattleModel.ARENA_SIZE

# A live attack owns its records; host and renderer keep separate instances.
# RNG samples are generated once in exactly the original spawn-index order.
class Timeline extends RefCounted:
	var active: Array[Dictionary] = []
	var _records: Array[Dictionary] = []
	var _origins: PackedVector2Array = []
	var _illusion: BattleIllusions
	var _theatre: BattleTheatrePatterns
	var _momentum: BattleMomentumPatterns
	var _vital: BattleVitalPatterns
	var _nim: BattleNimPatterns
	var _creator: BattleJheromePatterns
	var _puppet: BattleYhuanPatterns
	var _yael: BattleYaelPatterns
	var _fracture: BattleFracturePatterns
	var _pattern: String
	var _seed: int
	var _count: int
	var _interval: float
	var _speed: float
	var _geometry_scale := 1.0
	var _motion_scale := 1.0
	var _radius: float
	var _thickness: float
	var _warning: float
	var _maximum: float
	var _serving_parameters: Dictionary = {}
	var _segments: Array[Dictionary] = []
	var _phase_waves: Array[Dictionary] = []
	var _rail_cells: Array[int] = []
	var _lifetime: float
	var _scratch: Array[Dictionary] = []
	var _scratch_cursor: int = 0

	func _emit(shape: String, center: Vector2, radius: float, extent: Vector2, damaging: bool, kind: String = "", thickness: float = 0.0, angle: float = 0.0, span: float = 0.0, phase_kind: int = -1) -> void:
		if _scratch_cursor >= _scratch.size():
			# Fixed bounded scratch storage is allocated during configure, never per tick.
			push_error("Hazard record budget exceeded")
			return
		var record: Dictionary = _scratch[_scratch_cursor]
		_scratch_cursor += 1
		# One geometry path for every legacy pattern: rendering and hits share it.
		if shape == "circle": radius = float(_serving_parameters.get("radius",radius)) * _geometry_scale
		elif shape in ["ring","arc_ring","orbital_arc"]: thickness = float(_serving_parameters.get("thickness",thickness)) * _geometry_scale
		if shape == "rect":
			extent = Vector2(float(_serving_parameters.get("width",extent.x)),float(_serving_parameters.get("height",extent.y)))
			# Preserve full-arena axes; enlarge the dangerous thickness, not the arena.
			if extent.x < ARENA_SIZE.x: extent.x *= _geometry_scale
			if extent.y < ARENA_SIZE.y: extent.y *= _geometry_scale
		record.shape = shape
		record.center = center
		record.radius = radius
		record.size = extent
		record.damaging = damaging
		record.kind = kind
		record.thickness = thickness
		record.gap_angle = angle
		record.gap_width = span
		record.start_angle = angle
		record.span = span
		if phase_kind >= 0: record["phase_kind"] = phase_kind
		else: record.erase("phase_kind")
		record["for_peer"] = 0
		active.append(record)

	func update_targets(params: Dictionary) -> void:
		if _vital != null:
			_vital.update(params)
			return
		if _nim != null:
			_nim.update(params)
			return
		if _creator != null:
			_creator.update(params)
			return
		if _puppet != null:
			_puppet.update(params)
			return
		if _yael != null:
			_yael.update(params)
			return
		if _fracture != null:
			_fracture.update(params)
			return
		if _momentum != null:
			_momentum.update(params)
			return
		if _theatre != null:
			update_audience_schedule(params)
			return
		update_illusion_anchors(params.get("broken_anchors",[]))
		if _pattern == "boss_final_sequence":
			for index in range(_segments.size()):
				var spec: Dictionary = params.segments[index]
				var child: Timeline = _segments[index].timeline
				if child._puppet != null:
					child._puppet.update({"tension":params.get("tension",35),"suppressed_until":maxf(0,float(params.get("suppressed_until",0)) - float(spec.offset))})
				if not spec.target_indices.is_empty():
					var points: Array[Vector2] = []
					for target_index in spec.target_indices: points.append(params.targets[int(target_index)])
					child._serving_parameters["targets"] = points
					if child._momentum != null: child._momentum.update({"targets":points})
					if child._fracture != null: child._fracture.update({"targets":points})
					if child._creator != null: child._creator.update({"targets":points})
					if child._yael != null: child._yael.update({"targets":points})
					if child._puppet != null: child._puppet.update({"targets":points})
					for field in ["partner_targets","target_groups"]:
						if not params.has(field): continue
						var values: Array = []
						for target_index in spec.target_indices: values.append(params[field][int(target_index)])
						child._serving_parameters[field] = values
		elif _pattern in BattleSoulLinks.PATTERNS:
			for field in ["targets","partner_targets","target_groups"]:
				if params.has(field): _serving_parameters[field] = params[field]
		elif _pattern == "diagnostic_sweep":
			_serving_parameters["targets"] = params.get("targets", []).duplicate()
		else:
			configure(_pattern, _seed, params)

	func update_arena(geometry: Dictionary, anchored: bool = false) -> void:
		if _creator != null: _creator.geometry = geometry
		if _puppet != null: _puppet.geometry = geometry
		if _yael != null: _yael.geometry = geometry
		if _fracture != null:
			_fracture.geometry = geometry
			_fracture.params["anchor_used"] = anchored
		for segment in _segments: segment.timeline.update_arena(geometry,anchored)

	func update_momentum(params: Dictionary) -> void:
		if _momentum != null: _momentum.update({"momentum_stops":params.get("momentum_stops",{}),"momentum_obstacles":params.get("momentum_obstacles",[])})
		for index in range(_segments.size()):
			var child: Timeline = _segments[index].timeline
			if _pattern == "boss_final_sequence" and params.has("segments"):
				var spec: Dictionary = params.segments[index]
				if child._momentum != null and int(child._serving_parameters.get("momentum_tier",0)) != int(spec.params.get("momentum_tier",0)):
					var prepared: Dictionary = spec.params.duplicate(true)
					var points: Array[Vector2] = []
					for target_index in spec.target_indices: points.append(params.targets[int(target_index)])
					prepared["targets"] = points
					child.configure(String(spec.pattern),int(spec.seed),prepared)
			child.update_momentum(params)
	func momentum_presentation(elapsed: float) -> Dictionary:
		if _momentum != null: return _momentum.presentation()
		var fallback: Dictionary = {}
		for segment in _segments:
			if elapsed < float(segment.offset) or elapsed >= float(segment.until): continue
			var child: Timeline = segment.timeline
			var data := child.momentum_presentation(elapsed - float(segment.offset))
			if data.get("charging",false) or data.get("warning",false) or data.get("staggered",false): return data
			if fallback.is_empty(): fallback = data
		return fallback

	func update_audience_schedule(params: Dictionary) -> void:
		if _theatre != null: _theatre.update_marks(params.get("attention_marks",[]))
		if _pattern != "boss_final_sequence": return
		for index in range(_segments.size()):
			var spec: Dictionary = params.segments[index]
			var child: Timeline = _segments[index].timeline
			if int(child._serving_parameters.get("attention_tier",0)) != int(spec.params.get("attention_tier",0)):
				child.configure(String(spec.pattern),int(spec.seed),spec.params)
	func theatre_presentation(elapsed: float) -> Dictionary:
		if _theatre != null and _pattern != "boss_final_sequence": return _theatre.presentation(elapsed)
		var selected: Dictionary = {}
		for segment in _segments:
			if elapsed >= float(segment.offset) and elapsed < float(segment.until):
				var child: Timeline = segment.timeline
				if child._theatre == null: continue
				var data := child._theatre.presentation(elapsed - float(segment.offset))
				if not data.get("poses",[]).is_empty(): return data
				if selected.is_empty(): selected = data
		return selected

	func update_illusion_anchors(ids: Array) -> void:
		if _illusion != null: _illusion.set_broken(ids)
		for segment in _segments: segment.timeline.update_illusion_anchors(ids)

	func illusion_presentation(elapsed: float) -> Dictionary:
		if _illusion != null: return _illusion.presentation(elapsed)
		var selected: Dictionary = BattleIllusions.EMPTY
		for index in range(_segments.size() - 1,-1,-1):
			var segment: Dictionary = _segments[index]
			if elapsed >= float(segment.offset) and elapsed < float(segment.get("until",INF)):
				var data: Dictionary = segment.timeline.illusion_presentation(elapsed - float(segment.offset))
				if data.is_empty(): continue
				if selected.is_empty(): selected = data
				else:
					# A projection empowered by any overlapping component is marked real.
					for pose in selected.poses:
						for other in data.poses:
							if other.real and Vector2(pose.position).distance_squared_to(other.position) < 196: pose.real = true
		return selected

	func clear() -> void:
		_illusion = null
		_theatre = null
		_momentum = null
		_nim = null
		_vital = null
		_creator = null
		_puppet = null
		_yael = null
		_fracture = null
		active.clear()
		_segments.clear()
		_records.clear()
		_origins.clear()
		_serving_parameters.clear()
		_scratch.clear()
		_phase_waves.clear()
		_rail_cells.clear()
		_pattern = ""
		_count = 0

	func configure(pattern: String, seed: int, params: Dictionary) -> void:
		active.clear()
		_segments.clear()
		_records.clear()
		_origins.clear()
		_pattern = pattern
		_seed = seed
		_serving_parameters = params.duplicate(true)
		_geometry_scale = maxf(0.1,float(params.get("geometry_scale",1.0)))
		_motion_scale = maxf(0.01,float(params.get("motion_scale",1.0)))
		_scratch.clear()
		_phase_waves.clear()
		_rail_cells.clear()
		_illusion = null
		_theatre = null
		_momentum = null
		_nim = null
		_vital = null
		_creator = null
		_puppet = null
		_yael = null
		_fracture = null
		if bool(params.get("vital_theme",false)):
			_vital = BattleVitalPatterns.new()
			_vital.configure(pattern,seed,params)
			return
		if bool(params.get("nim_theme",false)):
			_nim = BattleNimPatterns.new()
			_nim.configure(pattern,seed,params)
			return
		if pattern in BattleJherome.PATTERNS or pattern in BattleJherome.EXTRA:
			_creator = BattleJheromePatterns.new()
			_creator.configure(pattern,seed,params)
			return
		if pattern in BattleYhuan.PATTERNS:
			_puppet = BattleYhuanPatterns.new()
			_puppet.configure(pattern,seed,params)
			return
		if pattern in BattleYael.PATTERNS:
			_yael = BattleYaelPatterns.new()
			_yael.configure(pattern,seed,params)
			return
		if pattern in BattleFracturePatterns.PATTERNS:
			_fracture = BattleFracturePatterns.new()
			_fracture.configure(pattern,seed,params)
			return
		if pattern in BattleMomentumPatterns.PATTERNS:
			_momentum = BattleMomentumPatterns.new()
			_momentum.configure(pattern,seed,params)
			return
		if pattern in AudienceAttention.PATTERNS or (pattern == "boss_final_sequence" and bool(params.get("audience_theme",false))):
			_theatre = BattleTheatrePatterns.new()
			_theatre.configure(pattern,seed,params)
			if pattern != "boss_final_sequence": return
		if pattern in BattleIllusions.PATTERNS:
			_illusion = BattleIllusions.new()
			_illusion.configure(pattern,seed,params)
			return
		for _index in range(64): _scratch.append({"shape":"", "center":Vector2.ZERO,"radius":0.0,"size":Vector2.ZERO,"damaging":false,"kind":"","thickness":0.0,"gap_angle":0.0,"gap_width":0.0,"start_angle":0.0,"span":0.0})
		if pattern == "boss_final_sequence":
			for spec in params.get("segments", []):
				var child := Timeline.new()
				var child_params: Dictionary = spec.params.duplicate(true)
				if child_params.has("target_times"):
					var points: Array[Vector2] = []
					for target_index in spec.target_indices: points.append(params.targets[int(target_index)])
					child_params["targets"] = points
					for field in ["partner_targets","target_groups"]:
						if not params.has(field): continue
						var values: Array = []
						for target_index in spec.target_indices: values.append(params[field][int(target_index)])
						child_params[field] = values
				child.configure(String(spec.pattern),int(spec.seed),child_params)
				_segments.append({"offset":spec.offset,"until":spec.until,"timeline":child})
			return
		if pattern == "resonance_override":
			var specifications := [
				[0.0,"resonance_rings",{"count":2,"interval":2.5,"warning_time":1.0,"speed":28.0}],
				[6.0,"relay_rail",{"wave_times":[1.5,3.1,4.5],"warning_time":0.9,"resonance_steps":[{"at":0.0,"mode":1}]}],
				[12.0,"phase_break",{"count":2,"interval":3.1,"warning_time":1.0,"speed":144.0}],
				[18.0,"orbital_interference",{"count":3,"interval":2.0,"warning_time":1.0}],
				[26.0,"resonance_rings",{"count":2,"interval":3.3,"warning_time":1.0,"speed":30.0}],
				[27.0,"echo_cross",{"count":2,"interval":3.5,"warning_time":1.0}]]
			for index in range(specifications.size()):
				var spec: Array = specifications[index]
				var child := Timeline.new()
				child.configure(String(spec[1]),seed + index * 2521,_inherit_tuning(spec[2]))
				_segments.append({"offset":float(spec[0]),"until":[6.0,12.0,18.0,26.0,36.0,36.0][index],"timeline":child})
			return
		if pattern == "full_diagnostic":
			var specifications := [
				[0.0, "scanline", {"count":2,"interval":2.6,"warning_time":1.1,"sweep_time":1.8}],
				[5.0, "calibration_grid", {"count":3,"interval":2.2,"warning_time":1.3,"hold_time":0.6,"danger_count":4}],
				[8.0, "loose_components", {"count":5,"interval":0.8,"warning_time":0.9,"speed":78.0,"radius":4.5}],
				[14.0, "diagnostic_sweep", {"target_times":[0.0,1.8,3.6],"targets":params.get("targets",[]),"warning_time":1.25,"radius":17.0}],
				[19.5, "scanline", {"count":1,"interval":3.0,"warning_time":1.1,"sweep_time":1.3}]]
			for index in range(specifications.size()):
				var spec: Array = specifications[index]
				var child := Timeline.new()
				child.configure(String(spec[1]), seed + index * 2027, _inherit_tuning(spec[2]))
				_segments.append({"offset":float(spec[0]), "timeline":child})
			return
		if pattern == "last_serving":
			# Bounded overlap: narrow plates + trays, then a separate table lane.
			var extra := 1 if int(params.get("party_size", 1)) >= 3 else 0
			var specifications := [
				[0.0, "plate_drop", {"count":5 + extra,"interval":0.85,"warning_time":0.95,"speed":88.0,"radius":7.0}],
				[3.5, "rolling_servings", {"count":4,"interval":1.1,"warning_time":1.0,"speed":106.0,"width":27.0,"height":11.0}],
				[8.5, "table_rush", {"count":2,"interval":2.8,"warning_time":1.25,"speed":112.0,"width":90.0,"height":26.0}],
				[13.5, "plate_drop", {"count":4 + extra,"interval":0.55,"warning_time":0.95,"speed":96.0,"radius":7.0}]]
			for index in range(specifications.size()):
				var spec: Array = specifications[index]
				var child := Timeline.new()
				child.configure(String(spec[1]), seed + index * 1613, _inherit_tuning(spec[2]))
				_segments.append({"offset":float(spec[0]), "timeline":child})
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		_count = clampi(int(params.get("count", 18 if pattern == "falling" else 16 if pattern == "horizontal" else 4)),0,32)
		_interval = float(params.get("interval", 0.22 if pattern == "falling" else 0.27 if pattern == "horizontal" else 0.9))
		_speed = float(params.get("speed", 80.0 if pattern == "falling" else 100.0 if pattern == "horizontal" else 55.0)) * (1.0 if params.has("speed") else _motion_scale)
		_radius = float(params.get("radius", 5.0))
		_thickness = float(params.get("thickness", 8.0))
		_warning = float(params.get("warning_time", 0.45))
		_maximum = float(params.get("max_radius", 105.0))
		if pattern in BattleSoulLinks.PATTERNS:
			for index in range(_count): _origins.append(Vector2(rng.randf_range(48,240),rng.randf_range(20,92)))
			return
		if pattern in BattleFlowField.PATTERNS:
			for index in range(_count): _origins.append(Vector2(rng.randf_range(36,252), rng.randf_range(24,88)))
			return
		if pattern in ["bass_drop","waveform","spotlight","tentacle_mix","eight_track_grid"]:
			var safe := int(params.get("safe_lane",posmod(seed,4)))
			for index in range(_count):
				var lane := posmod(seed + index,3)
				if lane >= safe: lane += 1
				_origins.append(Vector2(36.0 + lane * 72.0,24.0 + index % 3 * 32.0))
			return
		if pattern == "relay_rail" and params.get("overlapping_packets",false):
			var recent_cells: Array[int] = []
			for _time in params.get("wave_times",[]):
				var candidates: Array[int] = []
				for cell in range(6):
					if cell in recent_cells: continue
					if cell == 0 and 1 in recent_cells: continue
					if cell == 5 and 4 in recent_cells: continue
					if cell > 0 and cell < 5 and cell - 1 in recent_cells and cell + 1 in recent_cells: continue
					candidates.append(cell)
				var selected := candidates[rng.randi_range(0,candidates.size() - 1)]
				_rail_cells.append(selected)
				recent_cells.append(selected)
				if recent_cells.size() > 2: recent_cells.pop_front()
		if pattern == "phase_break" and params.get("varied_phase",false):
			var previous_kind := -1
			var repeated := 0
			for index in range(_count):
				var kind := rng.randi_range(0,1)
				if repeated >= 2 and kind == previous_kind: kind = 1 - kind
				if params.get("paired_echo",false): kind = index % 2
				repeated = repeated + 1 if kind == previous_kind else 1
				previous_kind = kind
				var start := float(params.get("start_delay",0.4)) + index * _interval
				var direction := rng.randi_range(0,3)
				_phase_waves.append({"at":start,"direction":direction,"kind":kind})
				if params.get("phase_pairs",false): _phase_waves.append({"at":start + 0.22,"direction":(direction + 2) % 4,"kind":kind})
		if pattern in ["resonance_rings", "relay_rail", "phase_break", "orbital_interference", "echo_cross"]:
			return
		if pattern in ["scanline", "calibration_grid", "loose_components", "diagnostic_sweep"]:
			for index in range(_count):
				var x := float(params.columns[index % params.columns.size()]) if params.has("columns") else float(32 + (index * 2 + seed % 5) % 5 * 56)
				_origins.append(Vector2(x, 0))
			return
		if pattern in ["plate_drop", "rolling_servings", "table_rush"]:
			_count = clampi(int(params.get("count",4)),0,32)
			_interval = float(params.get("interval", 1.0))
			_warning = float(params.get("warning_time", 0.9))
			for index in range(_count):
				var origin := Vector2(rng.randf_range(24, ARENA_SIZE.x - 24), 0)
				if pattern == "plate_drop":
					origin.x = 32.0 + float((index * 2 + seed % 5) % 5) * 56.0
				else:
					origin = Vector2(0, [20.0, 56.0, 92.0][(index + seed % 3) % 3])
				if params.has("columns") and pattern == "plate_drop": origin.x = float(params.columns[index % params.columns.size()])
				if params.has("lanes") and pattern != "plate_drop": origin.y = float(params.lanes[index % params.lanes.size()])
				elif params.get("varied_lanes",false) and pattern != "plate_drop": origin.y = rng.randf_range(16.0,96.0)
				_origins.append(origin)
			return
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
			_records.append({"shape": "ring" if pattern == "expanding" else "circle", "center": origin, "radius": _radius * _geometry_scale, "thickness": _thickness * _geometry_scale, "damaging": true})
		_lifetime = 0.0
		if _speed > 0:
			_lifetime = (_maximum if pattern == "expanding" else ARENA_SIZE.y + 2 * _radius if pattern == "falling" else ARENA_SIZE.x + 2 * _radius) / _speed

	func _inherit_tuning(base: Dictionary) -> Dictionary:
		var result := base.duplicate(true)
		result["geometry_scale"] = float(base.get("geometry_scale",1.0)) * _geometry_scale
		result["motion_scale"] = _motion_scale
		if result.has("speed"): result.speed = float(result.speed) * _motion_scale
		if result.has("interval"): result.interval = float(result.interval) / _motion_scale
		if result.has("sweep_time"): result.sweep_time = float(result.sweep_time) / _motion_scale
		return result

	func evaluate(elapsed: float) -> Array[Dictionary]:
		active.clear()
		_scratch_cursor = 0
		if _vital != null: return _vital.evaluate(elapsed)
		if _nim != null: return _nim.evaluate(elapsed)
		if _pattern in ["boss_final_sequence", "last_serving", "full_diagnostic", "resonance_override"]:
			for segment in _segments:
				if elapsed < float(segment.offset) or elapsed >= float(segment.get("until",INF)): continue
				var child: Timeline = segment.timeline
				active.append_array(child.evaluate(elapsed - float(segment.offset)))
			if _theatre != null: _theatre.append_marks(elapsed,active)
			return active
		if _creator != null:
			active.append_array(_creator.evaluate(elapsed))
			return active
		if _puppet != null:
			active.append_array(_puppet.evaluate(elapsed))
			return active
		if _yael != null:
			active.append_array(_yael.evaluate(elapsed))
			return active
		if _fracture != null:
			active.append_array(_fracture.evaluate(elapsed))
			return active
		if _momentum != null:
			active.append_array(_momentum.evaluate(elapsed))
			return active
		if _theatre != null:
			active.append_array(_theatre.evaluate(elapsed))
			return active
		if _illusion != null:
			active.append_array(_illusion.evaluate(elapsed))
			return active
		if _pattern in BattleSoulLinks.PATTERNS:
			_evaluate_links(elapsed)
			return active
		if _pattern in BattleFlowField.PATTERNS:
			_evaluate_flow(elapsed)
			return active
		if _pattern in ["bass_drop","waveform","spotlight","tentacle_mix","eight_track_grid"]:
			_evaluate_emman(elapsed)
			return active
		if _pattern in ["resonance_rings", "relay_rail", "phase_break", "orbital_interference", "echo_cross"]:
			_evaluate_relay(elapsed)
			return active
		if _pattern in ["scanline", "calibration_grid", "loose_components", "diagnostic_sweep"]:
			_evaluate_diagnostics(elapsed)
			return active
		if _pattern in ["plate_drop", "rolling_servings", "table_rush"]:
			_evaluate_servings(elapsed)
			return active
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


	func _evaluate_links(elapsed: float) -> void:
		if _serving_parameters.get("visual_only",false): return
		var slim := bool(_serving_parameters.get("simplified",false))
		if _pattern in ["shared_burden","gather_release"]:
			var times: Array = _serving_parameters.get("target_times",[])
			var points: Array = _serving_parameters.get("targets",[])
			var partners: Array = _serving_parameters.get("partner_targets",[])
			var groups: Array = _serving_parameters.get("target_groups",[])
			for index in range(mini(times.size(),points.size())):
				var age := elapsed - float(times[index])
				if _pattern == "shared_burden":
					if points[index].x < 0: continue
					if age >= 0 and age <= _warning + 0.35: _emit("circle",points[index],_radius,Vector2.ZERO,age >= _warning,"burden_primary")
					for copy in range(int(_serving_parameters.get("secondary_count",1))):
						var echo_age := age - float(_serving_parameters.get("echo_delay",0.85)) - copy * 1.5
						if index >= partners.size() or partners[index].x < 0 or echo_age < 0 or echo_age > _warning + 0.35: continue
						_emit("circle",partners[index],_radius,Vector2.ZERO,echo_age >= _warning,"burden_echo")
				else:
					if index >= groups.size() or age < 0 or age > _warning + 0.4: continue
					for point in groups[index]: _emit("circle",point,_radius,Vector2.ZERO,age >= _warning,"release_circle")
			if _pattern == "shared_burden": return
			var period := float(_serving_parameters.get("command_seconds",3.2))
			var phase := int(elapsed / period)
			if phase % 2 == 0:
				var age := fmod(elapsed,period)
				# Broad central field; even simplified separate lanes fit inside it.
				_corridor_rect(Vector2(40,56),Vector2(80,112),age >= _warning,"gather_wall",0,80,208)
				_corridor_rect(Vector2(248,56),Vector2(80,112),age >= _warning,"gather_wall",0,80,208)
			return
		if _pattern == "separate_paths":
			var roster: Array = _serving_parameters.get("link_roster",[])
			if elapsed < float(_serving_parameters.get("start_delay",0.3)): return
			var damaging := elapsed >= float(_serving_parameters.get("start_delay",0.3)) + _warning
			for index in range(roster.size()):
				var lane_index := 1 if roster.size() == 1 else index
				var center := 112.0 + index % 2 * 64 if slim else BattleSoulLinks.lane_center(lane_index,elapsed,bool(_serving_parameters.get("moving_paths",false)))
				var half := maxf(BattleModel.SOUL_RADIUS + 2.0,float(_serving_parameters.get("lane_width",48)) * 0.5)
				var left := center - half
				var right := center + half
				_corridor_rect(Vector2(left * 0.5,56),Vector2(left,112),damaging,"path_pressure",0,left,right)
				active.back()["for_peer"] = int(roster[index].peer_id)
				_corridor_rect(Vector2((right + 288) * 0.5,56),Vector2(288 - right,112),damaging,"path_pressure",0,left,right)
				active.back()["for_peer"] = int(roster[index].peer_id)
			return
		for index in range(_count):
			var age := elapsed - index * _interval - float(_serving_parameters.get("start_delay",0.2))
			if age < 0: continue
			if _pattern == "mothers_thread":
				var travel := maxf(0,age - _warning) * _speed
				if travel > 308: continue
				var positive := index % 2 == 0
				var point := Vector2(-6 + travel if positive else 294 - travel,28 if slim else _origins[index].y)
				if age < _warning: point.x = 6 if positive else 282
				_emit("circle",point,4,Vector2.ZERO,age >= _warning,"thread_pulse")
			elif _pattern == "memory_bloom":
				for copy in range(int(_serving_parameters.get("echo_count",1)) + 1):
					var echo_age := age - copy * float(_serving_parameters.get("echo_delay",1.6))
					if echo_age < 0: continue
					var radius := 9 + maxf(0,echo_age - _warning) * _speed
					if radius > 255: continue
					var point := Vector2(144,12) if slim else _origins[index]
					var angle := PI * 0.5 if slim else float((_seed + index + copy) % 4) * PI * 0.5
					_emit("arc_ring",point,radius,Vector2.ZERO,echo_age >= _warning,"memory_flower" if copy == 0 else "memory_echo",4,angle,2.3 if slim else 1.9)

	func _evaluate_flow(elapsed: float) -> void:
		var global_time := elapsed + float(_serving_parameters.get("flow_offset",0))
		var start_delay := float(_serving_parameters.get("start_delay",0))
		for index in range(_count):
			var born := start_delay + index * _interval
			var age := elapsed - born
			if age < 0: continue
			var travel := maxf(0,age - _warning)
			var origin := Vector2(144,56) if _serving_parameters.get("ripple_origin","") == "CENTER" else Vector2(144,16) if _serving_parameters.get("simplified",false) else _origins[index]
			match _pattern:
				"ripple_path":
					var radius := 8 + travel * _speed
					if radius > 310: continue
					# Common lower corridor in mixes; normal attacks rotate a broad safe gap.
					var angle := PI * 0.5 if _serving_parameters.get("simplified",false) else float((_seed + index) % 4) * PI * 0.5
					_emit("arc_ring",origin,radius,Vector2.ZERO,age >= _warning,"flow_ripple",4,angle,1.9)
				"drift_orbs":
					if travel > 6: continue
					var from_left := index % 2 == 0
					var point := Vector2(-8 if from_left else 296,24 + index % 3 * 32)
					point.x += travel * _speed * (1 if from_left else -1)
					var begin := born + _warning + float(_serving_parameters.get("flow_offset",0))
					point += BattleFlowField.displacement(_serving_parameters,begin,global_time) * float(_serving_parameters.get("curve",0.65))
					if _serving_parameters.get("simplified",false): point.y = clampf(point.y,8,65)
					if age < _warning: point = point.clamp(Vector2(5,5),Vector2(283,107))
					if Rect2(-12,-12,312,136).has_point(point): _emit("circle",point,4,Vector2.ZERO,age >= _warning,"drift_orb")
				"gentle_current":
					var direction_config := BattleFlowField.configuration(_serving_parameters,born + float(_serving_parameters.get("flow_offset",0)))
					var vector: Vector2 = direction_config.get("vector",Vector2.RIGHT)
					var horizontal := absf(vector.x) >= absf(vector.y)
					var positive := vector.x >= 0 if horizontal else vector.y >= 0
					var distance := travel * _speed
					if distance > (310 if horizontal else 132): continue
					var point := Vector2(296 - distance if positive else -8 + distance,origin.y) if horizontal else Vector2(origin.x,120 - distance if positive else -8 + distance)
					if _serving_parameters.get("simplified",false): point = Vector2(296 - distance if positive else -8 + distance,28)
					if age < _warning: point = point.clamp(Vector2(6,6),Vector2(282,106))
					_emit("circle",point,5,Vector2.ZERO,age >= _warning,"current_pulse")
				"undertow":
					if travel > 0.65: continue
					var direction_config := BattleFlowField.configuration(_serving_parameters,born + float(_serving_parameters.get("flow_offset",0)))
					var vector: Vector2 = direction_config.get("vector",Vector2.RIGHT)
					var point := Vector2(144,12 if vector.y < 0 else 100) if absf(vector.y) > absf(vector.x) else Vector2(14 if vector.x < 0 else 274,56)
					var extent := Vector2(288,16) if absf(vector.y) > absf(vector.x) else Vector2(20,112)
					if _serving_parameters.get("simplified",false): point = Vector2(144,12); extent = Vector2(288,16)
					_rect(point,extent,age >= _warning,"undertow_edge")
				"still_point":
					if travel > 0.5: continue
					var pocket := BattleFlowField.configuration(_serving_parameters,born + float(_serving_parameters.get("flow_offset",0)))
					var center: Vector2 = pocket.get("calm",Vector2(144,56))
					var radius := float(pocket.get("calm_radius",24))
					# Warned wall with a full-height refuge wider than a Soul.
					var left := maxf(0,center.x - radius - 6)
					var right := minf(288,center.x + radius + 6)
					if _serving_parameters.get("simplified",false):
						_rect(Vector2(144,35),Vector2(288,8),age >= _warning,"still_wave")
					else:
						_corridor_rect(Vector2(left * 0.5,56),Vector2(left,112),age >= _warning,"still_wave",0,left,right)
						_corridor_rect(Vector2((right + 288) * 0.5,56),Vector2(288 - right,112),age >= _warning,"still_wave",0,left,right)

	func _evaluate_emman(elapsed: float) -> void:
		var safe := int(_serving_parameters.get("safe_lane",posmod(_seed,4)))
		var gap_start := safe * 72.0
		var gap_end := gap_start + 72.0
		if _pattern in ["spotlight","tentacle_mix"]:
			var times: Array = _serving_parameters.get("target_times",[])
			var points: Array = _serving_parameters.get("targets",[])
			for index in range(mini(times.size(),points.size())):
				var age := elapsed - float(times[index])
				var point: Vector2 = points[index]
				if age < 0 or age > _warning + float(_serving_parameters.get("target_hold",0.6)) or point.x < 0: continue
				var drift := maxf(0,1.0 - age / maxf(0.1,_warning - 0.3))
				var center := point + Vector2(sin(age * 4 + index) * 8,cos(age * 3) * 5) * drift if _pattern == "spotlight" else point
				_emit("circle",center,_radius,Vector2.ZERO,age >= _warning,"spotlight" if _pattern == "spotlight" else "tentacle_slam")
			if _pattern == "spotlight": return
		for index in range(_count):
			var age := elapsed - index * _interval
			if age < 0: continue
			var moving := age - _warning
			var point := _origins[index]
			match _pattern:
				"bass_drop":
					if moving > 0.65: continue
					_emit("circle",point,_radius,Vector2.ZERO,moving >= 0,"bass_beat")
					if _serving_parameters.get("double",false) and index % 3 == 2:
						_emit("circle",Vector2(point.x,112 - point.y),_radius,Vector2.ZERO,moving >= 0,"bass_beat")
				"waveform":
					for copy in range(2 if _serving_parameters.get("double",false) else 1):
						var wave_age := age - copy * 0.30
						if wave_age < 0: continue
						var wave_moving := wave_age - _warning
						var travel := maxf(0,wave_moving) * _speed
						if travel > 128: continue
						var reverse := (index + copy) % 2 == 1
						var y := 112 - travel if reverse else travel
						if wave_moving < 0: y = 106 if reverse else 6.0
						_corridor_rect(Vector2(gap_start * 0.5,y),Vector2(gap_start,8),wave_moving >= 0,"waveform",0,gap_start,gap_end)
						_corridor_rect(Vector2((gap_end + 288) * 0.5,y),Vector2(288 - gap_end,8),wave_moving >= 0,"waveform",0,gap_start,gap_end)
				"tentacle_mix":
					if moving > 1.10: continue
					var extent := minf(68,maxf(0,moving) * _speed + 14)
					if index % 2 == 0:
						var from_bottom := index % 4 == 2
						var y := 112 - extent * 0.5 if from_bottom else extent * 0.5
						_rect(Vector2(point.x,y),Vector2(14,extent),moving >= 0,"tentacle")
					else:
						var left := safe > 0 and (index % 4 == 1 or safe == 3)
						var length := minf(gap_start if left else 288 - gap_end,extent)
						_rect(Vector2(length * 0.5 if left else 288 - length * 0.5,point.y),Vector2(length,14),moving >= 0,"tentacle")
				"eight_track_grid":
					if moving > 0.80: continue
					var first := posmod(_seed + index,3)
					for layer in range(2):
						var lane := (first + layer) % 3
						if lane >= safe: lane += 1
						_corridor_rect(Vector2(36 + lane * 72,56),Vector2(64,108),moving >= 0,"beat_grid",0,gap_start,gap_end)

	func _evaluate_relay(elapsed: float) -> void:
		if _pattern == "phase_break" and not _phase_waves.is_empty():
			for wave in _phase_waves:
				var age := elapsed - float(wave.at)
				if age < 0: continue
				var moving := age - _warning
				var direction := int(wave.direction)
				var vertical := direction >= 2
				var reverse := direction % 2 == 1
				var dimension := ARENA_SIZE.y if vertical else ARENA_SIZE.x
				var travel := -10.0 + maxf(0,moving) * _speed
				if travel > dimension + 10: continue
				var coordinate := dimension - travel if reverse else travel
				if moving < 0: coordinate = dimension - 6 if reverse else 6.0
				_emit("rect",Vector2(144,coordinate) if vertical else Vector2(coordinate,56),0,Vector2(288,10) if vertical else Vector2(10,112),moving >= 0,"phase_barrier",0,0,0,int(wave.kind))
			return
		if _pattern == "relay_rail":
			var times: Array = _serving_parameters.get("wave_times",[2.0,4.0,6.0,8.0,10.0])
			var config := BattleSoulResonance.configuration_at(_serving_parameters,elapsed)
			var vertical: bool = config.get("axis","horizontal") == "vertical"
			for index in range(times.size()):
				var age := elapsed - float(times[index])
				var hold := float(_serving_parameters.get("packet_hold",0.5))
				if age < 0 or age > _warning + hold: continue
				var coordinate := 22.0 + float((index + _seed) % 4) * 22.0 if vertical else 48.0 + float((index + _seed) % 4) * 64.0
				var extent := Vector2(38,14) if vertical else Vector2(22,34)
				if not _rail_cells.is_empty():
					var cell_size := (ARENA_SIZE.y if vertical else ARENA_SIZE.x) / 6.0
					coordinate = (float(_rail_cells[index]) + 0.5) * cell_size
					extent = Vector2(38,cell_size - 2) if vertical else Vector2(cell_size - 2,34)
				_rect(Vector2(144,coordinate) if vertical else Vector2(coordinate,56),extent,age >= _warning,"relay_packet")
			return
		for index in range(_count):
			var start := float(_serving_parameters.get("start_delay",1.6)) + index * _interval
			var age := elapsed - start
			if age < 0: continue
			var moving := age - _warning
			if _pattern == "resonance_rings":
				var radius := 8.0 + maxf(0,moving) * _speed
				if radius > float(_serving_parameters.get("max_radius",240)): continue
				_emit("arc_ring",Vector2(96 + (_seed + index) % 2 * 96,36 + index % 2 * 40),radius,Vector2.ZERO,moving >= 0,"",float(_serving_parameters.get("thickness",5)),float((_seed + index) % 8) * TAU / 8.0,float(_serving_parameters.get("gap_width",1.1)))
			elif _pattern == "phase_break":
				var x := -10.0 + maxf(0,moving) * _speed
				if x > ARENA_SIZE.x + 10: continue
				_emit("rect",Vector2(x if moving >= 0 else 6,56),0,Vector2(10,112),moving >= 0,"phase_barrier",0,0,0,index % 2)
				if bool(_serving_parameters.get("secondary",false)):
					_emit("rect",Vector2(clampf(x + 28,0,288),30 + index % 2 * 52),0,Vector2(12,12),moving >= 0,"phase_barrier",0,0,0,index % 2)
			elif _pattern == "orbital_interference":
				if age > _warning + float(_serving_parameters.get("hold_time",0.75)): continue
				_emit("ring",BattleSoulResonance.ANCHOR,BattleSoulResonance.RADII[(_seed + index) % 3],Vector2.ZERO,moving >= 0,"",5.0)
				if age >= 0:
					_emit("orbital_arc",BattleSoulResonance.ANCHOR,34.0,Vector2.ZERO,moving >= 0,"",5.0,elapsed * 1.1 * _motion_scale,0.45)
					if bool(_serving_parameters.get("extra_arc",false)):
						_emit("orbital_arc",BattleSoulResonance.ANCHOR,46.0,Vector2.ZERO,moving >= 0,"",4.0,elapsed * 1.2 * _motion_scale + PI,0.3)
			elif _pattern == "echo_cross":
				var return_time := float(_serving_parameters.get("echo_return_time",3.0))
				if age > return_time + 0.4: continue
				var point := Vector2(96 + (_seed + index) % 2 * 96,36 + index % 2 * 40)
				var echo := age >= return_time
				var damaging := (age >= _warning and age < _warning + 0.35) or echo
				var config := BattleSoulResonance.configuration_at(_serving_parameters,elapsed)
				var phase_kind := -1
				if int(config.get("mode",0)) == BattleSoulResonance.Mode.PHASE: phase_kind = int(_serving_parameters.get("phase_kind_override", 1 if age >= _warning + 0.35 else 0))
				_emit("rect",point,0,Vector2(80,7),damaging,"echo",0,0,0,phase_kind)
				_emit("rect",point,0,Vector2(7,50),damaging,"echo",0,0,0,phase_kind)

	func _corridor_rect(center: Vector2, extent: Vector2, damaging: bool, kind: String, axis: int, gap_start: float, gap_end: float) -> void:
		if extent.x <= 0 or extent.y <= 0: return
		var before := active.size()
		_emit("rect",center,0,extent,damaging,kind)
		if active.size() == before: return
		var hazard: Dictionary = active.back()
		var size: Vector2 = hazard.size
		var position: Vector2 = hazard.center
		var half_gap := maxf(BattleModel.SOUL_RADIUS + 2.0,(gap_end - gap_start) * 0.5)
		var middle := (gap_start + gap_end) * 0.5
		var low := position[axis] - size[axis] * 0.5
		var high := position[axis] + size[axis] * 0.5
		if center[axis] < middle: high = minf(high,middle - half_gap)
		else: low = maxf(low,middle + half_gap)
		size[axis] = maxf(0,high - low)
		position[axis] = (low + high) * 0.5
		hazard.size = size
		hazard.center = position
		if size[axis] <= 0: hazard.damaging = false

	func _rect(center: Vector2, extent: Vector2, damaging: bool, kind: String) -> void:
		if extent.x > 0 and extent.y > 0: _emit("rect",center,0,extent,damaging,kind)
	func _evaluate_diagnostics(elapsed: float) -> void:
		if _pattern == "diagnostic_sweep":
			var times: Array = _serving_parameters.get("target_times", [])
			var points: Array = _serving_parameters.get("targets", [])
			for index in range(mini(times.size(), points.size())):
				var age := elapsed - float(times[index])
				var point: Vector2 = points[index]
				if age < 0 or age > _warning + float(_serving_parameters.get("target_hold",0.4)) or point.x < 0: continue
				_emit("circle",point,_radius,Vector2.ZERO,age >= _warning,"diagnostic")
			return
		for index in range(_count):
			var age := elapsed - index * _interval
			if age < 0: continue
			var moving_age := age - _warning
			if _pattern == "scanline":
				var sweep := float(_serving_parameters.get("sweep_time", 2.0))
				if moving_age > sweep: continue
				var vertical := index % 2 == 1
				var dimension := ARENA_SIZE.x if vertical else ARENA_SIZE.y
				var travel := clampf(moving_age / sweep, 0, 1) * dimension
				var gap_start := 35.0 if vertical else 64.0 + float((index + _seed) % 2) * 80.0
				var gap_size := 42.0 if vertical else 76.0
				if _serving_parameters.get("center_gap", false):
					gap_start = 26.0 if vertical else 88.0
					gap_size = 60.0 if vertical else 112.0
					if not vertical and _serving_parameters.has("gap_center_x"): gap_start = clampf(float(_serving_parameters.gap_center_x) - gap_size * 0.5,0,ARENA_SIZE.x - gap_size)
				var thickness := dimension if moving_age < 0 else 5.0
				var axis_center := dimension * 0.5 if moving_age < 0 else travel
				if vertical:
					_corridor_rect(Vector2(axis_center,gap_start * 0.5),Vector2(thickness,gap_start),moving_age >= 0,"scan",1,gap_start,gap_start + gap_size)
					_corridor_rect(Vector2(axis_center,(gap_start + gap_size + ARENA_SIZE.y) * 0.5),Vector2(thickness,ARENA_SIZE.y - gap_start - gap_size),moving_age >= 0,"scan",1,gap_start,gap_start + gap_size)
				else:
					_corridor_rect(Vector2(gap_start * 0.5,axis_center),Vector2(gap_start,thickness),moving_age >= 0,"scan",0,gap_start,gap_start + gap_size)
					_corridor_rect(Vector2((gap_start + gap_size + ARENA_SIZE.x) * 0.5,axis_center),Vector2(ARENA_SIZE.x - gap_start - gap_size,thickness),moving_age >= 0,"scan",0,gap_start,gap_start + gap_size)
			elif _pattern == "calibration_grid":
				if moving_age > float(_serving_parameters.get("hold_time", 0.7)): continue
				var count := int(_serving_parameters.get("danger_count", 4))
				var marked := 0
				for offset in range(9):
					var cell := (offset * 2 + index + int(_origins[0].x)) % 9
					var safe_cell := int(_serving_parameters.get("safe_cell",4))
					if safe_cell != 4:
						# Make standing at center unsafe before filling other marked cells.
						cell = 4 if offset == 0 else (offset * 2 + index + int(_origins[0].x)) % 9
						if offset > 0 and cell == 4: continue
					if cell == safe_cell: continue
					var extent := ARENA_SIZE / Vector2(3, 3)
					_rect(Vector2((cell % 3 + 0.5) * extent.x,(floori(cell / 3.0) + 0.5) * extent.y),extent - Vector2(4,4),moving_age >= 0,"grid")
					marked += 1
					if marked == count: break
			elif _pattern == "loose_components":
				var x := _origins[index].x
				if moving_age < 0:
					_rect(Vector2(x,8),Vector2(14,8),false,"component_warning")
					continue
				var bounce_at := (ARENA_SIZE.y - 4) / _speed
				var y := -4.0 + moving_age * _speed
				if moving_age > bounce_at:
					var bounce_age := moving_age - bounce_at
					y = ARENA_SIZE.y - 8 - 42.0 * bounce_age + 70.0 * bounce_age * bounce_age
				if y > ARENA_SIZE.y + _radius: continue
				_emit("circle",Vector2(x + (12.0 if index % 2 == 0 else -12.0) * moving_age,y),_radius,Vector2.ZERO,true,"component")

	func _evaluate_servings(elapsed: float) -> void:
		for index in range(_count):
			var age := elapsed - index * _interval
			if age < 0: continue
			var moving_age := age - _warning
			var origin: Vector2 = _origins[index]
			if _pattern == "plate_drop":
				if moving_age < 0:
					_emit("rect",Vector2(origin.x,ARENA_SIZE.y * 0.5),0,Vector2(_radius * 2.0 + 2.0,ARENA_SIZE.y),false,"landing_warning")
				else:
					var y := -_radius + moving_age * _speed
					if y <= ARENA_SIZE.y + _radius: _emit("circle",Vector2(origin.x,y),_radius,Vector2.ZERO,true,"plate")
			else:
				var extent := Vector2(float(_serving_parameters.get("width", 20 if _pattern == "rolling_servings" else 80)), float(_serving_parameters.get("height", 8 if _pattern == "rolling_servings" else 28)))
				if moving_age < 0:
					_emit("rect",Vector2(ARENA_SIZE.x * 0.5,origin.y),0,Vector2(ARENA_SIZE.x,extent.y),false,"lane_warning")
				else:
					var x := -extent.x * 0.5 + moving_age * _speed if index % 2 == 0 else ARENA_SIZE.x + extent.x * 0.5 - moving_age * _speed
					if x >= -extent.x * 0.5 and x <= ARENA_SIZE.x + extent.x * 0.5:
						_emit("rect",Vector2(x,origin.y),0,extent,true,"tray" if _pattern == "rolling_servings" else "table")


static func build_hazards(
	pattern_id: String,
	elapsed: float,
	seed: int,
	params: Dictionary
) -> Array[Dictionary]:
	var timeline := Timeline.new()
	timeline.configure(pattern_id,seed,params)
	return timeline.evaluate(elapsed)


static func overlaps_soul(
	hazard: Dictionary,
	soul_position: Vector2,
	soul_radius: float
) -> bool:
	if not bool(hazard.get("damaging", true)):
		return false

	match String(hazard.get("shape", "")):
		"segment":
			return soul_position.distance_to(Geometry2D.get_closest_point_to_segment(soul_position,hazard.center,hazard.end)) <= float(hazard.get("thickness",3)) * 0.5 + soul_radius
		"sector":
			var delta := soul_position - Vector2(hazard.center)
			if delta.length() > float(hazard.radius) + soul_radius: return false
			if delta.length() <= soul_radius: return true
			var margin := soul_radius / maxf(1,delta.length())
			return absf(wrapf(delta.angle() - float(hazard.start_angle) - float(hazard.span) * 0.5,-PI,PI)) <= float(hazard.span) * 0.5 + margin
		"circle":
			var center: Vector2 = hazard.center
			var radius: float = float(hazard.radius)

			return soul_position.distance_to(center) <= radius + soul_radius

		"rect":
			var extent: Vector2 = hazard.size
			var center: Vector2 = hazard.center
			return Rect2(center - extent * 0.5, extent).grow(soul_radius).has_point(soul_position)

		"arc_ring", "orbital_arc":
			var center: Vector2 = hazard.center
			var radius := float(hazard.radius)
			var distance := soul_position.distance_to(center)
			if absf(distance - radius) > float(hazard.thickness) * 0.5 + soul_radius: return false
			var angle := (soul_position - center).angle()
			var margin := soul_radius / maxf(1,radius)
			if hazard.shape == "arc_ring": return absf(wrapf(angle - float(hazard.gap_angle),-PI,PI)) > float(hazard.gap_width) * 0.5 - margin
			return absf(wrapf(angle - float(hazard.start_angle) - float(hazard.span) * 0.5,-PI,PI)) <= float(hazard.span) * 0.5 + margin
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
