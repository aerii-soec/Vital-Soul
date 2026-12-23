class_name BattleVitalPatterns
extends RefCounted
## Pure seeded geometry. The shared timeline owns this bounded scratch pool.
const CENTER := Vector2(144,56)
var params: Dictionary={}
var pattern := ""
var seed_value := 0
var active: Array[Dictionary]=[]
var _pool: Array[Dictionary]=[]
var _cursor := 0
func configure(id: String, seed: int, p: Dictionary) -> void:
	pattern=id
	seed_value=seed
	params=p.duplicate(true)
	for i in range(256): _pool.append({"shape":"circle","center":Vector2.ZERO,"end":Vector2.ZERO,"size":Vector2.ZERO,"radius":0.0,"thickness":4.0,"gap_width":0.0,"gap_angle":0.0,"for_peer":0,"damaging":false,"kind":""})
func update(p: Dictionary) -> void: params=p.duplicate(true)
func emit(shape: String, point: Vector2, extent: Vector2, radius: float, live: bool, kind: String, peer: int = 0, gap: float = 0, angle: float = 0) -> void:
	if _cursor>=_pool.size(): return
	var h: Dictionary=_pool[_cursor]
	_cursor+=1
	h.shape=shape
	h.center=point
	h.end=point
	h.size=extent
	h.radius=radius
	h.thickness=4.0
	h.gap_width=gap
	h.gap_angle=angle
	h.for_peer=peer
	h.damaging=live and peer>=0
	h.kind=kind
	active.append(h)
func evaluate(time: float) -> Array[Dictionary]:
	active.clear()
	_cursor=0
	if time<float(params.get("vital_break_until",0)): return active
	var packet: Dictionary={"pattern_id":pattern,"seed":seed_value,"params":params}
	var primary:=BattleVital.component(packet,time)
	if primary.id=="final_refusal" and time>float(primary.until)-2: return active
	if primary.id=="lost_climax" and time>float(primary.until)-1: return active
	if params.has("segments"):
		for part in params.segments:
			if time>=float(part.offset) and time<float(part.until):
				draw_pattern(String(part.pattern).trim_prefix("vital_"),part.params,time-float(part.offset),int(part.seed),float(part.until)-float(part.offset),float(part.offset))
	else: draw_pattern(pattern.trim_prefix("vital_"),params,time,seed_value,float(params.get("active_duration",10)),0)
	for event in params.get("vital_events",[]):
		var age := time-float(event.at)
		if age<0 or time>=float(event.until): continue
		emit("circle",event.point,Vector2.ZERO,float(event.get("radius",13)),age>=float(event.warning),"vital_prediction",int(event.get("peer",0)))
	return active
func beams(t: float, seed: int, p: Dictionary, peer: int = 0) -> void:
	var interval := maxf(0.25,float(p.get("interval",0.75)))
	var warning := maxf(0.8,float(p.get("warning_time",0.9)))
	for wave in range(maxi(0,floori((t-warning-0.5)/interval)),mini(clampi(int(p.get("count",16)),1,64),ceili(t/interval)+1)):
		var age := t-wave*interval
		if age<0 or age>warning+0.35: continue
		var lane := posmod(seed+wave,6)
		# Adjacent paths: 48px center spacing, 15px beam plus 12px Soul diameter.
		for i in range(6):
			if i in [lane,posmod(lane+1,6)]: continue
			emit("rect",Vector2(24+i*48,56),Vector2(minf(20,float(p.get("width",15))*float(p.get("geometry_scale",1))),112),0,age>=warning,"vital_will",peer)
