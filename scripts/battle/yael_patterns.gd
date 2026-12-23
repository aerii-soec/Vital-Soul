class_name BattleYaelPatterns
extends RefCounted
## Bounded analytic records, shared by host hit detection and client rendering.
var params: Dictionary = {}
var geometry: Dictionary = {}
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var _star_pool: Array[Dictionary] = []
var _star_cursor := 0
var _frozen: Array[Dictionary] = []
static func prepare(pattern: String, source: Dictionary, duration: float) -> Dictionary:
	var p := source.duplicate(true)
	if not p.has("target_times"):
		p["target_times"] = []
		if not p.get("ending",false):
			var at := float(p.get("start_delay",1.4)) + 0.4
			while at + 1.25 < duration and p.target_times.size() < 16:
				p.target_times.append(at)
				at += maxf(0.65,float(p.get("aim_interval",2.1)))
	p["targets"] = []
	for _at in p.target_times: p.targets.append(Vector2(-999,-999))
	p["pattern"] = pattern
	return p
func configure(pattern: String, seed_value: int, source: Dictionary) -> void:
	params = source.duplicate(true)
	records.clear()
	_frozen.clear()
	for hazard in params.get("frozen_hazards",[]):
		if _frozen.size() >= 96: break
		var copy: Dictionary = hazard.duplicate(true)
		copy["frozen_origin"] = copy.center
		copy["was_damaging"] = copy.get("damaging",false)
		copy["kind"] = "frozen_dream"
		_frozen.append(copy)
	_star_pool.clear()
	for _index in range(96): _star_pool.append({"shape":"circle","center":Vector2.ZERO,"radius":4.0,"size":Vector2.ZERO,"damaging":true,"kind":"dream_star","for_peer":0})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := clampi(int(params.get("count",8)),1,32)
	var start := float(params.get("start_delay",1.4))
	var interval := maxf(0.18,float(params.get("interval",0.9)))
	var warning := maxf(0.6,float(params.get("warning_time",0.9)))
	if params.get("ending",false):
		add("shockwave",Vector2(0.5,0.5),start,warning,2.5,rng.randf_range(-PI,PI))
		return
	for index in range(count):
		var at := start + index * interval
		var uv := Vector2(rng.randf_range(0.17,0.83),rng.randf_range(0.25,0.75))
		var phase := rng.randf_range(-PI,PI)
		match pattern:
			"lazy_orbit":
				add("moon",uv,at,warning,3.2,phase)
				if float(params.get("awakening",0)) >= 50: add("moon",Vector2(1 - uv.x,1 - uv.y),at + 0.35,warning,2.8,phase + PI)
			"gravity_nap":
				add("inward_star",Vector2(0.5,0.5),at,warning,2.8,phase)
				add("inward_star",Vector2(0.5,0.5),at + 0.18,warning,2.8,phase + PI)
			"cant_be_bothered":
				for pair in range(clampi(int(params.get("portal_pairs",1)),1,2)):
					add("portal_star",Vector2(0.12 + pair * 0.76,0.23 + (index % 3) * 0.27),at + pair * 0.4,warning,2.5,phase)
					records[-1]["pair"] = pair
					records[-1]["link_id"] = index * 2 + pair + 1
					records[-1]["exit_uv"] = Vector2(0.28 + (index % 3) * 0.22,0.15 if pair == 0 else 0.85)
					records[-1]["aim_uv"] = Vector2(rng.randf_range(0.18,0.82),0.78 if pair == 0 else 0.22)
					records[-1]["portal_record"] = {"shape":"portal","center":Vector2.ZERO,"exit":Vector2.ZERO,"pair":index * 2 + pair,"radius":8.0,"size":Vector2.ZERO,"damaging":false,"kind":"portal_pair","for_peer":0}
			"snooze_button":
				add("moon",Vector2(0.25 + (index % 3) * 0.25,0.5),at,warning,2.8,phase)
				if float(params.get("awakening",0)) >= 50: add("moon",Vector2(0.75 - (index % 3) * 0.25,0.5),at + 0.35,warning,2.8,phase + PI)
			"dream_drizzle":
				for layer in range(clampi(int(params.get("dream_layers",1)),1,2)):
					add("dream",Vector2(uv.x,0.08 if (index + layer) % 2 == 0 else 0.92),at + layer * 0.35,warning,3.2,phase)
					records[-1]["harmless"] = index % 3 == 0
			"accidental_apocalypse":
				add("meteor",uv,at,warning,1.25,phase)
				if params.get("meteor_echo",false): add("meteor",Vector2(1 - uv.x,1 - uv.y),at + 0.55,warning,1.25,phase + PI)
	# Host-lock a small marker at each participant's position, including campers.
	for index in range(params.get("target_times",[]).size()):
		add("dream_mark",Vector2(0.5,0.5),float(params.target_times[index]),float(params.get("aim_warning",0.85)),0.35,0)
		records[-1]["target_index"] = index
func add(kind: String, uv: Vector2, at: float, warning: float, hold: float, angle: float) -> void:
	if records.size() >= 80: return
	records.append({"kind":kind,"uv":uv,"at":at,"warning":warning,"hold":hold,"angle":angle,"harmless":false,"shape":"circle","center":Vector2.ZERO,"size":Vector2.ZERO,"radius":5.0,"damaging":false,"for_peer":0})
