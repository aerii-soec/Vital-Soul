class_name BattleNimPresentation
extends RefCounted
## Cosmetic reconstruction only; no choices, forces, damage or campaign writes.
const FRAMES: SpriteFrames=preload("res://art/characters/monsters/nim/nim_sprite_frames.tres")
const COLORS := [Color("f2b34f"),Color("65d6eb"),Color("b98be9"),Color("86db80")]
const NAMES := ["WILL","HEART","MIND","SPARK"]
var state: Dictionary = {}
var personal: Array = []
var invulnerable: Array = []
var hazard_count := 0
func clear() -> void:
	state = {}
	personal = []
	invulnerable = []
func frame(value: Dictionary, arenas: Array, guards: Array) -> void:
	state = value
	personal = arenas
	invulnerable = guards
func label(canvas: Control, at: Vector2, text: String, size: int = 9, color: Color = Color("e5d7f5")) -> void:
	canvas.draw_string(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func soul(canvas: Control, rect: Rect2, point: Vector2, slot: int, echo: bool, dark: bool = false) -> void:
	var factor := rect.size/BattleModel.ARENA_SIZE
	var center := rect.position+point*factor
	var tint: Color = COLORS[slot]
	if echo: tint.a = 0.32
	if dark: tint = tint.darkened(0.55)
	var radius := BattleModel.SOUL_RADIUS*minf(factor.x,factor.y)
	canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-radius),center+Vector2(radius,0),center+Vector2(0,radius),center+Vector2(-radius,0)]),tint)