func shards(t: float, seed: int, p: Dictionary, inward: bool, peer: int = 0) -> void:
	var interval := maxf(0.18,float(p.get("interval",0.65)))
	var warning := maxf(0.8,float(p.get("warning_time",0.9)))
	var speed := maxf(1,float(p.get("speed",155)))
	var radius := maxf(1,float(p.get("radius",3.5)))*float(p.get("geometry_scale",1))
	for wave in range(maxi(0,floori((t-warning-1.6)/interval)),mini(clampi(int(p.get("count",16)),1,64),ceili(t/interval)+1)):
		var age := t-wave*interval
		if age<0: continue
		var flight := maxf(0,age-warning)
		var phase := wave*0.41+seed%19*0.13
		for i in range(10):
			if i in [posmod(wave,10),posmod(wave+1,10)]: continue
			var distance := 175-flight*speed if inward else 8+flight*speed
			var point := CENTER+Vector2.from_angle(i*TAU/10+phase)*distance
			if age<warning:
				emit("segment",CENTER,Vector2.ZERO,0,false,"vital_shard",peer)
				active.back().end=CENTER+Vector2.from_angle(i*TAU/10+phase)*180
			elif distance>0 and Rect2(-8,-8,304,128).has_point(point): emit("circle",point,Vector2.ZERO,radius,age>=warning,"vital_shard",peer)
func rings(t: float, seed: int, p: Dictionary, peer: int = 0, four_gaps: bool = false) -> void:
	var interval := maxf(0.6,float(p.get("ring_interval",1.15)))
	var warning := maxf(0.8,float(p.get("warning_time",0.9)))
	var speed := maxf(35,float(p.get("ring_speed",float(p.get("speed",140))*0.48)))
	for wave in range(maxi(0,floori((t-warning-3)/interval)),mini(clampi(int(p.get("count",16)),1,64),ceili(t/interval)+1)):
		var age := t-wave*interval
		if age<0: continue
		var radius := 15+maxf(0,age-warning)*speed
		if radius>180: continue
		var angle := sin(wave*0.8+seed)*0.65-PI/2
		if four_gaps:
			for slot in range(4):
				# Four solid arc segments, each with an opening at least 26px wide.
				var start := angle+slot*PI/2+0.45
				emit("arc_ring",CENTER,Vector2.ZERO,radius,age>=warning,"vital_pulse",peer,TAU-(PI/2-0.9),start+(PI/2-0.9)/2+PI)
		else: emit("arc_ring",CENTER,Vector2.ZERO,radius,age>=warning,"vital_pulse",peer,1.8,angle)
func identity(slot: int, peer: int, t: float, seed: int, p: Dictionary) -> void:
	match slot:
		0: beams(t,seed,p,peer)
		1: rings(t,seed,p,peer)
		2:
			var q := p.duplicate()
			q.interval=1.1
			beams(t,seed+2,q,peer)
			shards(t,seed+1,{"interval":1.7,"speed":100,"radius":3,"warning_time":1.1},false,peer)
		3: shards(t,seed,p,false,peer)
