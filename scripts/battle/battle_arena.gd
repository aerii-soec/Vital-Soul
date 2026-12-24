extends Control
const SOUL: PackedScene = preload("res://scenes/battle/soul.tscn")
const COLORS: Array[Color] = [Color(0.95, 0.7, 0.3), Color(0.3, 0.8, 0.9), Color(0.7, 0.5, 0.9), Color(0.5, 0.85, 0.5)]
var _attack: Dictionary = {}
var fx_theme: BattleFXTheme
var _effects := BattleAttackFX.new()
var _attack_elapsed: float = 0.0
var _attack_sync_time_msec: int = 0
var _positions: Dictionary = {}
var _link_records: Array = []
var _creator := BattleCreatorPresentation.new()
var _nim := BattleNimPresentation.new()
var _vital := BattleVitalPresentation.new()
var _timeline := BattleAttackPatterns.Timeline.new()
var _active_hazard_count: int = 0
var touch_overlay := Rect2() # Obscures decorative flank marks only.
var _presentation_offset := Vector2.ZERO
var _last_layout := Rect2()
var _audience: Dictionary = {}
var _momentum_state: Dictionary = {}
@onready var momentum: Node2D = $Players/Momentum
var _focused := false
@onready var theatre: Node2D = $Players/Theatre
@onready var illusions: Node2D = $Players/Illusions
@onready var souls: Node2D = $Players/Souls
func _ready() -> void:
	resized.connect(_on_resize)
	set_process(false)

func get_active_hazard_count() -> int:
	return _active_hazard_count if is_visible_in_tree() and not _attack.is_empty() else 0

func set_presentation_offset(offset: Vector2) -> void:
	# Shift drawing and Souls together; the joystick and logical arena stay fixed.
	if _presentation_offset == offset: return
	_presentation_offset = offset
	$Players.position = offset
	queue_redraw()

func _on_resize() -> void:
	var rect := _arena_rect()
	_layout_souls()
	if _last_layout != rect:
		_last_layout = rect
		# A viewport change is a new projection, not a movement command.
		for soul in souls.get_children():
			soul.clear_trail()
			soul.position = soul.destination
	queue_redraw()

func set_battle_visible(enabled: bool) -> void:
	set_process(enabled and not _attack.is_empty())
	for soul in souls.get_children():
		# Chambers hide the shared proxy but keep its damage history until battle ends.
		if not enabled: soul.reset_feedback()
		soul.set_process(enabled and soul.is_visible_in_tree() and soul.needs_motion())

func draw_personal_hit(peer_id: int, center: Vector2, factor: float) -> void:
	var soul := souls.get_node_or_null(str(peer_id))
	if soul != null: soul.draw_personal_hit(self, center, factor)

func _extent(logical: Vector2) -> Vector2:
	return logical * maxf(0.01, minf((size.x - 8) / logical.x, (size.y - 8) / logical.y))

func max_extent() -> Vector2:
	return _extent(BattleModel.ARENA_SIZE).max(_extent(BattleArenaMorph.ENVELOPE.size))

func _uses_morph(component: Dictionary) -> bool:
	# Creator trials replace the morph envelope with a personal arena.
	return BattleLance.enabled(_attack) and component.get("pattern", "") != "creator_trials"

func _arena_rect() -> Rect2:
	var scale_factor := _extent(BattleModel.ARENA_SIZE).x / BattleModel.ARENA_SIZE.x
	var creator_component := BattleJherome.component(_attack,_visual_attack_elapsed()) if BattleJherome.enabled(_attack) else {}
	if _uses_morph(creator_component):
		scale_factor = _extent(BattleArenaMorph.ENVELOPE.size).x / BattleArenaMorph.ENVELOPE.size.x
	var extent := BattleModel.ARENA_SIZE * scale_factor
	var origin := (size - extent) * 0.5
	if creator_component.get("pattern","") == "creator_racetrack" and _positions.has(str(multiplayer.get_unique_id())):
		var local: Vector2 = _positions[str(multiplayer.get_unique_id())]
		origin += ((Vector2(130,56) - local) * 0.08).clamp(Vector2(-4,-3),Vector2(4,3)) * scale_factor
	return Rect2(origin, extent)