func draw(canvas: Control, rect: Rect2, packet: Dictionary, time: float, timeline: BattleAttackPatterns.Timeline, positions: Dictionary) -> bool:
	var chamber := BattleNim.chambers(packet,time)
	var roster: Array = packet.params.get("nim_roster",[])
	var phase := BattleNim.stage(packet,time)
	var opening := String(phase.get("name",""))=="OPENING"
	if opening:
		canvas.draw_rect(rect,Color("e4d9ef"))
		var middle:=rect.position+rect.size*0.5
		for side in [-1,1]:
			var wing:=PackedVector2Array([middle+Vector2(0,-7),middle+Vector2(side*rect.size.x*0.46,-rect.size.y*0.42),middle+Vector2(side*rect.size.x*0.34,rect.size.y*0.2),middle+Vector2(side*rect.size.x*0.12,rect.size.y*0.35)])
			canvas.draw_colored_polygon(wing,Color(0.6,0.45,0.72,0.22))
		if FRAMES.has_animation(&"idle") and FRAMES.get_frame_count(&"idle")>0:
			var texture:=FRAMES.get_frame_texture(&"idle",floori(time*5)%FRAMES.get_frame_count(&"idle"))
			if texture!=null: canvas.draw_texture_rect(texture,Rect2(middle-Vector2(35,40),Vector2(70,70)),false)
	var combined := String(phase.get("name","")) == "ALMOST ONE"
	if combined: canvas.draw_rect(rect,Color("151020"))
	if String(phase.get("name","")) == "NIM'S INTERVENTION":
		canvas.draw_rect(rect,Color("e1d4e8").lerp(Color("090b12"),smoothstep(5,12,time-float(phase.at))))
	var comp := BattleNim.component(packet,time)
	if comp.pattern == BattleNim.PATTERNS[5] or combined:
		var align := smoothstep(2,8,float(comp.time))
		for slot in range(4):
			var origin := Vector2(45+slot%2*198,19+slot/2*74).lerp(BattleNim.CENTER,align*0.65)
			var box := Rect2(rect.position+(origin-Vector2(17,20))*rect.size/BattleModel.ARENA_SIZE,Vector2(34,40)*rect.size/BattleModel.ARENA_SIZE)
			canvas.draw_rect(box,Color(COLORS[slot],0.12))
			canvas.draw_rect(box,Color(COLORS[slot],0.6),false,1)
			canvas.draw_line(box.position,box.end,Color("d7b7ed"),1)
		if align>0.5:
			var total:=0.0
			var count:=0
			for entry in roster:
				if int(entry.peer_id) in state.get("alive_peers",[]) and positions.has(str(entry.peer_id)):
					total+=Vector2(positions[str(entry.peer_id)]).distance_to(BattleNim.CENTER)
					count+=1
			var separation:=0.0 if count==0 else total/count
			var opacity:=clampf(float(state.get("convergence",0))/100.0+0.2,0.2,0.8)*(1.0-smoothstep(28,120,separation)*0.8)
			silhouette(canvas,rect,opacity)
	if chamber:
		canvas.draw_rect(rect,Color("100d19"))
		for slot in range(4):
			var cell := BattlePersonalArenas.identity_rect(rect,slot)
			canvas.draw_rect(cell,Color(COLORS[slot],0.07))
			canvas.draw_rect(cell,Color(COLORS[slot],0.8),false,1)
			label(canvas,cell.position+Vector2(4,10),NAMES[slot],8,COLORS[slot])
	var hazards := timeline.evaluate(time)
	hazard_count = hazards.size()
	for h in hazards:
		var target := rect
		if chamber:
			var slot := -int(h.for_peer)-1 if int(h.for_peer)<0 else -1
			for record in roster:
				if int(record.peer_id)==int(h.for_peer): slot=int(record.slot)
			if slot<0: continue
			target = BattlePersonalArenas.identity_rect(rect,slot)
		draw_hazard(canvas,target,h)
	for slot in range(4):
		var record: Dictionary = {}
		for entry in roster:
			if int(entry.slot)==slot: record=entry
		var echo := record.is_empty() or not positions.has(str(record.get("peer_id",0)))
		var point := Vector2(48+slot%2*192,28+slot/2*56)
		if chamber:
			point = BattleNim.CENTER if echo else Vector2(positions.get(str(record.peer_id),BattleNim.CENTER))
			var alive := true
			for p in personal:
				if not echo and int(p.peer_id)==int(record.peer_id): alive=int(p.get("health",1))>0
			if alive: soul(canvas,BattlePersonalArenas.identity_rect(rect,slot),point,slot,echo,int(record.get("peer_id",0)) in invulnerable)
			else: label(canvas,BattlePersonalArenas.identity_rect(rect,slot).get_center(),"DOWN",9,Color("96839e"))
		elif echo:
			soul(canvas,rect,point,slot,true)
			label(canvas,rect.position+point*rect.size/BattleModel.ARENA_SIZE+Vector2(-10,12),"ECHO",7,Color("9c86ab"))
	if comp.pattern in [BattleNim.PATTERNS[0],BattleNim.PATTERNS[4]] and not chamber:
		var points: Array[Vector2] = []
		for entry in roster:
			if int(entry.peer_id) in state.get("alive_peers",[]) and positions.has(str(entry.peer_id)): points.append(Vector2(positions[str(entry.peer_id)]))
		if points.size()==1: points.append(BattleNim.CENTER)
		for i in range(points.size()):
			var a := rect.position+points[i]*rect.size/BattleModel.ARENA_SIZE
			var b := rect.position+points[(i+1)%points.size()]*rect.size/BattleModel.ARENA_SIZE
			canvas.draw_line(a,b,Color("9270bc"),1)
	if float(state.get("break_until",0))>time:
		canvas.draw_rect(rect,Color(0.9,0.8,1,0.15))
		label(canvas,rect.position+Vector2(8,22),"Not like this.",12)
	var meter := clampf(float(state.get("convergence",0)),0,100)
	var bar := Rect2(rect.position+Vector2(4,rect.size.y-5),Vector2(rect.size.x-8,3))
	canvas.draw_rect(bar,Color("382b4a"))
	canvas.draw_rect(Rect2(bar.position,Vector2(bar.size.x*meter/100,3)),Color("f2c3fa") if meter>=75 else Color("b48bda"))
	label(canvas,rect.position+Vector2(4,-5),"CONVERGENCE %d%% - %s" % [roundi(meter),BattleNim.meter_label(meter)],9)
	return chamber