func draw_pattern(id: String, p: Dictionary, t: float, seed: int, duration: float, offset: float) -> void:
	# Once a break cancels a component, it stays cancelled until the next stage.
	if offset<float(params.get("vital_cancel_before",-1)): return
	if id in ["five_end","no_connection"]: return
	if id=="lost_climax" and t<2: return
	if id=="final_refusal" and t>duration-2: return
	if id=="four_names":
		for slot in range(4):
			var peer := -(slot+1)
			for member in params.get("vital_roster",[]):
				if int(member.slot)==slot and int(member.peer_id) not in params.get("vital_downed",[]): peer=int(member.peer_id)
			identity(slot,peer,t,seed+slot*31,p)
		return
	if id in ["return_protocol","claim_of_will","cut_the_thread"]:
		beams(t,seed,p)
		if id!="return_protocol": shards(t,seed,{"interval":1.6,"speed":150,"warning_time":0.9,"radius":3},false)
	elif id=="original_shape":
		var warning := maxf(0.8,float(p.get("warning_time",1.1)))
		var period := maxf(1.2,float(p.get("shape_interval",1.75)))
		var cycle := floori(t/period)
		var age := fposmod(t,period)
		var x := 58.0+posmod(seed+cycle,3)*86
		# Head, torso, legs; Vital always tears out one arm/leg section.
		emit("circle",Vector2(x,18),Vector2.ZERO,10,age>=warning,"vital_template")
		emit("rect",Vector2(x,49),Vector2(23,33),0,age>=warning,"vital_template")
		emit("rect",Vector2(x-17,85),Vector2(10,30),0,age>=warning,"vital_template")
		emit("rect",Vector2(x+25,44),Vector2(26,8),0,false,"vital_assist")
	elif id in ["memory_tide","remember_me","not_my_memory"]:
		var speed := float(p.get("speed",150))
		var step := maxf(0.45,float(p.get("interval",0.8)))
		for wave in range(maxi(0,floori((t-3)/step)),mini(clampi(int(p.get("count",16)),1,64),ceili(t/step)+1)):
			var age := t-wave*step
			var warning := maxf(0.8,float(p.get("warning_time",0.9)))
			var lane := posmod(seed+wave,4)
			var flight := maxf(0,age-warning)
			var point := Vector2(288-flight*speed,15+lane*27)
			if id=="not_my_memory": point=Vector2(288-absf(144-flight*speed),15+lane*27)
			if point.x>=-8 and point.x<=296: emit("circle",point,Vector2.ZERO,5,age>=warning,"vital_memory")
		if id=="remember_me":
			var point := Vector2(72+posmod(seed,3)*72,56)
			emit("circle",point,Vector2.ZERO,18,t>=1.1,"vital_memory_core")
	elif id=="five_connection":
		for wave in range(maxi(0,floori((t-3.0)/1.2)),ceili(t/1.2)+1):
			var age:=t-wave*1.2
			if age<0: continue
			var flight:=maxf(0,age-0.9)
			for slot in range(4):
				var origin:=BattleVital.anchor(slot)
				var point:=origin.lerp(CENTER,clampf(flight/1.5,0,1))
				if flight<1.5: emit("circle",point,Vector2.ZERO,3.5,age>=0.9,"vital_connection")
	elif id in ["claim_of_heart","heart_of_veyra","refusal"]:
		rings(t,seed,p,0,id=="heart_of_veyra")
		if id=="refusal": shards(t,seed,{"interval":1.4,"speed":160,"warning_time":0.9,"radius":3},false)
	elif id=="claim_of_mind":
		beams(t,seed,{"interval":1.4,"warning_time":1.3})
	elif id in ["claim_of_spark","empty_names"]:
		if id=="empty_names":
			var slot:=floori(t/2)%4
			var q:=p.duplicate()
			q.interval=float(p.get("interval",0.6))*(0.75 if slot==3 else 1.0)
			q.ring_interval=1.05
			q.warning_time=0.8 if slot==2 else 0.95
			identity(slot,0,t,seed,q)
		else: shards(t,seed,p,false)
	elif id in ["dead_world","dead_pulse"]:
		# Warned moving side loss leaves at least 184x88 navigable space.
		var age := fposmod(t,3.0)
		var right := posmod(int(p.get("region_seed",seed))+floori(t/3),2)==0
		emit("rect",Vector2(236 if right else 52,56),Vector2(104,112),0,age>=1.0,"vital_dead_region")
		shards(t,seed,{"interval":0.75,"speed":170,"warning_time":1.0,"radius":3},false)
	else:
		# Original Claim / recombination / late refusal: moving gaps plus radial
		# pressure, not a repeated single aimed projectile or permanent center hole.
		rings(t,seed,p)
		shards(t,seed,p,id in ["recombination","original_claim","lost_climax"])
	if id=="keep_away" and params.has("segments"):
		var middle:=CENTER+Vector2(sin(t*0.55)*24,0)
		emit("circle",middle,Vector2.ZERO,22,t>=1.1,"vital_repulsion")
		emit("arc_ring",middle,Vector2.ZERO,105,t>=1.1,"vital_repulsion",0,0,0)
		active.back().thickness=18
	if id=="final_disconnection":
		var slot := mini(3,floori(t/maxf(1,duration/4)))
		identity(slot,0,t,seed,p)