func present(members: Array, hp_cap: int = 0) -> void:
	var wanted: Array[String] = []
	for member in members:
		if int(member.peer_id) == multiplayer.get_unique_id(): _focused = bool(member.get("focused",false))
		var id := str(member.peer_id)
		wanted.append(id)
		var soul := souls.get_node_or_null(id)
		if soul == null:
			soul = SOUL.instantiate()
			soul.name = id
			souls.add_child(soul)
			soul.identifier = str(
				int(member.slot) + 1
			)
			soul.position = _arena_rect().position + member.position * (_arena_rect().size / BattleModel.ARENA_SIZE)
		soul.tint = COLORS[int(member.slot) % 4]
		soul.alive = int(member.health) > 0
		soul.hit_invulnerable = bool(member.get("hit_invulnerable",false))
		soul.resonance_mode = int(member.get("resonance_mode",0))
		soul.phased = bool(member.get("phased",false))
		soul.charmed = bool(member.get("charmed",false))
		soul.bracing = bool(member.get("bracing",false))
		soul.fractured_guard = bool(member.get("fractured_guard",false))
		soul.fracture_slow = bool(member.get("fracture_slow",false))
		var status: Dictionary=member.get("gamble_status",{})
		soul.show_feedback(int(member.health), hp_cap, int(status.get("guard", 0)), fx_theme if not _attack.is_empty() else null)
		soul.gamble_guard=int(status.get("guard",0))
		soul.gamble_fragile=bool(status.get("fragile",false))
		soul.gamble_speed=float(status.get("speed",0))>0
		soul.queue_redraw()
		_positions[id] = member.position
	for soul in souls.get_children():
		if soul.name not in wanted:
			_positions.erase(String(soul.name))
			souls.remove_child(soul)
			soul.queue_free()
	_layout_souls()
func apply_momentum(state: Dictionary, braced_peers: Array = []) -> void:
	_momentum_state = state
	for soul in souls.get_children():
		soul.bracing = int(str(soul.name)) in braced_peers
		soul.queue_redraw()
func apply_nim_frame(state: Dictionary, states: Array, guards: Array) -> void:
	_nim.frame(state,states,guards)
	queue_redraw()
func apply_creator_frame(states: Array, echoes: Dictionary) -> void:
	if BattleJherome.enabled(_attack): _creator.frame(_attack,states,echoes)
func apply_hit_protection(peers: Array) -> void:
	_creator.invulnerable_peers = peers
	for soul in souls.get_children(): soul.hit_invulnerable = int(str(soul.name)) in peers
func apply_puppet_status(peers: Array) -> void:
	for soul in souls.get_children():
		soul.puppet_grab = int(str(soul.name)) in peers
		soul.queue_redraw()
func apply_audience(data: Dictionary, charmed_peers: Array = []) -> void:
	_audience = data
	for soul in souls.get_children():
		soul.charmed = int(str(soul.name)) in charmed_peers
		soul.queue_redraw()
func apply_positions(positions: Dictionary) -> void:
	_positions = positions.duplicate()
	_layout_souls()
func _layout_souls() -> void:
	if not is_node_ready(): return
	var rect := _arena_rect()
	for soul in souls.get_children():
		if _positions.has(String(soul.name)):
			soul.scale = rect.size / BattleModel.ARENA_SIZE
			soul.destination = rect.position + _positions[String(soul.name)] * (rect.size / BattleModel.ARENA_SIZE)
func _draw() -> void:
	var rect := _arena_rect()
	# While resizing, each half-height chamber needs 6 px of gutters and a 1 px inset per edge.
	if rect.size.y <= 16.0: return
	draw_set_transform(_presentation_offset)

	var component := BattleJherome.component(_attack, _visual_attack_elapsed()) if BattleJherome.enabled(_attack) else {}
	var morph := _uses_morph(component)
	if morph:
		var geometry := _morph_geometry()
		var boundary := _screen_polygon(geometry.polygon,rect)
		draw_colored_polygon(boundary, MidnightUI.ARENA)
		boundary.append(boundary[0])
		draw_polyline(boundary,MidnightUI.GOLD if geometry.moving or geometry.warning else MidnightUI.CREAM,2)
		if geometry.moving or geometry.warning:
			for index in range(0,8,2):
				var edge: Vector2 = boundary[index]
				draw_polyline(PackedVector2Array([edge + Vector2(-5,-3),edge,edge + Vector2(4,5),edge + Vector2(8,2)]),Color("b77654"),1)
	else:
		draw_rect(rect.grow(3), Color(MidnightUI.INK, 0.85))
		draw_rect(rect, MidnightUI.ARENA)
		draw_rect(rect.grow(1), MidnightUI.CREAM, false, 2)
		for x in [-1, 1]:
			for y in [-1, 1]:
				var inward := Vector2(-x, -y)
				var corner := rect.get_center() - inward * (rect.size * 0.5 - Vector2.ONE * 4)
				draw_rect(Rect2(corner - Vector2.ONE, Vector2(3, 3)), MidnightUI.GOLD)
				draw_rect(Rect2(corner + Vector2(-x * 4 - 1, 0), Vector2(3, 1)), MidnightUI.GOLD)
				draw_rect(Rect2(corner + Vector2(0, -y * 4 - 1), Vector2(1, 3)), MidnightUI.GOLD)

	_draw_soul_links(rect)
	_draw_flow(rect)
	_draw_resonance(rect)
	_draw_attack(rect, morph)
