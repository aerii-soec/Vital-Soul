class_name BattleCreatorPresentation
extends RefCounted
## Presentation only. The host's personal-mode frame supplies positions and successful parries.
const COLORS := [Color("efbc72"),Color("77c7d9"),Color("b896dc"),Color("a0cd94")]
const FRAMES := preload("res://art/characters/monsters/jherome/jherome_sprite_frames.tres")
var invulnerable_peers: Array = []
var hazard_count := 0
var personal := BattlePersonalArenas.new()
var rules := BattleCreatorRules.new()
var echoes: Dictionary = {}
var _attack_id := ""
func frame(packet: Dictionary, states: Array, points: Dictionary) -> void:
	if _attack_id != String(packet.get("attack_id","")):
		_attack_id = String(packet.get("attack_id",""))
		personal.configure(packet.get("params",{}).get("creator_roster",[]))
		rules_reset()
	personal.apply_frame(states)
	echoes = points
	rules.echoes = points
func rules_reset() -> void: rules.reset()
func clear() -> void:
	invulnerable_peers = []
	_attack_id = ""
	personal.clear()
	echoes.clear()
	rules.reset()
func draw(canvas: Control, rect: Rect2, packet: Dictionary, elapsed: float, timeline: BattleAttackPatterns.Timeline, peer: int, effects: BattleAttackFX) -> bool:
	var component := BattleJherome.component(packet,elapsed)
	if component.pattern == "creator_trials":
		_draw_personal(canvas,rect,component,peer,effects)
		return true
	var geometry := BattleArenaMorph.sample(packet.params.get("arena_steps",[]),elapsed)
	timeline.update_arena(geometry)
	var hazards := timeline.evaluate(elapsed)
	hazard_count = hazards.size()
	var factor := rect.size / BattleModel.ARENA_SIZE
	if component.pattern == "creator_racetrack":
		# Soul-relative framing keeps the action readable while the manuscript scrolls right.
		for index in range(18):
			var x := rect.position.x + fposmod(index * 24 - elapsed * 105,rect.size.x)
			canvas.draw_line(Vector2(x,rect.position.y + 3),Vector2(x + 9,rect.position.y + 3),Color("7d748d"),1)
			canvas.draw_line(Vector2(x,rect.end.y - 3),Vector2(x + 9,rect.end.y - 3),Color("7d748d"),1)
		canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(3,-5),"SURPRISE COMBO  >>>",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("d5c0e4"))
		# A quill and the Creator travel alongside the right boundary.
		canvas.draw_line(rect.position + Vector2(rect.size.x - 9,14),rect.position + Vector2(rect.size.x - 23,31),Color("dfc68a"),3)
		if FRAMES.has_animation(&"idle") and FRAMES.get_frame_count(&"idle") > 0:
			var texture := FRAMES.get_frame_texture(&"idle",0)
			if texture != null:
				var extent := Vector2(texture.get_width(),texture.get_height()) * minf(1,32.0 / texture.get_height())
				canvas.draw_texture_rect(texture,Rect2(rect.position + Vector2(rect.size.x - extent.x,5),extent),false)
		else: canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x - 15,0),Vector2(9,12)),Color("cec6b1"))
	if component.pattern == "authors_decree":
		var decree := BattleJherome.decree(component.params,float(component.time))
		var rule := String(decree.name)
		canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(4,-5),rule + (" - PREPARE" if bool(decree.preparing) else ""),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e3c785"))
	if component.pattern == "the_final_sentence":
		var book := Rect2(rect.position + Vector2(rect.size.x * 0.5 - 42,-23),Vector2(84,18))
		canvas.draw_rect(book,Color("55475f"))
		canvas.draw_line(book.get_center() - Vector2(0,8),book.get_center() + Vector2(0,8),Color("e0c780"),2)
		canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(3,-5),"THE FINAL SENTENCE",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("e5cd8b"))
	for step in packet.params.get("arena_steps",[]):
		if elapsed < float(step.at) - float(step.warning) or elapsed >= float(step.at): continue
		var preview := _screen_polygon(BattleArenaMorph.polygon(step),rect)
		preview.append(preview[0])
		canvas.draw_polyline(preview,Color("b29fc9"),1)
		for region in step.get("blocked_regions",[]):
			var box := Rect2(Vector2(step.center) - Vector2(step.size) * 0.5 + region.position * Vector2(step.size),region.size * Vector2(step.size))
			canvas.draw_rect(Rect2(rect.position + box.position * factor,box.size * factor),Color("ad92c0"),false,2)
	for region in geometry.get("blocked_regions",[]): canvas.draw_rect(Rect2(rect.position + region.position * factor,region.size * factor),Color("21162e"))
	effects.field(rect, geometry)
	for hazard in hazards:
		effects.render(canvas, hazard)
	for hazard in rules.hazards(packet,elapsed):
		if int(hazard.for_peer) == peer:
			effects.render(canvas, hazard)
	if component.pattern == "echoes_of_the_written":
		for ghosts in echoes.values():
			for copy in range(ghosts.size()):
				var screen := rect.position + Vector2(ghosts[copy]) * factor
				BattleAttackArt.icon(canvas, BattleAttackArt.Icon.GHOST, screen, 16, elapsed, Color("e1c4ee").darkened(copy * 0.12))
	return false
