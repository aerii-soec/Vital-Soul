class_name BattleNimPatterns
extends RefCounted
## Bounded deterministic hazards using the shared BattleAttackPatterns collision format.
var params: Dictionary = {}
var pattern := ""
var seed_value := 0
var active: Array[Dictionary] = []
var _pool: Array[Dictionary] = []
var _cursor := 0
var _offset := 0.0
var _cutoff := -INF
func configure(id: String, seed: int, p: Dictionary) -> void:
	pattern = id
	seed_value = seed
	params = p.duplicate(true)
	_pool.clear()
	for i in range(320): _pool.append({"shape":"","center":Vector2.ZERO,"end":Vector2.ZERO,"size":Vector2.ZERO,"radius":0.0,"damaging":false,"kind":"","for_peer":0,"thickness":4.0,"gap_width":0.0,"gap_angle":0.0})
func update(p: Dictionary) -> void: params = p.duplicate(true)
func emit(shape: String, center: Vector2, size: Vector2, radius: float, live: bool, kind: String, peer: int = 0, gap: float = 0, angle: float = 0) -> void:
	if _cursor >= _pool.size(): return
	var h: Dictionary = _pool[_cursor]
	_cursor += 1
	h.shape=shape
	h.center=center
	h.end=center
	h.size=size
	h.radius=radius
	h.damaging=live
	h.kind=kind
	h.for_peer=peer
	h.thickness=4.0
	h.gap_width=gap
	h.gap_angle=angle
	active.append(h)
func evaluate(time: float) -> Array[Dictionary]:
	active.clear()
	_cursor = 0
	_cutoff=float(params.get("nim_cancel_before",-INF))
	if time < float(params.get("nim_break_until",0)): return active
	if params.has("segments"):
		for segment in params.segments:
			if time >= float(segment.offset) and time < float(segment.until): draw_pattern(String(segment.pattern),segment.params,time-float(segment.offset),int(segment.seed),float(segment.until)-float(segment.offset),float(segment.offset))
	else: draw_pattern(pattern,params,time,seed_value,float(params.get("active_duration",10)))
	for event in params.get("nim_events",[]): event_hazards(event,time)
	return active
func draw_pattern(id: String, p: Dictionary, t: float, seed: int, duration: float, offset: float = 0.0) -> void:
	_offset=offset
	var interval := maxf(0.05,float(p.get("interval",0.65)))
	var warning := maxf(0.1,float(p.get("warning_time",0.85)))
	var speed := maxf(1,float(p.get("speed",130)))
	var count := clampi(int(p.get("count",16)),1,16)
	var radius := maxf(1,float(p.get("radius",4))) * maxf(0.1,float(p.get("geometry_scale",1)))
	var phase := int(p.get("nim_phase",1))
	if id == BattleNim.PATTERNS[2]:
		for slot in range(4):
			var peer := -(slot+1)
			for record in p.get("nim_roster",[]):
				if int(record.slot) == slot: peer = int(record.peer_id)
			identity(slot,peer,t,seed,p)
		return
	if id == "nim_intervention":
		# Clear all prior spells, then one broad, warned wave with a moving opening.
		var age := t - 3.0
		if age >= 0 and age < 6:
			var r := 8.0 + maxf(0,age-1.6) * 72
			emit("arc_ring",BattleNim.CENTER,Vector2.ZERO,r,age>=1.6,"nim_shockwave",0,1.7,-PI*0.5)
			active.back().thickness = 7.0
		return
	for wave in range(maxi(0,floori((t-warning-3.5)/interval)),mini(count,ceili(t/interval)+1)):
		if wave*interval+_offset<=_cutoff: continue
		var age := t-wave*interval
		if age < 0: continue
		var flight := maxf(0,age-warning)
		var live := age >= warning
		var direction := posmod(seed+wave,4)
		if id in [BattleNim.PATTERNS[0],BattleNim.PATTERNS[1],BattleNim.PATTERNS[4]]:
			var amount := 7 if id == BattleNim.PATTERNS[0] else 9
			var gap := posmod(seed+wave*2,amount-1)
			for shot in range(amount):
				if shot in [gap,gap+1]: continue
				var x := 16.0+shot*256.0/(amount-1)
				var point := Vector2(x,-8+flight*speed) if direction%2==0 else Vector2(-8+flight*speed,12+shot*88.0/(amount-1))
				if direction==2: point.y = 112-point.y
				if direction==3: point.x = 288-point.x
				if Rect2(-12,-12,312,136).has_point(point): emit("circle",point,Vector2.ZERO,radius,live,"nim_crescent")
		if id == BattleNim.PATTERNS[1]:
			if wave%2==0:
				var r := 16+flight*75
				if r<175: emit("arc_ring",BattleNim.CENTER,Vector2.ZERO,r,live,"nim_moon",0,1.7,(seed%6)*0.6+wave*0.7+(flight*0.45 if wave%4==0 else -flight*0.45))
		if id == BattleNim.PATTERNS[4] and t+_offset>=float(params.get("nim_pull_broken_until",0)) and t < duration-0.8:
			if wave%2==0:
				var r := 15+flight*78
				if r<180: emit("arc_ring",BattleNim.CENTER,Vector2.ZERO,r,live,"nim_moon",0,1.8,wave*1.3+seed%4)
		if id == BattleNim.PATTERNS[3] and phase>=3 and wave%3==0:
			var r := 10+flight*65
			if r<180: emit("arc_ring",BattleNim.CENTER,Vector2.ZERO,r,live,"nim_moon",0,2.0,wave*0.6)
		if id == BattleNim.PATTERNS[5]:
			var slot := wave%4
			var origin := Vector2(40 if slot%2==0 else 248,20 if slot<2 else 92).lerp(BattleNim.CENTER,smoothstep(0,duration,wave*interval)*0.65)
			var toward := origin.direction_to(BattleNim.CENTER)
			match slot:
				0:
					if age<=warning+0.28:
						emit("segment",origin,Vector2.ZERO,0,live,"nim_will")
						active.back()["end"]=origin+toward*220
						active.back().thickness=6.0
				1:
					var r:=12+flight*speed*0.6
					if r<200: emit("arc_ring",origin,Vector2.ZERO,r,live,"nim_heart",0,1.8,wave*0.7)
				2:
					for shot in range(3):
						var point:=origin+toward.rotated((shot-1)*0.55)*flight*speed
						if Rect2(-8,-8,304,128).has_point(point): emit("circle",point,Vector2.ZERO,5,live,"nim_mind")
				3:
					for ray in range(8):
						if ray in [wave%8,(wave+1)%8]: continue
						var point:=origin+Vector2.from_angle(ray*TAU/8+wave*0.4)*flight*speed
						if Rect2(-8,-8,304,128).has_point(point): emit("circle",point,Vector2.ZERO,4,live,"nim_spark")
	if id == BattleNim.PATTERNS[1]:
		for slot in range(4):
			var a := slot*TAU/4+t*0.9
			var r := 28.0+maxf(0,t-4)*19
			var point := BattleNim.CENTER+Vector2(cos(a)*r,sin(a)*r*0.7)
			if Rect2(0,0,288,112).has_point(point): emit("circle",point,Vector2.ZERO,6,t>1.2,"nim_orbit")
	if id == BattleNim.PATTERNS[4] and t >= duration-0.8:
		emit("arc_ring",BattleNim.CENTER,Vector2.ZERO,20+(t-duration+0.8)*140,false,"nim_released",0,0.0,0.0)
	if id == BattleNim.PATTERNS[4] and t+_offset>=float(params.get("nim_pull_broken_until",0)) and t < duration-0.8:
		emit("circle",BattleNim.CENTER,Vector2.ZERO,16+minf(10,t),t>1.2,"nim_core")