func set_attack(packet: Dictionary) -> void:
	if BattleIllusions.enabled(packet): illusions.ensure_copies()
	if packet.is_empty():
		clear_attack()
		return

	var current_id := String(_attack.get("attack_id", ""))
	var incoming_id := String(packet.get("attack_id", ""))

	if current_id == incoming_id:
		if _attack.get("params", {}) != packet.get("params", {}):
			_attack = packet.duplicate(true)
			_timeline.update_targets(_attack.params)
			queue_redraw()
		return

	_effects.clear()
	_attack = packet.duplicate(true)
	_timeline.configure(String(_attack.pattern_id), int(_attack.seed), _attack.params)
	set_process(is_visible_in_tree())
	_attack_elapsed = 0.0
	_attack_sync_time_msec = Time.get_ticks_msec()
	_on_resize()


func sync_attack_elapsed(elapsed: float) -> void:
	_attack_elapsed = maxf(0.0, elapsed)
	_attack_sync_time_msec = Time.get_ticks_msec()

	queue_redraw()


func clear_attack() -> void:
	_nim.clear()
	_creator.clear()
	if is_node_ready():
		for soul in souls.get_children(): soul.show()
	apply_puppet_status([])
	apply_hit_protection([])
	$Players/Lance.hide()
	_link_records = []
	if is_node_ready():
		illusions.present({},_arena_rect(),false)
		theatre.present({}, {}, 0, _arena_rect(), {})
		momentum.present({}, {}, 0, _arena_rect(), {})
	_momentum_state = {}
	_audience = {}
	_timeline.clear()
	if _attack.is_empty(): return
	_effects.clear()
	_attack.clear()
	_active_hazard_count = 0
	set_process(false)
	_attack_elapsed = 0.0
	_attack_sync_time_msec = 0
	_on_resize()


func _visual_attack_elapsed() -> float:
	if _attack.is_empty():
		return 0.0

	if _attack_sync_time_msec <= 0:
		return _attack_elapsed

	var since_sync := (
		Time.get_ticks_msec() - _attack_sync_time_msec
	) / 1000.0

	return _attack_elapsed + since_sync
func _process(_delta: float) -> void:
	if BattleLance.enabled(_attack): _clamp_morph_visuals()
	if not _attack.is_empty():
		queue_redraw()
func _arena_scale() -> float:
	var rect := _arena_rect()

	return rect.size.x / BattleModel.ARENA_SIZE.x


func _to_screen(logical_position: Vector2) -> Vector2:
	var rect := _arena_rect()

	return rect.position + (
		logical_position *
		(rect.size / BattleModel.ARENA_SIZE)
	)
func _draw_attack(rect: Rect2, morph: bool) -> void:
	if _attack.is_empty(): return
	var elapsed := _visual_attack_elapsed()
	_effects.begin(_attack, elapsed, fx_theme, _presentation_offset)
	var occupied := rect
	if morph:
		var envelope := BattleArenaMorph.ENVELOPE
		var axis := rect.size / BattleModel.ARENA_SIZE
		occupied = Rect2(rect.position + envelope.position * axis, envelope.size * axis)
	var left := 0.0
	var right := size.x
	if touch_overlay.has_area() and touch_overlay.intersects(Rect2(Vector2.ZERO, size)):
		if touch_overlay.end.x < occupied.position.x: left = touch_overlay.end.x
		elif touch_overlay.position.x > occupied.end.x: right = touch_overlay.position.x
	_effects.draw_flanks(self, occupied, left, right)
	if BattleVital.enabled(_attack):
		var chamber:=_vital.draw(self,rect,_attack,elapsed,_timeline,_positions,_effects)
		_active_hazard_count=_vital.hazard_count
		for soul in souls.get_children(): soul.visible=not chamber
		return
	if BattleNim.enabled(_attack):
		var chamber := _nim.draw(self,rect,_attack,elapsed,_timeline,_positions,_effects)
		_active_hazard_count=_nim.hazard_count
		for soul in souls.get_children(): soul.visible=not chamber
		return
	if BattleLance.enabled(_attack):
		_draw_fracture_attack(rect, elapsed)
		return

	var hazards := _timeline.evaluate(elapsed)
	_active_hazard_count = hazards.size()
	momentum.present(_timeline.momentum_presentation(elapsed),_attack,elapsed,rect,_momentum_state)
	illusions.present(_timeline.illusion_presentation(elapsed),rect,_focused)
	theatre.present(_timeline.theatre_presentation(elapsed),_attack,elapsed,rect,_audience,_focused)

	_render_hazards(rect, hazards)

