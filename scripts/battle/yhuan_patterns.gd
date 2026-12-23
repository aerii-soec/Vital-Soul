class_name BattleYhuanPatterns
extends RefCounted
## Fixed records and analytic motion: identical hit geometry on host and renderer.
var params: Dictionary = {}
var geometry: Dictionary = {}
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var _pool: Array[Dictionary] = []
var _cursor := 0
static func prepare(pattern: String, source: Dictionary, duration: float) -> Dictionary:
	var p := source.duplicate(true)
	p["target_times"] = []
	var at := float(p.get("start_delay",0.8))
	while at + float(p.get("warning_time",0.9)) + 0.4 < duration and p.target_times.size() < 12:
		p.target_times.append(at)
		if p.get("ending",false): break
		at += maxf(1.6,float(p.get("aim_interval",2.2)))
	p["targets"] = []
	for _time in p.target_times: p.targets.append(Vector2(-999,-999))
	p["pattern"] = pattern
	return p
func configure(pattern: String, seed_value: int, source: Dictionary) -> void:
	params = source.duplicate(true)
	records.clear()
	_pool.clear()
	for _i in range(64): _pool.append({"shape":"circle","center":Vector2.ZERO,"radius":4.0,"size":Vector2.ZERO,"damaging":false,"kind":"","for_peer":0,"end":Vector2.ZERO,"thickness":3.0,"gap_angle":0.0,"gap_width":1.3})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := clampi(int(params.get("count",12)),1,24)
	if params.get("ending",false): count = 0
	for i in range(count):
		var uv := Vector2(rng.randf_range(0.12,0.88),rng.randf_range(0.18,0.82))
		var at := float(params.get("start_delay",0.8)) + i * maxf(0.36,float(params.get("interval",0.8)))
		var angle := rng.randf_range(-PI,PI)
		var snapped := float(params.get("tension",35)) < 25 and i % 3 == 1
		records.append({"uv":uv,"at":at,"angle":angle,"index":i,"snapped":snapped,"pattern":pattern})
func update(source: Dictionary) -> void:
	if source.has("targets"): params["targets"] = source.targets
	for key in ["tension","suppressed_until","hand_suppressed"]:
		if source.has(key): params[key] = source[key]
