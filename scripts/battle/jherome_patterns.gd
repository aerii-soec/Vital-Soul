class_name BattleJheromePatterns
extends RefCounted
## Seeded analytic page/ink records. Personal modes are handled by BattlePersonalArenas.
const STROKES := [Vector2.RIGHT,Vector2.DOWN,Vector2(0.70710678,0.70710678),Vector2(0.70710678,-0.70710678)]
var params: Dictionary = {}
var geometry: Dictionary = {}
var records: Array[Dictionary] = []
var active: Array[Dictionary] = []
var _pool: Array[Dictionary] = []
var _cursor := 0
func configure(pattern: String, seed_value: int, source: Dictionary) -> void:
	params = source.duplicate(true)
	params["pattern"] = pattern
	records.clear()
	_pool.clear()
	for _i in range(128): _pool.append({"shape":"circle","center":Vector2.ZERO,"end":Vector2.ZERO,"radius":4.0,"size":Vector2.ZERO,"damaging":false,"kind":"","for_peer":0,"thickness":3.0,"gap_angle":0.0,"gap_width":1.45})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(clampi(int(params.get("count",16)),1,32)):
		records.append({"index":i,"uv":Vector2(rng.randf_range(0.15,0.85),rng.randf_range(0.2,0.8)),"angle":rng.randf_range(-PI,PI),"at":float(params.get("start_delay",0.4)) + i * maxf(0.42,float(params.get("interval",0.85)))})
func update(source: Dictionary) -> void:
	if source.has("targets"): params["targets"] = source.targets
func emit(shape: String, center: Vector2, radius: float, size: Vector2, damaging: bool, kind: String, end: Vector2 = Vector2.ZERO) -> Dictionary:
	if _cursor >= _pool.size(): return {}
	var h: Dictionary = _pool[_cursor]
	_cursor += 1
	h.shape = shape
	h.center = center
	h.radius = radius
	h.size = size
	h.damaging = damaging
	h.kind = kind
	h.end = end
	h.thickness = float(params.get("thickness",3)) * float(params.get("geometry_scale",1))
	active.append(h)
	return h