func _render_hazards(rect: Rect2, hazards: Array, geometry: Dictionary = {}) -> void:
	_effects.field(rect, geometry)
	var peer := multiplayer.get_unique_id()
	# Draw warnings first, so a second windup never obscures a live hit.
	# Keep every illusion together, including the non-damaging copies.
	for live in [false,true]:
		for hazard in hazards:
			var owner := int(hazard.get("for_peer", 0))
			if owner > 0 and owner != peer: continue
			var above: bool = bool(hazard.damaging) or hazard.get("kind","") == "illusion"
			if above == live: _effects.render(self, hazard, _focused)

func _draw_resonance(rect: Rect2) -> void:
	if _attack.is_empty(): return
	var elapsed := _visual_attack_elapsed()
	var parameters: Dictionary = _attack.get("params",{})
	var config := BattleSoulResonance.configuration_at(parameters,elapsed)
	var next := BattleSoulResonance.upcoming(parameters,elapsed)
	var axis_scale := rect.size / BattleModel.ARENA_SIZE
	var mode := int(config.get("mode",0))
	var text := ""
	if not next.is_empty():
		text = "SHIFT > " + BattleSoulResonance.NAMES[int(next.mode)]
		var progress := clampf((elapsed - float(next.at) + 0.8) / 0.8,0,1)
		draw_rect(rect,Color(0.8,0.9,1.0,0.6 * sin(progress * PI)),false,2)
	elif mode != 0: text = BattleSoulResonance.NAMES[mode] + (" ? ACTION toggles S / P" if mode == 2 else " ? LEFT/RIGHT rotate; UP/DOWN ring" if mode == 3 else " ? Follow the marked axis")
	var shown := next if not next.is_empty() else config
	var tracks: Array[Dictionary] = [config]
	if not next.is_empty(): tracks.append(next)
	for index in range(tracks.size()):
		var track: Dictionary = tracks[index]
		var ink := Color(0.5,0.7,0.7,0.8 if index == 0 else 0.35)
		if int(track.get("mode",0)) == BattleSoulResonance.Mode.RAIL:
			var vertical: bool = track.get("axis","horizontal") == "vertical"
			draw_line(rect.position + Vector2(144,5) * axis_scale if vertical else rect.position + Vector2(5,56) * axis_scale,rect.position + Vector2(144,107) * axis_scale if vertical else rect.position + Vector2(283,56) * axis_scale,ink,2 if index == 0 else 1)
		if int(track.get("mode",0)) == BattleSoulResonance.Mode.ORBIT:
			var center := rect.position + BattleSoulResonance.ANCHOR * axis_scale
			for radius in BattleSoulResonance.RADII: draw_arc(center,radius * axis_scale.x,0,TAU,48,ink,1)
			draw_rect(Rect2(center - Vector2(3,3),Vector2(6,6)),ink,false,1)
	if not text.is_empty(): draw_string(ThemeDB.fallback_font,rect.position + Vector2(5,13),text,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x - 10,10,Color("ede5c9"))
	if not next.is_empty() and shown.has("line"):
		draw_string(ThemeDB.fallback_font,rect.position + Vector2(5,26),String(shown.line),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x - 10,10,Color("c3c9d0"))

func _draw_flow_arc(rect: Rect2, center: Vector2, radius: float, begin: float, end: float, color: Color, width: float) -> void:
	# Restrict expanding Janella rings to the actual arena, including letterboxing.
	# Scalar line clipping keeps these away from touch controls without a new viewport.
	var bounds := rect.grow(-width * 0.5)
	if radius <= 0 or not bounds.has_area(): return
	if minf(bounds.size.x, bounds.size.y) > radius * 2 and bounds.grow(-radius).has_point(center):
		draw_arc(center, radius, begin, end, clampi(ceili(radius * 1.5), 16, 64), color, width)
		return
	var lines := PackedVector2Array()
	var previous := center + Vector2.from_angle(begin) * radius
	for index in range(1,65):
		var point := center + Vector2.from_angle(lerpf(begin,end,float(index) / 64)) * radius
		var difference := point - previous
		var first := 0.0
		var last := 1.0
		for axis in range(2):
			if absf(difference[axis]) < 0.001:
				if previous[axis] < bounds.position[axis] or previous[axis] > bounds.end[axis]: last = -1.0
			else:
				var a := (bounds.position[axis] - previous[axis]) / difference[axis]
				var b := (bounds.end[axis] - previous[axis]) / difference[axis]
				first = maxf(first,minf(a,b))
				last = minf(last,maxf(a,b))
		if first <= last:
			lines.append(previous + difference * first)
			lines.append(previous + difference * last)
		previous = point
	if not lines.is_empty(): draw_multiline(lines, color, width)