func identity(slot: int, peer: int, t: float, seed: int, p: Dictionary) -> void:
	if peer in params.get("nim_downed",[]): return
	var interval := maxf(0.05,float(p.get("interval",0.72)))
	var warning := maxf(0.1,float(p.get("warning_time",0.9)))
	var speed := maxf(1,float(p.get("speed",145)))
	var count := clampi(int(p.get("count",16)),1,16)
	for wave in range(maxi(0,floori((t-warning-2.5)/interval)),mini(count,ceili(t/interval)+1)):
		if wave*interval+_offset<=_cutoff: continue
		var age := t-wave*interval
		if age<0: continue
		var flight := maxf(0,age-warning)
		var live := age>=warning and peer>0
		var safe := posmod(wave+seed,5)
		match slot:
			0:
				if age > warning+0.22: continue
				for lane in range(5):
					if lane==safe: continue
					emit("rect",Vector2(28+lane*58+sin(wave*1.7+seed)*18,56),Vector2(18,112),0,live,"nim_will",peer)
			1:
				var r := 10+flight*speed*0.55
				if r<175: emit("arc_ring",BattleNim.CENTER,Vector2.ZERO,r,live,"nim_heart",peer,1.7,wave*1.1)
			2:
				for lane in range(4):
					var point := Vector2(-8+flight*speed,18+lane*26+sin(flight*3+wave)*10)
					if wave%2: point.x=288-point.x
					if Rect2(-8,-8,304,128).has_point(point): emit("circle",point,Vector2.ZERO,5,live,"nim_mind",peer)
			3:
				for ray in range(8):
					if ray in [safe,(safe+1)%8]: continue
					var a := ray*TAU/8+wave*0.35
					var point := BattleNim.CENTER+Vector2.from_angle(a)*flight*speed
					if Rect2(-8,-8,304,128).has_point(point): emit("circle",point,Vector2.ZERO,4,live,"nim_spark",peer)
func event_hazards(e: Dictionary, time: float) -> void:
	var age := time-float(e.at)
	if age<0 or time>=float(e.until): return
	var live := age>=float(e.warning)
	match String(e.kind):
		"nim_thread":
			emit("segment",e.a,Vector2.ZERO,0,live,"nim_thread")
			active.back()["end"]=e.b
			active.back().thickness=5.0
		"nim_overlap": emit("circle",e.center,Vector2.ZERO,17,live,"nim_overlap")
		"nim_echo":
			var path: Array = e.points
			var playback := maxf(0,age-float(e.warning))
			var step:=float(e.get("step",0.25))
			var index := mini(path.size()-2,floori(playback/step))
			var point: Vector2 = Vector2(path[index]).lerp(path[index+1],clampf(fmod(playback,step)/step,0,1))
			if playback > (path.size()-1)*step: point = Vector2(path.back()).lerp(BattleNim.CENTER,clampf((playback-(path.size()-1)*step)/1.2,0,1))
			emit("circle",point,Vector2.ZERO,8,live,"nim_echo")
			for j in range(maxi(0,index-2),index+1):
				emit("segment",path[j],Vector2.ZERO,0,live,"nim_echo")
				active.back()["end"] = path[j+1]