func evaluate(elapsed: float) -> Array[Dictionary]:
	active.clear()
	_cursor = 0
	if geometry.is_empty(): geometry = BattleArenaMorph.sample([],0)
	var pattern := String(params.pattern)
	if pattern == "creator_trials" or pattern == "echoes_of_the_written": return active
	var warning := maxf(0.65,float(params.get("warning_time",0.9)))
	var speed := float(params.get("speed",220))
	var radius := float(params.get("radius",4)) * float(params.get("geometry_scale",1))
	var bounds: Rect2 = geometry.bounds
	var center := bounds.get_center()
	for r in records:
		var age := elapsed - float(r.at)
		if age < 0: continue
		var moving := maxf(0,age - warning)
		var point := BattleArenaMorph.local_point(r.uv,geometry,18)
		var index := int(r.index)
		match pattern:
			"creator_racetrack":
				if age > warning + 1.7: continue
				# Forward lane fans with a broad moving gap, never a solid page wall.
				for lane in range(5):
					if lane == index % 5 or lane == (index + 1) % 5 or (params.get("mercy",false) and lane == (index + 2) % 5): continue
					var y := 12.0 + lane * 22.0
					emit("circle",Vector2(320 - moving * speed,y),radius,Vector2.ZERO,age >= warning,"track_ink")
			"inkstroke_barrage":
				if age > warning + 0.35: continue
				var direction: Vector2 = STROKES[index % 4]
				for stroke in range(clampi(int(params.get("volley",1)),1,3)):
					var displaced := point + direction.orthogonal() * (stroke - (int(params.get("volley",1)) - 1) * 0.5) * 28.0
					if params.get("mercy",false) and index % 3 == 0 and age >= warning - 0.35:
						var half_gap := maxf(24,float(params.get("erased_gap",56)) * 0.5)
						emit("segment",displaced - direction * 240,0,Vector2.ZERO,age >= warning,"ink_slash",displaced - direction * half_gap)
						emit("segment",displaced + direction * half_gap,0,Vector2.ZERO,age >= warning,"ink_slash",displaced + direction * 240)
						emit("segment",displaced - direction * half_gap,0,Vector2.ZERO,false,"mercy_opening",displaced + direction * half_gap)
					else: emit("segment",displaced - direction * 240,0,Vector2.ZERO,age >= warning,"ink_slash",displaced + direction * 240)
			"unfinished_manuscript":
				if age > warning + 2.8: continue
				var from := Vector2(bounds.position.x if index % 2 == 0 else bounds.end.x,point.y)
				if params.get("mercy",false) and index % 3 == 1:
					emit("circle",from,8,Vector2.ZERO,false,"book_erased" if age >= warning - 0.35 else "book")
					continue
				emit("circle",from,8,Vector2.ZERO,false,"book_closing" if moving > 1.7 and moving < 2.1 else "book")
				var direction := from.direction_to(center).rotated(sin(moving * 2 + float(r.angle)) * 0.35)
				var page := from + direction * moving * speed * 0.65
				var split_time := clampf(float(params.get("page_split_time",0.8)),0.3,0.8)
				var fragments := clampi(int(params.get("page_fragments",5)),3,7)
				var spread := 0.55 if params.get("mercy",false) else 0.30
				var burst_time := clampf(float(params.get("book_burst_time",2.1)),1.2,2.1)
				if moving < split_time: emit("circle",page,radius * 1.6,Vector2.ZERO,age >= warning,"page_split" if moving > 0.6 else "page")
				else:
					var split := from + direction * split_time * speed * 0.65
					for piece in range(fragments): emit("circle",split + direction.rotated((piece - (fragments - 1) * 0.5) * spread) * (moving - split_time) * speed,radius,Vector2.ZERO,true,"page_fragment")
				if moving >= burst_time:
					for piece in range(clampi(int(params.get("book_pieces",4)),2,4)): emit("circle",from + Vector2.from_angle(float(r.angle) + piece * TAU / float(params.get("book_pieces",4))) * (moving - burst_time) * speed,radius,Vector2.ZERO,true,"book_burst")
			"corrupted_paragraph":
				var paragraph_warning := warning + (float(params.get("paragraph_delay",0)) if index % 3 == 1 else 0.0)
				if age > paragraph_warning + 0.45: continue
				var columns := clampi(int(params.get("paragraph_columns",4)),2 if params.get("mercy",false) else 4,5)
				var cell := bounds.size / Vector2(columns,2)
				var safe := columns - 1 - absi(columns - 1 - index % ((columns - 1) * 2))
				for column in range(columns):
					if column == safe: continue
					for row in range(2): emit("rect",bounds.position + Vector2((column + 0.5) * cell.x,(row + 0.5) * cell.y),0,cell - Vector2(10,10),age >= paragraph_warning,"paragraph")
			"authors_decree":
				# STILL and MOVE have no contradictory ambient aimed fire.
				if BattleJherome.decree(params,elapsed).name != "REVERSE" or age > warning + 2.0: continue
				var reverse_speed := speed * float(params.get("reverse_speed_scale",0.85))
				var reverse_at := 0.65 + float(params.get("reverse_pause",0.4))
				var travel := moving if moving < 0.65 else 0.65 if moving < reverse_at else maxf(0,0.65 - (moving - reverse_at))
				for shot in range(clampi(int(params.get("volley",1)),1,3)):
					var y := bounds.position.y + fposmod(point.y - bounds.position.y + shot * bounds.size.y / 3.0,bounds.size.y)
					emit("circle",Vector2(bounds.end.x - travel * reverse_speed,y),radius,Vector2.ZERO,age >= warning,"reverse_freeze" if moving >= 0.65 and moving < reverse_at else "reverse_ink")
			"redacted_reality":
				if age > warning + 2.0: continue
				var y := bounds.position.y + fposmod(point.y + moving * speed * 0.2,bounds.size.y)
				for shot in range(clampi(int(params.get("volley",1)),1,3)):
					var x := bounds.position.x + fposmod(point.x - bounds.position.x + shot * bounds.size.x / 3.0,bounds.size.x)
					emit("circle",Vector2(x,y),radius,Vector2.ZERO,age >= warning,"redaction_ink")
			"the_final_sentence":
				if elapsed >= float(params.get("sentence_golden_at",25)): continue
				if age > warning + 2.6: continue
				if age < warning: emit("rect",Vector2(point.x,bounds.end.y - 5),0,Vector2(36 if params.get("mercy",false) else 24,8),false,"landing")
				var drop := minf(bounds.size.y,moving * speed * 0.8)
				emit("rect",Vector2(point.x,bounds.position.y + drop),0,Vector2(17,23),age >= warning and drop < bounds.size.y,"glyph")
				if drop >= bounds.size.y:
					var burst_age := moving - bounds.size.y / (speed * 0.8)
					var h := emit("arc_ring",Vector2(point.x,bounds.end.y - 8),maxf(5,burst_age * speed * (0.35 if params.get("mercy",false) else 0.55)),Vector2.ZERO,true,"glyph_wave")
					if not h.is_empty():
						h.gap_angle = -PI * 0.5
						if params.get("mercy",false): h.gap_width = 2.0
				if ((index % 4 == 1 if params.get("mercy",false) else index % 2 == 1) or params.get("sentence_strokes",false)) and moving > 0.2 and moving < 1.2: emit("segment",point - Vector2(180,80),0,Vector2.ZERO,moving >= 0.9,"word_break",point + Vector2(180,80))
	# Fixed paths: each targeted shot retains the locked endpoint after firing.
	for i in range(mini(params.get("target_times",[]).size(),params.get("targets",[]).size())):
		var age := elapsed - float(params.target_times[i])
		var target: Vector2 = params.targets[i]
		if age < 0 or age > warning + 1.8 or target.x < -100: continue
		var origin := Vector2(320,16 + (i % 3) * 40)
		var fan := clampi(int(params.get("aim_fan",1)),1,3)
		for shot in range(fan):
			var direction := origin.direction_to(target).rotated((shot - (fan - 1) * 0.5) * 0.16)
			if age < warning: emit("segment",origin,0,Vector2.ZERO,false,"aim",origin + direction * origin.distance_to(target))
			else: emit("circle",origin + direction * (age - warning) * speed,radius,Vector2.ZERO,true,"aimed_ink")
	if pattern == "the_final_sentence" and elapsed >= float(params.get("sentence_golden_at",25)):
		# Earlier letters/slashes are gone before the golden period.
		active.clear()
		_cursor = 0
		var age := elapsed - float(params.get("sentence_golden_at",25))
		var descent := maxf(1,float(params.get("golden_descent",4)))
		var point := center + Vector2(0,-60 + minf(60,age * 60 / descent))
		emit("circle",point,16 if params.get("mercy",false) else 12,Vector2.ZERO,false,"golden_period")
		var period_delay := float(params.get("period_delay",4.8))
		if age >= period_delay:
			for wave in range(clampi(int(params.get("period_waves",3)),1,3)):
				var wave_age := age - period_delay - wave * 0.85
				if wave_age < 0: continue
				var travel := wave_age * float(params.get("period_speed",90))
				if params.get("mercy",false): travel = minf(0.45,wave_age) * float(params.get("period_speed",65)) + maxf(0,wave_age - 0.45) * 40
				var h := emit("arc_ring",center,travel,Vector2.ZERO,true,"period_wave")
				if not h.is_empty():
					h.gap_angle = -PI * 0.5 + wave * 0.18
					h.gap_width = float(params.get("period_gap",1.0)) + (0.4 if params.get("mercy",false) and wave_age >= 0.45 else 0.0)
	return active