func _draw_flow(rect: Rect2) -> void:
	if _attack.is_empty(): return
	var params: Dictionary = _attack.get("params",{})
	if not params.has("flow_steps"): return
	var elapsed := _visual_attack_elapsed()
	var scale_factor := rect.size.x / 288.0
	var config := BattleFlowField.configuration(params,elapsed)
	var next := BattleFlowField.upcoming(params,elapsed)
	for row in range(2):
		for column in range(6):
			var point := Vector2(24 + column * 48,30 + row * 52)
			var vector := BattleFlowField.sample(params,elapsed,point)
			if vector.length_squared() < 1: continue
			var direction := vector.normalized()
			var origin := rect.position + (point + direction * fmod(elapsed * 9,8)) * scale_factor
			var end := origin + direction * (7 + vector.length() * 0.15) * scale_factor
			draw_line(origin,end,Color(0.35,0.65,0.65,0.5),scale_factor)
			draw_line(end,end + direction.rotated(2.5) * 4 * scale_factor,Color("729e9b"),scale_factor)
			draw_line(end,end + direction.rotated(-2.5) * 4 * scale_factor,Color("729e9b"),scale_factor)
	if not config.is_empty() and float(config.get("calm_radius",0)) > 0:
		_draw_flow_arc(rect,rect.position + Vector2(config.calm) * scale_factor,float(config.calm_radius) * scale_factor,0,TAU,Color("a5d9c3"),scale_factor)
	if not config.is_empty() and float(config.get("safe_radius",0)) > 0:
		draw_arc(rect.position + Vector2(config.safe) * scale_factor,float(config.safe_radius) * scale_factor,0,TAU,24,Color("a5d9c3"),scale_factor)
	if not next.is_empty():
		var direction: Vector2 = Vector2(next.vector).normalized()
		var origin := rect.position + Vector2(144,9) * scale_factor
		draw_line(origin,origin + direction * 12 * scale_factor,Color("d8b962"),2 * scale_factor)
		draw_line(origin + direction * 12 * scale_factor,origin + direction * 12 * scale_factor + direction.rotated(2.5) * 5 * scale_factor,Color("d8b962"),scale_factor)
		if float(next.get("calm_radius",0)) > 0:
			_draw_flow_arc(rect,rect.position + Vector2(next.calm) * scale_factor,float(next.calm_radius) * scale_factor,0,TAU,Color("d8b962"),scale_factor)

func apply_link_frame(records: Array) -> void:
	_link_records = records
	queue_redraw()

func _living_soul(peer_id: int) -> Node2D:
	var soul := souls.get_node_or_null(str(peer_id)) as Node2D
	return soul if soul != null and soul.alive else null