func emit(shape: String, center: Vector2, radius: float, damaging: bool, kind: String, end: Vector2 = Vector2.ZERO) -> Dictionary:
	if _cursor >= _pool.size(): return {}
	var h: Dictionary = _pool[_cursor]
	_cursor += 1
	h.shape = shape
	h.center = center
	h.radius = radius * maxf(0.25,float(params.get("radius",4.0)) / 4.0)
	h.damaging = damaging
	h.kind = kind
	h.end = end
	h.thickness = 3.0
	active.append(h)
	return h
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	_cursor = 0
	if geometry.is_empty(): geometry = BattleArenaMorph.sample([],0)
	var warning := maxf(0.8,float(params.get("warning_time",0.9)))
	var speed := float(params.get("speed",155))
	var scale_factor := float(params.get("geometry_scale",1))
	var bounds: Rect2 = geometry.bounds
	var tension := float(params.get("tension",35))
	for r in records:
		var age := elapsed - float(r.at)
		if r.pattern == "desperate_grasp" and (params.get("hand_suppressed",false) or elapsed < float(params.get("suppressed_until",0))): continue
		if age < 0 or age > warning + 3.0: continue
		var moving := maxf(0,age - warning)
		var point := BattleArenaMorph.local_point(r.uv,geometry,12)
		var damaging: bool = age >= warning and not bool(r.snapped)
		match String(r.pattern):
			"puppets_lament":
				if moving > 0.38: continue
				if int(params.get("string_columns",0)) > 0:
					_string_grid(bounds,int(r.index),damaging)
					continue
				var direction := Vector2.from_angle(float(r.angle))
				emit("segment",point - direction * 230,0,damaging,"snapped_string" if r.snapped else "string_cut",point + direction * 230)
			"porcelain_tears":
				var fall := bounds.position.y + moving * minf(95,speed * 0.5)
				if fall <= bounds.end.y: emit("circle",Vector2(point.x,fall),4.0 * scale_factor,damaging,"tear")
				else:
					var burst := moving - bounds.size.y / minf(95,speed * 0.5)
					for piece in range(4):
						var velocity := Vector2.from_angle(PI + piece * PI / 3 + float(r.angle) * 0.1) * speed * 0.65
						if burst < 1.2: emit("circle",Vector2(point.x,bounds.end.y - 4) + velocity * burst,3.0 * scale_factor,true,"porcelain")
					if tension >= 75 and burst >= 0.45 and burst < 1.2:
						emit("circle",Vector2(point.x,bounds.end.y - 4) + Vector2.UP.rotated(0.4) * speed * (burst - 0.45),3.0,true,"porcelain_echo")
			"desperate_grasp":
				if moving > 1.7: continue
				var left := int(r.index) % 2 == 0
				var start := Vector2(bounds.position.x if left else bounds.end.x,point.y)
				var tip := start + Vector2(1 if left else -1,0) * minf(bounds.size.x * 0.6,moving * speed)
				emit("circle",tip,7.0,damaging,"puppet_grasp")
			"forgotten_audience":
				for echo in range(2 if tension < 50 else 3):
					var echo_age := age - echo * (0.8 if tension < 50 else 0.5)
					if echo_age < 0 or echo_age > warning + 0.45: continue
					var echo_point := BattleArenaMorph.clamp_point(point + Vector2((echo - 1) * 25,echo * 8),geometry,9)
					emit("circle",echo_point,9.0,echo_age >= warning,"shadow_echo")
			"empty_stage":
				if moving > 1.8: continue
				var spot := BattleArenaMorph.local_point(Vector2(0.3 if int(r.index) % 2 == 0 else 0.7,0.5),geometry,18)
				if age < warning + 0.15: emit("spotlight",spot,30.0,false,"spotlight")
				var h := emit("arc_ring",spot,25 + moving * speed * 0.6,damaging,"spotlight_wave")
				if not h.is_empty():
					h.gap_angle = spot.direction_to(bounds.get_center()).angle()
					h.gap_width = 1.65 if tension < 25 else 1.25
			"broken_music_box":
				# A repeated or skipped beat is authored in the visible record, never audio-only.
				if int(r.index) % 4 == 2: continue
				var repeated := int(r.index) % 4 == 1
				for gear in range(2 if repeated else 1):
					var gear_age := moving - gear * 0.22
					if gear_age < 0 or gear_age > 2.4: continue
					emit("circle",bounds.get_center() + Vector2.from_angle(float(r.angle) + gear_age * speed / 65) * Vector2(bounds.size.x * 0.36,bounds.size.y * 0.35),5.0 * scale_factor,damaging,"gear_repeat" if repeated else "gear")
	# Reliable host-locked marks keep every pattern from having a permanent camping spot.
	for i in range(mini(params.get("target_times",[]).size(),params.get("targets",[]).size())):
		var point: Vector2 = params.targets[i]
		var age := elapsed - float(params.target_times[i])
		if point.x < -100 or age < 0: continue
		if params.get("ending",false):
			var descent := maxf(1,float(params.get("speed",45)))
			if age > warning + bounds.size.y / descent + 0.25: continue
			var end_y := bounds.end.y if age < warning else minf(bounds.end.y,bounds.position.y + (age - warning) * descent)
			if int(params.get("string_columns",0)) > 0:
				var columns := clampi(int(params.string_columns),1,10)
				var gap := clampf(float(params.get("string_gap",32)),28,48)
				var gap_x := clampf(point.x + (24.0 if i % 2 == 0 else -24.0),bounds.position.x + gap,bounds.end.x - gap)
				for column in range(columns + 1):
					var x := bounds.position.x + bounds.size.x * column / columns
					if absf(x - gap_x) < gap * 0.5: continue
					emit("segment",Vector2(x,bounds.position.y),0,age >= warning,"last_string",Vector2(x,end_y))
			else:
				emit("segment",Vector2(point.x,bounds.position.y),0,age >= warning,"last_string",Vector2(point.x,end_y))
		elif params.get("heartbreak",false):
			if age > warning + 2: continue
			var h := emit("arc_ring",bounds.get_center(),maxf(8,(age - warning) * speed * 0.65),age >= warning,"heartbreak")
			if not h.is_empty(): h.gap_angle = 0.0; h.gap_width = 1.4
		elif String(params.get("pattern","")) == "desperate_grasp":
			if age > warning + 1.5 or elapsed < float(params.get("suppressed_until",0)): continue
			var wall := Vector2(bounds.position.x if i % 2 == 0 else bounds.end.x,point.y)
			var hand := wall.move_toward(point,maxf(0,age - warning) * speed)
			if age < warning: emit("segment",wall,0,false,"grasp_warning",point)
			emit("circle",hand,7.0,age >= warning,"puppet_grasp")
		elif String(params.get("pattern","")) == "forgotten_audience":
			for echo in range(2 if tension < 50 else 3):
				var echo_age := age - echo * (0.8 if tension < 50 else 0.5)
				if echo_age >= 0 and echo_age < warning + 0.3: emit("circle",point,8.0,echo_age >= warning,"shadow_echo")
		elif age < warning + 0.35:
			emit("circle",point,7.0 if tension < 25 else 9.0,age >= warning,"puppet_target")
	return active

func _string_grid(bounds: Rect2, wave: int, damaging: bool) -> void:
	# Seeded, gradual movement keeps openings reachable and identical for host/client.
	# Omit entire lines through the refuge, leaving a clear rectangular dodge gap.
	var columns := clampi(int(params.get("string_columns",10)),1,10)
	var rows := clampi(int(params.get("string_rows",6)),1,6)
	var gap := clampf(float(params.get("string_gap",32)),28,48)
	var phase_offset := float(records[0].angle) if not records.is_empty() else 0.0
	var refuge := bounds.position + bounds.size * Vector2(0.5 + sin(phase_offset + wave * 0.55) * 0.22,0.5 + cos(phase_offset + wave * 0.55) * 0.20)
	for column in range(columns + 1):
		var x := bounds.position.x + bounds.size.x * column / columns
		if absf(x - refuge.x) < gap * 0.5: continue
		emit("segment",Vector2(x,bounds.position.y),0,damaging,"string_cut",Vector2(x,bounds.end.y))
	for row in range(rows + 1):
		var y := bounds.position.y + bounds.size.y * row / rows
		if absf(y - refuge.y) < gap * 0.5: continue
		emit("segment",Vector2(bounds.position.x,y),0,damaging,"string_cut",Vector2(bounds.end.x,y))