func _draw_personal(canvas: Control, rect: Rect2, component: Dictionary, peer: int, effects: BattleAttackFX) -> void:
	hazard_count = 0
	if personal.states.is_empty(): return
	var s: Dictionary = personal.states.get(peer,personal.states.values()[0])
	var factor := rect.size / BattleModel.ARENA_SIZE
	# Each device emphasizes its own box; party statuses are compact, not four unreadable views.
	canvas.draw_rect(rect,Color("0d0b16"))
	canvas.draw_rect(rect,Color("b7a4ca"),false,2)
	canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(3,-5),"RESET" if s.safe else BattlePersonalArenas.NAMES[int(s.mode)],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("d8c7e9"))
	var status := ""
	for other in personal.states.values(): status += "%d:%d  " % [int(other.slot) + 1,int(other.mode)]
	canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(rect.size.x - 100,-5),status,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("b8a9c8"))
	if int(s.mode) == 3:
		for y in [24,56,88]: canvas.draw_line(rect.position + Vector2(7,y) * factor,rect.position + Vector2(281,y) * factor,Color("53495e"),1)
	var hazards := personal.hazards(int(s.peer_id))
	hazard_count = hazards.size()
	effects.field(rect)
	for hazard in hazards:
		effects.render(canvas, hazard)
	var soul := rect.position + Vector2(s.position) * factor
	if int(s.get("health",1)) <= 0:
		canvas.draw_personal_hit(int(s.peer_id), soul, factor.x)
		canvas.draw_string(ThemeDB.fallback_font,soul,"FALLEN",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("897b91"))
		return
	var soul_ink: Color = COLORS[int(s.slot) % COLORS.size()]
	if int(s.peer_id) in invulnerable_peers: soul_ink = soul_ink.darkened(0.55)
	if int(s.get("health",1)) > 0:
		canvas.draw_rect(Rect2(soul - Vector2(6,6) * factor,Vector2(12,12) * factor),soul_ink)
		canvas.draw_string(ThemeDB.fallback_font,soul + Vector2(-2,3),str(int(s.slot) + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("241b29"))
		canvas.draw_personal_hit(int(s.peer_id), soul, factor.x)
	if int(s.mode) == 1:
		canvas.draw_arc(soul,14 * factor.x,0,TAU,20,Color("b2c4e2"),1)
		canvas.draw_line(soul,soul + Vector2(s.facing) * 18 * factor,Color("f3d998"),3)
		canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(4,rect.size.y - 4),"AIM + ACTION AT THE RING",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("c9bdd4"))
	elif int(s.mode) == 2:
		var body := rect.position + Vector2(s.body) * factor
		canvas.draw_line(soul,body,Color("645370"),1)
		canvas.draw_rect(Rect2(body - Vector2(6,6) * factor,Vector2(12,12) * factor),soul_ink,false,1)
		canvas.draw_circle(body - Vector2(0,5) * factor,3 * factor.x,Color("91b8c7"))
		canvas.draw_rect(Rect2(body - Vector2(3,2) * factor,Vector2(6,9) * factor),Color("91b8c7"))
	elif int(s.mode) == 4:
		var period := float(s.get("gravity_period",BattlePersonalArenas.gravity_period(bool(s.hard))))
		var cycle := floori(float(s.time) / period)
		var direction: Vector2 = s.gravity
		if fposmod(float(s.time),period) >= period - 0.65: direction = BattlePersonalArenas.DIRECTIONS[posmod(int(s.seed) + cycle + 1,4)]
		var at := rect.position + Vector2(rect.size.x * 0.5,18)
		var tip := at + direction * (18 if s.get("mercy",false) else 14)
		canvas.draw_line(at,tip,Color("e8d28e"),3)
		canvas.draw_line(tip,tip - direction.rotated(0.6) * 6,Color("e8d28e"),2)
		canvas.draw_line(tip,tip - direction.rotated(-0.6) * 6,Color("e8d28e"),2)
		canvas.draw_string(ThemeDB.fallback_font,rect.position + Vector2(4,rect.size.y - 4),"JUMP OPPOSITE THE ARROW",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("c9bdd4"))
func _screen_polygon(points: PackedVector2Array, rect: Rect2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points: result.append(rect.position + point * rect.size / BattleModel.ARENA_SIZE)
	return result