func _draw_soul_links(rect: Rect2) -> void:
	if _attack.is_empty(): return
	var params: Dictionary = _attack.get("params",{})
	if not params.has("link_steps"): return
	var elapsed := _visual_attack_elapsed()
	var config := BattleSoulLinks.configuration(params,elapsed)
	if config.is_empty(): return
	var scale_factor := rect.size.x / 288.0
	var font := get_theme_default_font()
	var next := BattleSoulLinks.upcoming(params,elapsed)
	if not bool(config.get("active",true)):
		if bool(config.get("farewell",false)):
			var age := elapsed - float(config.at) - 1.3
			if age >= 0 and age <= 1.8:
				for soul in souls.get_children():
					if soul.alive: _draw_flow_arc(rect,soul.position,(6 + age * 18) * scale_factor,0,TAU,Color("d9e4cc"),2 * scale_factor)
		return
	for record in _link_records:
		var a := _living_soul(int(record.a))
		if a == null: continue
		var b := _living_soul(int(record.b))
		if int(record.b) != 0 and b == null: continue
		var point := b.position if b != null else rect.position + BattleSoulLinks.echo_position(config,elapsed,BattleSoulLinks.lane_for(int(record.a),params)) * scale_factor
		var tension := float(record.get("tension",0))
		var critical := tension >= 0.72
		var strained := tension >= 0.35
		var width := (3.0 if critical else 2.0 if strained else 1.0) * scale_factor
		if bool(config.get("climax",false)) and elapsed - float(config.at) >= 8: width += scale_factor
		var tint := Color("e8a693") if critical else Color("d8b962") if strained else Color("8ebfb0")
		if critical:
			for index in range(8):
				if (index + int(elapsed * 6)) % 2 == 0: draw_line(a.position.lerp(point,index / 8.0),a.position.lerp(point,(index + 1) / 8.0),tint,width)
			draw_string(font,(a.position + point) * 0.5 + Vector2(-3,-4) * scale_factor,"!",HORIZONTAL_ALIGNMENT_LEFT,-1,int(14 * scale_factor),tint)
		else:
			draw_line(a.position,point,tint,width)
			if strained: draw_circle((a.position + point) * 0.5,2 * scale_factor,tint)
		if bool(record.get("proximity",false)):
			draw_string(font,(a.position + point) * 0.5 + Vector2(-23,12) * scale_factor,"KEEP SPACE",HORIZONTAL_ALIGNMENT_LEFT,-1,int(9 * scale_factor),tint)
		if float(record.get("burst_until",0)) > elapsed: _draw_flow_arc(rect,(a.position + point) * 0.5,12 * scale_factor,0,TAU,tint,2 * scale_factor)
		if b == null:
			_draw_flow_arc(rect,point,6 * scale_factor,0,TAU,Color("c9d0dd"),scale_factor)
			draw_string(font,point + Vector2(-14,-10) * scale_factor,"ECHO",HORIZONTAL_ALIGNMENT_LEFT,-1,int(9 * scale_factor),Color("c9d0dd"))
	if not next.is_empty() and bool(next.get("active",true)):
		draw_string(font,rect.position + Vector2(106,14) * scale_factor,"LINK SHIFT",HORIZONTAL_ALIGNMENT_LEFT,-1,int(11 * scale_factor),Color("d8b962"))
	if bool(config.get("paths",false)):
		var roster: Array = params.get("link_roster",[])
		for index in range(roster.size()):
			var soul := _living_soul(int(roster[index].peer_id))
			if soul == null: continue
			var lane := 1 if roster.size() == 1 else index
			var x := 112.0 + index % 2 * 64 if config.get("simplified",false) else BattleSoulLinks.lane_center(lane,elapsed - float(config.at),bool(config.get("moving_paths",false)))
			var width := 44.0 if config.get("simplified",false) else 48.0
			var tint := COLORS[int(roster[index].slot) % 4]
			draw_rect(Rect2(rect.position + Vector2(x - width * 0.5,5) * scale_factor,Vector2(width,102) * scale_factor),Color(tint,0.32),false,scale_factor)
			draw_string(font,rect.position + Vector2(x - 3,104) * scale_factor,str(int(roster[index].slot) + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,int(11 * scale_factor),tint)
	if bool(config.get("gather",false)):
		var phase := int((elapsed - float(config.at)) / float(config.get("command_seconds",3.2)))
		var caption := "GATHER" if phase % 2 == 0 else "RELEASE"
		draw_string(font,rect.position + Vector2(116,26) * scale_factor,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,int(12 * scale_factor),Color("dfd6ad"))
		for sign_value in [-1,1]:
			var direction := Vector2(sign_value * (-1 if phase % 2 == 0 else 1),0)
			var start := rect.position + Vector2(144 + sign_value * 45,22) * scale_factor
			var end := start + direction * 12 * scale_factor
			draw_line(start,end,Color("dfd6ad"),2 * scale_factor)
			draw_line(end,end + direction.rotated(2.5) * 5 * scale_factor,Color("dfd6ad"),scale_factor)
			draw_line(end,end + direction.rotated(-2.5) * 5 * scale_factor,Color("dfd6ad"),scale_factor)

func _morph_geometry() -> Dictionary:
	return BattleArenaMorph.sample(_attack.get("params",{}).get("arena_steps",[]),_visual_attack_elapsed())
func _screen_polygon(points: PackedVector2Array, rect: Rect2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points: result.append(rect.position + point * rect.size / BattleModel.ARENA_SIZE)
	return result
func _clamp_morph_visuals() -> void:
	var geometry := _morph_geometry()
	var rect := _arena_rect()
	var factor := rect.size / BattleModel.ARENA_SIZE
	for soul in souls.get_children():
		soul.position = rect.position + BattleArenaMorph.clamp_point((soul.position - rect.position) / factor,geometry,BattleModel.SOUL_RADIUS) * factor
		if _positions.has(String(soul.name)): soul.destination = rect.position + BattleArenaMorph.clamp_point(_positions[String(soul.name)],geometry,BattleModel.SOUL_RADIUS) * factor
func _draw_fracture_attack(rect: Rect2, elapsed: float) -> void:
	if BattleJherome.enabled(_attack):
		$Players/Lance.hide()
		var personal_mode := _creator.draw(self,rect,_attack,elapsed,_timeline,multiplayer.get_unique_id(),_effects)
		_active_hazard_count = _creator.hazard_count
		for soul in souls.get_children(): soul.visible = not personal_mode
		return
	if BattleYhuan.enabled(_attack):
		_draw_puppet_attack(rect, elapsed)
		return
	if BattleYael.enabled(_attack):
		_draw_yael_attack(rect, elapsed)
		return
	var geometry := _morph_geometry()
	_timeline.update_arena(geometry,bool(_attack.params.get("anchor_used",false)))
	var hazards := _timeline.evaluate(elapsed)
	$Players/Lance.show()
	var actor_position: Vector2 = BattleArenaMorph.local_point(Vector2(0.5,0.12),geometry,12)
	for hazard in hazards:
		if hazard.kind in ["fracture_thrust","winged_lunge"] and hazard.damaging:
			actor_position = hazard.center
			break
	$Players/Lance.position = rect.position + actor_position * rect.size / BattleModel.ARENA_SIZE
	$Players/Lance.scale = Vector2.ONE * minf(0.5,rect.size.y / 180)
	$Players/Lance.present_attack(String(_attack.get("pattern_id","")),bool(_attack.get("params",{}).has("segments")))
	$Players/Lance.present_fracture(float(_attack.params.get("pressure",35)),BattleLance.guard_at(_attack,elapsed))
	_active_hazard_count = hazards.size()
	_render_hazards(rect, hazards, geometry)
	for region in geometry.get("blocked_regions",[]):
		var box: Rect2 = region
		var polygon := PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
		var screen := _screen_polygon(polygon,rect)
		draw_colored_polygon(screen,Color("56505a"))
		screen.append(screen[0])
		draw_polyline(screen,Color("d5c4ad"),2)
	var anchors := BattleLance.anchor_positions(geometry)
	for index in range(anchors.size()):
		var at: Vector2 = rect.position + anchors[index] * rect.size / BattleModel.ARENA_SIZE
		draw_arc(at,8,0,TAU,16,Color("665f58") if index in _attack.params.get("anchors_used",[]) else Color("96d4cb"),2)
		draw_string(ThemeDB.fallback_font,at + Vector2(-3,3),"A",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color.WHITE)

func apply_fracture_status(fractured: Array, slowed: Array) -> void:
	for soul in souls.get_children():
		soul.fractured_guard = int(str(soul.name)) in fractured
		soul.fracture_slow = int(str(soul.name)) in slowed
		soul.queue_redraw()

func _draw_yael_attack(rect: Rect2, elapsed: float) -> void:
	$Players/Lance.hide()
	var geometry := _morph_geometry()
	_timeline.update_arena(geometry)
	var hazards := _timeline.evaluate(elapsed)
	_active_hazard_count = hazards.size()
	var factor := rect.size / BattleModel.ARENA_SIZE
	var field := BattleYael.environment(_attack,elapsed,geometry.bounds.get_center(),geometry)
	var cue := String(field.get("cue",""))
	var phase := ""
	for step in _attack.params.get("void_phases",[]):
		if elapsed >= float(step.at): phase = String(step.name)
	if not phase.is_empty(): cue = phase + " | " + cue
	if not cue.is_empty(): draw_string(ThemeDB.fallback_font,rect.position + Vector2(4,-5),cue,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("d3bcf4"))
	if cue.contains("GRAVITY"):
		var core: Vector2 = rect.position + Vector2(field.get("center",geometry.bounds.get_center())) * factor
		var core_radius := 18.0 if field.get("collapse",false) else 8.0
		draw_circle(core,core_radius * factor.x,Color("090714"))
		draw_arc(core,(core_radius + 3) * factor.x,0,TAU,24,Color("bd8ce0"),2)
		draw_arc(core,65 * factor.x,0,TAU,32,Color("655b83"),1)
		var direction: Vector2 = field.get("flow",Vector2.ZERO)
		if direction.length() > 0:
			var tip := rect.position + Vector2(20,20)
			draw_line(tip,tip + direction.normalized() * 13,Color("c6bcde"),2)
	for h in hazards:
		var center: Vector2 = rect.position + Vector2(h.center) * factor
		if h.shape == "portal":
			var exit: Vector2 = rect.position + Vector2(h.exit) * factor
			for at in [center,exit]:
				draw_arc(at,8 * factor.x,0,TAU,16,Color("a4d9df"),2)
				draw_string(ThemeDB.fallback_font,at + Vector2(-2,3),str(int(h.pair) + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color.WHITE)
			draw_dashed_line(center,exit,Color("574a75"),1,5)
			var direction: Vector2 = h.get("exit_direction",Vector2.DOWN)
			draw_line(exit,exit + direction * 18 * factor,Color("c6e9eb"),2)
			continue
		if h.kind == "shockwave" and not h.damaging:
			var direction := Vector2.from_angle(float(h.gap_angle))
			var safe := BattleArenaMorph.clamp_point(Vector2(h.center) + direction * 65,geometry,10)
			draw_dashed_line(center,rect.position + safe * factor,Color("d1ecd9"),2,4)
	_render_hazards(rect, hazards, geometry)

func _draw_puppet_attack(rect: Rect2, elapsed: float) -> void:
	$Players/Lance.hide()
	var geometry := _morph_geometry()
	_timeline.update_arena(geometry)
	var hazards := _timeline.evaluate(elapsed)
	_active_hazard_count = hazards.size()
	var factor := rect.size / BattleModel.ARENA_SIZE
	var phase := BattleYhuan.phase(_attack,elapsed)
	if not phase.is_empty(): draw_string(ThemeDB.fallback_font,rect.position + Vector2(4,-5),phase,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("b6d9e8"))
	for region in geometry.get("blocked_regions",[]):
		draw_rect(Rect2(rect.position + region.position * factor,region.size * factor),Color("718da9"),false,2)
	# Preview blockers and destination edges before a contraction, not after projection.
	for step in _attack.params.get("arena_steps",[]):
		if elapsed < float(step.at) - float(step.warning) or elapsed >= float(step.at): continue
		var preview := _screen_polygon(BattleArenaMorph.polygon(step),rect)
		preview.append(preview[0])
		draw_polyline(preview,Color("b1c9df"),1)
		for region in step.get("blocked_regions",[]):
			var extent: Vector2 = step.size
			var box := Rect2(Vector2(step.center) - extent * 0.5 + region.position * extent,region.size * extent)
			draw_rect(Rect2(rect.position + box.position * factor,box.size * factor),Color("a0b9d1"),false,1)
	# Corner strings visibly tighten before the existing morph changes geometry.
	for vertex in geometry.polygon:
		var tip := rect.position + Vector2(vertex) * factor
		draw_line(Vector2(tip.x,rect.position.y - 12),tip,Color("56728c"),1)
	if phase == "FORCED DANCE":
		for soul in souls.get_children():
			if soul.alive: draw_line(Vector2(soul.position.x,rect.position.y - 8),soul.position,Color("8faac9"),1)
		for slot in range(4):
			var target := BattleArenaMorph.local_point(Vector2(0.22 + (slot % 2) * 0.56,0.3 + (slot / 2) * 0.4),geometry,18)
			var point := rect.position + target * factor
			draw_arc(point,8,0,TAU,12,Color("b4c9ea"),1)
			draw_string(ThemeDB.fallback_font,point + Vector2(-2,3),str(slot + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color.WHITE)
	if phase != "THE LAST STRING":
		var knots := BattleYhuan.knot_positions(geometry)
		for index in range(knots.size()):
			if index in _attack.params.get("knots_used",[]): continue
			var point := rect.position + knots[index] * factor
			draw_arc(point,7,0,TAU,8,Color("d3e8bc"),2)
			draw_line(point - Vector2(3,3),point + Vector2(3,3),Color.WHITE,1)
			draw_string(ThemeDB.fallback_font,point + Vector2(-12,-10),"ACTION",HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("d3e8bc"))
	# Dim only the stage, before drawing hazards. Silhouettes and warnings remain bright.
	for light in hazards:
		if light.shape != "spotlight": continue
		for y in range(floori(geometry.bounds.position.y),ceili(geometry.bounds.end.y),12):
			for x in range(floori(geometry.bounds.position.x),ceili(geometry.bounds.end.x),16):
				var uv := Vector2(x + 8,y + 6)
				if uv.distance_to(light.center) > float(light.radius):
					draw_rect(Rect2(rect.position + Vector2(x,y) * factor,Vector2(16,12) * factor),Color(0.01,0.02,0.05,0.48))
		draw_arc(rect.position + Vector2(light.center) * factor,float(light.radius) * factor.x,0,TAU,24,Color("b7d4e5"),1)
		break
	_render_hazards(rect, hazards, geometry)
	var music_params: Dictionary = _attack.params
	var music_time := elapsed
	for segment in _attack.params.get("segments",[]):
		if segment.pattern == "broken_music_box" and elapsed >= float(segment.offset) and elapsed < float(segment.until):
			music_params = segment.params
			music_time -= float(segment.offset)
			break
	if String(music_params.get("pattern",_attack.get("pattern_id",""))) == "broken_music_box":
		var beat := posmod(floori((music_time - float(music_params.get("start_delay",0.8))) / maxf(0.36,float(music_params.get("interval",0.8)))),4)
		draw_string(ThemeDB.fallback_font,rect.position + Vector2(rect.size.x - 78,-5),"1  2+2  --  4 : " + str(beat + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("c2d8e9"))

func apply_vital_frame(value: Dictionary) -> void:
	_vital.frame=value
	queue_redraw()
