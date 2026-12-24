class_name BattleVitalPresentation
extends RefCounted
## Cosmetic route effects only. Uses the existing clipped hazard drawing helper.
const COLORS := [Color("f2b34f"),Color("65d6eb"),Color("b98be9"),Color("86db80")]
var frame: Dictionary={}
var hazard_count := 0
var _drawing:=BattleNimPresentation.new()
var _geometry:=BattleVitalRules.new()
func draw(canvas: Control, rect: Rect2, packet: Dictionary, time: float, timeline: BattleAttackPatterns.Timeline, positions: Dictionary, effects: BattleAttackFX) -> bool:
	var route_id:=String(packet.params.get("vital_route",""))
	var state: Dictionary=frame.get("state",{})
	var c:=BattleVital.component(packet,time)
	var factor:=rect.size/BattleModel.ARENA_SIZE
	var center:=rect.position+BattleVital.CENTER*factor
	var chamber:=BattleVital.chambers(packet,time)
	var dark := route_id=="genocide"
	var meter:=BattleVital.meter(state)
	var monochrome: bool=c.id in ["no_connection","dead_pulse","final_refusal"]
	canvas.draw_rect(rect,Color("121019") if dark else Color("131523") if route_id=="neutral" else Color("141c28"))
	# The Pulse is architectural, not a starfield: channels, old pillars and arches.
	for slot in range(4):
		var tint: Color=COLORS[slot]
		if monochrome or dark and meter>=(slot+1)*25: tint=Color("34303b")
		var point:=rect.position+BattleVital.anchor(slot,time)*factor
		canvas.draw_line(point,center,Color(tint,0.18),2)
		canvas.draw_rect(Rect2(rect.position+Vector2(slot*rect.size.x/4,0),Vector2(3,rect.size.y)),Color(tint,0.13))
		if not chamber:
			canvas.draw_arc(point,8*factor.x,0,TAU,16,Color(tint,0.65),1)
			var occupied:=false
			for member in packet.params.get("vital_roster",[]):
				if int(member.slot)==slot: occupied=true
			if not occupied: _drawing.soul(canvas,rect,BattleVital.anchor(slot,time),slot,true)
		if c.id=="empty_names":
			var label: String=BattleVital.IDENTITIES[slot].to_upper()
			var at:=rect.position+Vector2(10+slot*69,12)*factor
			canvas.draw_string(ThemeDB.fallback_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,tint)
			if floori(float(c.time)/2)%4==slot: canvas.draw_line(at-Vector2(0,4),at+Vector2(30,-4),Color("d9d0e0"),2)
	if c.id in ["remember_me","not_my_memory","dead_world","dead_pulse"]:
		for i in range(5):
			var box:=Rect2(rect.position+Vector2(9+i*55,18+sin(i+time*0.4)*8)*factor,Vector2(38,70)*factor)
			canvas.draw_rect(box,Color(0.45,0.4,0.55,0.12),false,1)
			canvas.draw_line(box.position,box.position+Vector2(box.size.x,0),Color("685d76"),2)
	if c.stage=="ALMOST VITAL":
		for member in packet.params.get("vital_roster",[]):
			var key:=str(member.peer_id)
			if positions.has(key):
				var point: Vector2=rect.position+Vector2(positions[key])*factor
				canvas.draw_circle(point-Vector2(0,8),4,Color(0.9,0.85,1,0.25))
				canvas.draw_rect(Rect2(point-Vector2(4,3),Vector2(8,10)),Color(0.9,0.85,1,0.15))
	var force_sign := -1 if dark else 1
	if c.id in ["return_protocol","recombination","one_before_four","original_claim","lost_climax","keep_away","refusal","final_refusal"]:
		for slot in range(4):
			var a:=rect.position+BattleVital.anchor(slot)*factor
			var direction:=a.direction_to(center)*force_sign
			var b:=a+direction*12
			canvas.draw_line(a,b,Color("c9badc"),1)
			canvas.draw_line(b,b-direction.rotated(0.65)*5,Color("c9badc"),1)
			canvas.draw_line(b,b-direction.rotated(-0.65)*5,Color("c9badc"),1)
	for anchor in frame.get("anchors",[]):
		if anchor.get("broken",false): continue
		var point: Vector2=rect.position+Vector2(anchor.point)*factor
		canvas.draw_arc(point,13*factor.x,0,TAU,20,COLORS[int(anchor.slot)],2)
		canvas.draw_string(ThemeDB.fallback_font,point+Vector2(-4,4),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	if c.id=="memory_tide":
		for slot in range(4):
			var point:=rect.position+BattleVital.anchor(slot,time)*factor
			canvas.draw_circle(point,5,COLORS[slot])
			canvas.draw_string(ThemeDB.fallback_font,point+Vector2(-3,-8),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,12,COLORS[slot])
	if c.id=="heart_of_veyra":
		for entry in packet.params.get("vital_roster",[]):
			if positions.has(str(entry.peer_id)):
				var point: Vector2=rect.position+Vector2(positions[str(entry.peer_id)])*factor
				canvas.draw_arc(point,23*factor.x,0,TAU,20,Color(COLORS[int(entry.slot)],0.45),1)
	if c.id=="final_refusal":
		var remaining:=float(c.until)-time
		if remaining>1:
			canvas.draw_line(center,rect.position+Vector2(144,104)*factor,Color("e5d9eb"),2)
		else:
			canvas.draw_line(center,center+Vector2(0,8)*factor,Color("726479"),1)
	if c.id=="five_connection":
		for slot in range(4):
			canvas.draw_line(rect.position+BattleVital.anchor(slot,time)*factor,center,COLORS[slot],1)
	if c.id=="five_end":
		for slot in range(5):
			var point:=center+Vector2.from_angle(slot*TAU/5-PI/2)*rect.size.y*0.3
			canvas.draw_line(point,center,Color("8f9ea8"),1)
			canvas.draw_circle(point,4+sin(time*(2.0+slot*0.1))*1.5,COLORS[slot] if slot<4 else Color("f1e9ff"))
	var hazards:=timeline.evaluate(time)
	hazard_count=hazards.size()
	if chamber:
		for slot in range(4):
			var cell:=BattlePersonalArenas.identity_rect(rect,slot)
			canvas.draw_rect(cell,Color("090d15"))
			canvas.draw_rect(cell,COLORS[slot],false,1)
			var member: Dictionary={}
			for entry in packet.params.get("vital_roster",[]):
				if int(entry.slot)==slot: member=entry
			var peer: int=int(member.get("peer_id",-(slot+1)))
			effects.field(cell)
			for h in hazards:
				if int(h.for_peer)==peer:
					effects.render(canvas, h)
			var point:=BattleVital.CENTER
			for personal in frame.get("personal",[]):
				if int(personal.peer_id)==peer: point=personal.position
			_drawing.soul(canvas,cell,point,slot,peer<0)
			if peer > 0:
				var cell_scale := cell.size / BattleModel.ARENA_SIZE
				canvas.draw_personal_hit(peer, cell.position + point * cell_scale, cell_scale.x)
			canvas.draw_string(ThemeDB.fallback_font,cell.position+Vector2(4,11),BattleVital.IDENTITIES[slot].to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,9,COLORS[slot])
	else:
		# Shared morph sampler draws exactly the boundary used by host movement.
		var geometry:=_geometry.geometry(packet,time)
		effects.field(rect, geometry)
		for h in hazards:
			effects.render(canvas, h)
		var polygon:=PackedVector2Array()
		for point in geometry.get("polygon",[]): polygon.append(rect.position+point*factor)
		if polygon.size()>2:
			polygon.append(polygon[0])
			canvas.draw_polyline(polygon,Color("b0a6b7"),1)
	if time<float(state.get("identity_break_until",0)):
		canvas.draw_string(ThemeDB.fallback_font,rect.position+Vector2(8,24),"VITAL ... WILL / HEART / MIND / SPARK",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("f0d8ff"))
	return chamber