func silhouette(canvas: Control, rect: Rect2, opacity: float) -> void:
	var center := rect.position+rect.size*0.5
	# Abstract pre-separation form, never a replacement final Vital character design.
	for slot in range(4):
		var delta := Vector2.from_angle(slot*TAU/4)*6
		canvas.draw_circle(center+delta,rect.size.y*0.23,Color(COLORS[slot],opacity*0.14))
	canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-30),center+Vector2(17,-7),center+Vector2(11,26),center+Vector2(-11,26),center+Vector2(-17,-7)]),Color(0.9,0.85,1,opacity*0.2))
func draw_hazard(canvas: Control, rect: Rect2, h: Dictionary) -> void:
	var factor := rect.size/BattleModel.ARENA_SIZE
	var point: Vector2 = rect.position+Vector2(h.center)*factor
	var ink := Color("f0ddff") if h.damaging else Color("a584c6")
	if int(h.for_peer)<0: ink.a=0.18
	if h.kind=="nim_shockwave": ink=Color("6b368b") if h.damaging else Color("91678f")
	if h.kind=="nim_overlap": ink=Color("e4b2f4") if h.damaging else Color("b76fc9")
	match String(h.shape):
		"rect":
			var box := Rect2(point-Vector2(h.size)*factor*0.5,Vector2(h.size)*factor).intersection(rect)
			if box.has_area():
				canvas.draw_rect(box,Color(ink,0.45) if h.damaging else Color(ink,0.1))
				canvas.draw_rect(box,ink,false,1)
		"segment":
			var end: Vector2 = rect.position+Vector2(h.end)*factor
			var polygon := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
			for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([point,end]),polygon):
				if line.size()>1: canvas.draw_line(line[0],line[-1],ink,maxf(1,float(h.thickness)*minf(factor.x,factor.y)) if h.damaging else 1)
		"arc_ring":
			var points := PackedVector2Array()
			var angle := float(h.gap_angle)+float(h.gap_width)*0.5
			for i in range(49):
				var a := angle+(TAU-float(h.gap_width))*i/48
				points.append(point+Vector2(cos(a),sin(a))*float(h.radius)*factor)
			var polygon := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
			for line in Geometry2D.intersect_polyline_with_polygon(points,polygon):
				if line.size()>1: canvas.draw_polyline(line,ink,maxf(1,float(h.thickness)*minf(factor.x,factor.y)) if h.damaging else 1)
		_:
			var circle:=PackedVector2Array()
			var count:=20
			for index in range(count+1):
				var a:=index*TAU/count
				circle.append(point+Vector2(cos(a),sin(a))*float(h.radius)*factor)
			var polygon:=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
			var extent:=Vector2.ONE*float(h.radius)*factor
			if rect.encloses(Rect2(point-extent,extent*2)):
				if h.damaging: canvas.draw_colored_polygon(circle.slice(0,count),Color(ink,0.45 if h.kind=="nim_core" else 0.16))
				canvas.draw_polyline(circle,ink,2 if h.damaging else 1)
			else:
				if h.damaging:
					for piece in Geometry2D.intersect_polygons(circle.slice(0,count),polygon):
						if piece.size()>=3: canvas.draw_colored_polygon(piece,Color(ink,0.45 if h.kind=="nim_core" else 0.16))
				for line in Geometry2D.intersect_polyline_with_polygon(circle,polygon):
					if line.size()>1: canvas.draw_polyline(line,ink,2 if h.damaging else 1)
			if rect.has_point(point):
				if h.kind=="nim_overlap":
					canvas.draw_line(point-Vector2(5,4),point+Vector2(5,-4),ink,1)
					canvas.draw_line(point-Vector2(4,-5),point+Vector2(4,5),ink,1)
				elif h.kind=="nim_echo":
					var glow:=Rect2(point-Vector2(3,4),Vector2(6,8)).intersection(rect)
					canvas.draw_rect(glow,Color(0.85,0.75,1,0.25))
				elif h.kind in ["nim_mind","nim_spark"]:
					canvas.draw_line(point-Vector2(2,0),point+Vector2(2,0),ink,1)
					canvas.draw_line(point-Vector2(0,2),point+Vector2(0,2),ink,1)
				elif h.kind=="nim_crescent": canvas.draw_line(point+Vector2(0,-2),point+Vector2(2,1),ink,1)