func update(source: Dictionary) -> void:
	if source.has("targets"): params["targets"] = source.targets
func emit_star(center: Vector2, damaging: bool, radius: float, kind: String) -> void:
	if active.size() >= 96 or _star_cursor >= _star_pool.size(): return
	var star: Dictionary = _star_pool[_star_cursor]
	_star_cursor += 1
	star.center = center
	star.radius = radius
	star.damaging = damaging
	star.kind = kind
	active.append(star)
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	_star_cursor = 0
	if geometry.is_empty(): geometry = BattleArenaMorph.sample([],0)
	var speed := float(params.get("speed",100))
	var scale_factor := float(params.get("geometry_scale",1))
	var center: Vector2 = geometry.bounds.get_center()
	if elapsed < 2.7:
		var direction: Vector2 = {"DOWN":Vector2.DOWN,"UP":Vector2.UP,"LEFT":Vector2.LEFT,"RIGHT":Vector2.RIGHT}.get(String(params.get("gravity_mode","DOWN")),Vector2.DOWN)
		for frozen in _frozen:
			frozen.center = Vector2(frozen.frozen_origin) + direction * maxf(0,elapsed - 1.6) * 45
			frozen.damaging = elapsed >= 1.6 and bool(frozen.was_damaging)
			active.append(frozen)
	for r in records:
		if active.size() >= 95: break
		var age := elapsed - float(r.at)
		if age < 0 or age > float(r.warning) + float(r.hold): continue
		var live := age >= float(r.warning)
		var moving := maxf(0,age - float(r.warning))
		var point := BattleArenaMorph.local_point(r.uv,geometry,16)
		r.shape = "circle"
		r.center = point
		r.radius = float(params.get("radius",5)) * scale_factor
		r.damaging = live and not bool(r.harmless)
		match String(r.kind):
			"moon":
				var orbit := float(params.get("orbit_radius",34)) + sin(moving * 1.8 + float(r.angle)) * 10
				# Reversal is periodic and seeded, never sampled per frame.
				var angle := float(r.angle) + sin(moving * 0.8) * speed / 32
				r.center = point + Vector2.from_angle(angle) * orbit
			"inward_star":
				var distance := maxf(10,95 - moving * speed * 0.3)
				r.center = center + Vector2.from_angle(float(r.angle) + moving * 1.8) * distance
			"portal_star":
				var exit: Vector2 = BattleArenaMorph.local_point(r.exit_uv,geometry,12)
				var direction := exit.direction_to(BattleArenaMorph.local_point(r.aim_uv,geometry,12))
				# Unique paired numbers remain visible for the full transit.
				var portal: Dictionary = r.portal_record
				portal.center = point
				portal.exit = exit
				portal["exit_direction"] = direction
				active.append(portal)
				if moving < 0.6:
					r.center = point + Vector2(-1 if int(r.pair) == 0 else 1,0) * (0.6 - moving) * speed
				elif moving < 0.8: continue
				else: r.center = exit + direction * (moving - 0.8) * speed
			"dream":
				var fall_direction := 1.0 if float(r.uv.y) < 0.5 else -1.0
				r.center = point + Vector2(sin(moving * 1.7 + float(r.angle)) * 11,moving * speed * 0.16 * fall_direction)
				r.radius = 9.0
				r.damaging = false
				var burst := maxf(0.75,float(params.get("dream_burst_delay",0.95)))
				var star_count := clampi(int(params.get("dream_star_count",6)),4,6)
				if moving >= burst and not bool(r.harmless):
					for star in range(star_count):
						var star_point: Vector2 = r.center + Vector2.from_angle(float(r.angle) + star * TAU / star_count) * (moving - burst) * speed * 0.65
						if params.get("collapse",false): star_point = star_point.lerp(center,clampf((moving - burst) / 1.5,0,0.85))
						emit_star(star_point,true,4 * scale_factor,"dream_star")
					continue
			"meteor":
				r.radius = 16 * scale_factor
				if live:
					r.shape = "arc_ring"
					r.radius = 9 + moving * speed * 0.6
					r.thickness = 5.0 * scale_factor
					r.gap_angle = float(r.angle)
					r.gap_width = 1.5
			"dream_mark":
				var index := int(r.target_index)
				var targets: Array = params.get("targets",[])
				if index >= targets.size() or Vector2(targets[index]).x < -100: continue
				r.center = BattleArenaMorph.clamp_point(targets[index],geometry,14)
				r.radius = float(params.get("aim_radius",12)) * scale_factor
			"shockwave":
				r.shape = "arc_ring"
				r.center = center
				r.radius = 8 + moving * speed
				r.thickness = 7.0
				r.gap_angle = float(r.angle)
				r.gap_width = 1.5 if float(params.get("awakening",0)) < 50 else 1.15
				r.damaging = live
		# All final debris converges before the isolated shockwave clip.
		if bool(params.get("collapse",false)) and live and r.kind != "shockwave": r.center = Vector2(r.center).lerp(center,clampf(moving / float(r.hold),0,1) * 0.8)
		active.append(r)
		if active.size() >= 96: break
	return active
