extends Control
const SOUL: PackedScene = preload("res://scenes/battle/soul.tscn")
const COLORS: Array[Color] = [Color(0.95, 0.7, 0.3), Color(0.3, 0.8, 0.9), Color(0.7, 0.5, 0.9), Color(0.5, 0.85, 0.5)]
var _attack: Dictionary = {}
var _attack_elapsed: float = 0.0
var _attack_sync_time_msec: int = 0
var _positions: Dictionary = {}
var _link_records: Array = []
var _creator := BattleCreatorPresentation.new()
var _nim := BattleNimPresentation.new()
var _vital := BattleVitalPresentation.new()
var _timeline := BattleAttackPatterns.Timeline.new()
var _active_hazard_count: int = 0
var touch_reserved_width: float = 0.0
var touch_reserved_left: float = 0.0
var _presentation_offset := Vector2.ZERO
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
	_layout_souls()
	queue_redraw()

func set_battle_visible(enabled: bool) -> void:
	set_process(enabled and not _attack.is_empty())
	for soul in souls.get_children(): soul.set_process(enabled and not soul.position.is_equal_approx(soul.destination))
func _arena_rect() -> Rect2:
	var available := Vector2(maxf(1, size.x - touch_reserved_width), size.y)
	var scale_factor := maxf(0.01, minf((available.x - 8) / BattleModel.ARENA_SIZE.x, (available.y - 8) / BattleModel.ARENA_SIZE.y))
	var creator_component := BattleJherome.component(_attack,_visual_attack_elapsed()) if BattleJherome.enabled(_attack) else {}
	if BattleLance.enabled(_attack) and creator_component.get("pattern","") != "creator_trials":
		scale_factor = maxf(0.01,minf((available.x - 8) / BattleArenaMorph.ENVELOPE.size.x,(available.y - 8) / BattleArenaMorph.ENVELOPE.size.y))
	var extent := BattleModel.ARENA_SIZE * scale_factor
	var origin := Vector2(touch_reserved_left,0) + (available - extent) * 0.5
	if creator_component.get("pattern","") == "creator_racetrack" and _positions.has(str(multiplayer.get_unique_id())):
		var local: Vector2 = _positions[str(multiplayer.get_unique_id())]
		origin += ((Vector2(130,56) - local) * 0.08).clamp(Vector2(-4,-3),Vector2(4,3)) * scale_factor
	return Rect2(origin.round(),extent)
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
		soul.show_feedback(int(member.health), hp_cap, int(status.get("guard", 0)))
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
	draw_set_transform(_presentation_offset)
	var rect := _arena_rect()

	if BattleLance.enabled(_attack):
		var geometry := _morph_geometry()
		var boundary := _screen_polygon(geometry.polygon,rect)
		draw_colored_polygon(boundary,Color("090b12"))
		boundary.append(boundary[0])
		draw_polyline(boundary,Color("edb771") if geometry.moving or geometry.warning else Color("9a9aa2"),2)
		if geometry.moving or geometry.warning:
			for index in range(0,8,2):
				var edge: Vector2 = boundary[index]
				draw_polyline(PackedVector2Array([edge + Vector2(-5,-3),edge,edge + Vector2(4,5),edge + Vector2(8,2)]),Color("b77654"),1)
	else:
		draw_rect(rect,Color("090b12"))
		draw_rect(rect,Color("9a9aa2"),false,2)

	_draw_soul_links(rect)
	_draw_flow(rect)
	_draw_resonance(rect)
	_draw_attack(rect)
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

	_attack = packet.duplicate(true)
	_timeline.configure(String(_attack.pattern_id), int(_attack.seed), _attack.params)
	set_process(is_visible_in_tree())
	_attack_elapsed = 0.0
	_attack_sync_time_msec = Time.get_ticks_msec()

	queue_redraw()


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
	_attack.clear()
	_active_hazard_count = 0
	set_process(false)
	_attack_elapsed = 0.0
	_attack_sync_time_msec = 0

	queue_redraw()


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
func _draw_attack(rect: Rect2) -> void:
	if BattleVital.enabled(_attack):
		var chamber:=_vital.draw(self,rect,_attack,_visual_attack_elapsed(),_timeline,_positions)
		_active_hazard_count=_vital.hazard_count
		for soul in souls.get_children(): soul.visible=not chamber
		return
	if BattleNim.enabled(_attack):
		var chamber := _nim.draw(self,rect,_attack,_visual_attack_elapsed(),_timeline,_positions)
		_active_hazard_count=_nim.hazard_count
		for soul in souls.get_children(): soul.visible=not chamber
		return
	if BattleLance.enabled(_attack):
		_draw_fracture_attack(rect)
		return
	if _attack.is_empty():
		return

	var elapsed := _visual_attack_elapsed()

	var hazards := _timeline.evaluate(elapsed)
	_active_hazard_count = hazards.size()
	momentum.present(_timeline.momentum_presentation(elapsed),_attack,elapsed,rect,_momentum_state)
	illusions.present(_timeline.illusion_presentation(elapsed),rect,_focused)
	theatre.present(_timeline.theatre_presentation(elapsed),_attack,elapsed,rect,_audience,_focused)

	var scale_factor := rect.size.x / BattleModel.ARENA_SIZE.x
	var axis_scale := rect.size / BattleModel.ARENA_SIZE

	for hazard in hazards:
		if String(hazard.get("kind","")) in ["iron_rush","ground_wave","horn_wedge","breaking_strike","trial_crack"]:
			_draw_momentum_hazard(rect,hazard,axis_scale,scale_factor)
			continue
		if String(hazard.get("kind","")) in ["feather","hypnotic_feather","stage_light","gaze_zone","gaze_burst","gaze_retake"]:
			var point: Vector2 = rect.position + Vector2(hazard.center) * axis_scale
			var ink := Color("e7cbdc") if bool(hazard.damaging) else Color(0.95,0.76,0.40,0.5)
			if hazard.shape == "rect":
				var box := Rect2(point - Vector2(hazard.size) * axis_scale * 0.5,Vector2(hazard.size) * axis_scale).intersection(rect.grow(-1))
				if box.has_area():
					draw_rect(box,Color(ink,0.32) if bool(hazard.damaging) else Color(ink,0.1))
					draw_rect(box,ink,false,2)
			elif String(hazard.kind) in ["feather","hypnotic_feather"]:
				if rect.grow(-6 * scale_factor).has_point(point):
					draw_line(point - Vector2(2,5) * scale_factor,point + Vector2(2,5) * scale_factor,ink,2 * scale_factor)
					for barb in [-3,0,3]: draw_line(point + Vector2(0,barb) * scale_factor,point + Vector2(4,barb - 3) * scale_factor,ink,scale_factor)
					if hazard.get("hypnotic",false): _draw_flow_arc(rect,point,5 * scale_factor,0,PI * 1.5,ink,scale_factor)
			else:
				_draw_flow_arc(rect,point,float(hazard.radius) * scale_factor,0,TAU,ink,2 * scale_factor)
				if rect.grow(-4).has_point(point): draw_string(ThemeDB.fallback_font,point + Vector2(-3,4),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,12,ink)
			continue
		if String(hazard.get("kind","")) == "illusion":
			var point: Vector2 = rect.position + Vector2(hazard.center) * axis_scale
			var fake := bool(hazard.get("illusion_fake",false)) or bool(hazard.get("route_erased",false))
			var ink := Color(0.85,0.75,0.60,0.22 if fake and _focused else 0.8)
			if hazard.get("route_erased",false): ink = Color(0.65,0.8,0.9,0.22)
			if hazard.shape == "rect":
				var box := Rect2(point - Vector2(hazard.size) * axis_scale * 0.5,Vector2(hazard.size) * axis_scale).intersection(rect.grow(-1))
				if box.has_area(): draw_rect(box,ink,false,2)
			else: _draw_flow_arc(rect,point,float(hazard.radius) * scale_factor,0,TAU,ink,2)
			if _focused and rect.grow(-8).has_point(point): draw_string(ThemeDB.fallback_font,point + Vector2(-4,4),"X" if fake else "+",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
			continue
		if int(hazard.get("for_peer",0)) > 0 and int(hazard.for_peer) != multiplayer.get_unique_id(): continue
		var damaging := bool(
			hazard.get("damaging", true)
		)

		var color := (
			Color(1.0, 0.25, 0.2, 0.85)
			if damaging
			else Color(1.0, 0.75, 0.2, 0.35)
		)

		match String(hazard.shape):
			"circle":
				if String(hazard.get("kind","")) in ["current_pulse","drift_orb","thread_pulse","burden_primary","burden_echo","release_circle"]:
					var center: Vector2 = rect.position + hazard.center * axis_scale
					_draw_flow_arc(rect,center,float(hazard.radius) * scale_factor,0,TAU,color,2 * scale_factor)
					if rect.grow(-scale_factor).has_point(center): draw_circle(center,scale_factor,color)
					continue
				draw_circle(
					rect.position + hazard.center * axis_scale,
					float(hazard.radius) * scale_factor,
					color
				)

				if String(hazard.get("kind","")) in ["bass_beat","spotlight","tentacle_slam"]:
					var center: Vector2 = rect.position + hazard.center * axis_scale
					draw_arc(center,float(hazard.radius) * scale_factor,0,TAU,20,Color("eed9aa"),2)
					if String(hazard.kind) == "tentacle_slam":
						draw_rect(Rect2(center - Vector2(4,8) * scale_factor,Vector2(8,16) * scale_factor),Color("b990bb"),damaging,1)
						for dot in range(3): draw_circle(center + Vector2(0,-4 + dot * 4) * scale_factor,1.5 * scale_factor,Color("edcbd9"))
					if String(hazard.kind) == "bass_beat": draw_rect(Rect2(center - Vector2(3,3),Vector2(6,6)),Color("eed9aa"),false,1)
					else:
						draw_line(center - Vector2(5,0),center + Vector2(5,0),Color("eed9aa"),1)
						draw_line(center - Vector2(0,5),center + Vector2(0,5),Color("eed9aa"),1)
				if String(hazard.get("kind", "")) == "component":
					var center: Vector2 = rect.position + hazard.center * axis_scale
					draw_line(center - Vector2(3, 0) * scale_factor, center + Vector2(3, 0) * scale_factor, Color("dbdccb"), 1)
					draw_line(center - Vector2(0, 3) * scale_factor, center + Vector2(0, 3) * scale_factor, Color("dbdccb"), 1)
				if String(hazard.get("kind", "")) == "plate":
					draw_arc(rect.position + hazard.center * axis_scale, float(hazard.radius) * scale_factor, 0, TAU, 16, Color("f3e8cf"), 1)

			"rect":
				var box := Rect2(rect.position + (hazard.center - hazard.size * 0.5) * axis_scale, hazard.size * axis_scale)
				box = box.intersection(rect)
				if box.size.x <= 0 or box.size.y <= 0: continue
				var kind := String(hazard.get("kind", ""))
				if kind == "tentacle":
					draw_rect(box,Color("9872a3") if damaging else color)
					draw_rect(box,Color("d3adc5"),false,2)
					for dot in range(4,int(maxf(box.size.x,box.size.y)),8):
						draw_circle(box.position + (Vector2(dot,box.size.y * 0.5) if box.size.x >= box.size.y else Vector2(box.size.x * 0.5,dot)),2,Color("d3adc5"))
				elif kind == "beat_grid":
					draw_rect(box,Color("af8d55") if damaging else color)
					draw_rect(box,Color("e7d4a3"),false,1)
					draw_line(box.position + Vector2(0,box.size.y * 0.5),box.position + Vector2(box.size.x,box.size.y * 0.5),Color("e7d4a3"),1)
				elif int(hazard.get("phase_kind",0)) == 1:
					draw_rect(box,Color("e7d6ef") if damaging else Color("d8b962"),false,2)
					for offset in range(2,int(box.size.x),7):
						draw_line(box.position + Vector2(offset,0),box.position + Vector2(offset,box.size.y),Color("a395b1"),1)
				elif damaging:
					draw_rect(box, Color("80d0d3") if kind == "scan" else Color("aa8dbd") if kind == "grid" else Color("9d7951") if kind == "table" else Color("d2c6a3"))
					draw_rect(box, Color("ebdcc0"), false, 1)
				else:
					draw_rect(box, color)
					draw_rect(box, Color("d8b962"), false, 1)
					if kind == "landing_warning": draw_circle(box.position + Vector2(box.size.x * 0.5, box.size.y - 6), 3, Color("d8b962"))
			"arc_ring", "orbital_arc":
				var start := float(hazard.get("start_angle",0)) if hazard.shape == "orbital_arc" else float(hazard.gap_angle) + float(hazard.gap_width) * 0.5
				var end := start + float(hazard.span) if hazard.shape == "orbital_arc" else start + TAU - float(hazard.gap_width)
				if String(hazard.get("kind","")) in ["flow_ripple","memory_flower","memory_echo"]:
					_draw_flow_arc(rect,rect.position + hazard.center * axis_scale,float(hazard.radius) * scale_factor,start,end,color,float(hazard.thickness) * scale_factor)
					if String(hazard.kind) == "memory_flower":
						for petal in range(8):
							var angle := petal * TAU / 8
							if absf(wrapf(angle - float(hazard.gap_angle),-PI,PI)) < float(hazard.gap_width) * 0.5: continue
							var point := rect.position + (Vector2(hazard.center) + Vector2.from_angle(angle) * float(hazard.radius)) * axis_scale
							if rect.grow(-3 * scale_factor).has_point(point): draw_circle(point,1.5 * scale_factor,Color("d1c29b"))
					continue
				draw_arc(rect.position + hazard.center * axis_scale,float(hazard.radius) * scale_factor,start,end,48,color,float(hazard.thickness) * scale_factor)
			"ring":
				draw_arc(
					rect.position + hazard.center * axis_scale,
					float(hazard.radius) * scale_factor,
					0.0,
					TAU,
					48,
					color,
					maxf(
						1.0,
						float(hazard.thickness) *
						scale_factor
					)
				)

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
		if first <= last: draw_line(previous + difference * first,previous + difference * last,color,width)
		previous = point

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

func _draw_momentum_hazard(rect: Rect2, hazard: Dictionary, axis: Vector2, factor: float) -> void:
	var point: Vector2 = rect.position + Vector2(hazard.center) * axis
	var ink := Color("dfc6a0") if hazard.damaging else Color(0.95,0.66,0.35,0.65)
	if hazard.kind == "iron_rush":
		if not hazard.damaging:
			var origin: Vector2 = rect.position + Vector2(hazard.origin) * axis
			var end: Vector2 = rect.position + Vector2(hazard.end) * axis
			_draw_trial_line(rect,origin,end,ink,2)
			var caption := origin.lerp(end,0.5)
			if rect.grow(-10).has_point(caption): draw_string(ThemeDB.fallback_font,caption,str(hazard.order),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
		elif rect.grow(-2).has_point(point):
			_draw_flow_arc(rect,point,float(hazard.radius) * factor,0,TAU,ink,2)
			for trail in range(1,5):
				var previous: Vector2 = point - Vector2(hazard.direction) * trail * 6 * factor
				if rect.grow(-2).has_point(previous): draw_rect(Rect2(previous - Vector2(1,1),Vector2(2,2)),Color(ink,0.6))
	elif hazard.shape == "sector":
		var radius := float(hazard.radius) * factor
		_draw_flow_arc(rect,point,radius,float(hazard.start_angle),float(hazard.start_angle) + float(hazard.span),ink,3)
		for angle in [float(hazard.start_angle),float(hazard.start_angle) + float(hazard.span)]: _draw_trial_line(rect,point,point + Vector2.from_angle(angle) * radius,ink,2)
	elif hazard.shape == "arc_ring": _draw_flow_arc(rect,point,float(hazard.radius) * factor,float(hazard.gap_angle) + float(hazard.gap_width) * 0.5,float(hazard.gap_angle) + TAU - float(hazard.gap_width) * 0.5,ink,float(hazard.thickness) * factor)
	else:
		var box := Rect2(point - Vector2(hazard.size) * axis * 0.5,Vector2(hazard.size) * axis).intersection(rect.grow(-1))
		if box.has_area():
			draw_rect(box,Color(ink,0.3) if hazard.damaging else Color(ink,0.1))
			draw_rect(box,ink,false,2)
			if hazard.kind == "breaking_strike": draw_string(ThemeDB.fallback_font,box.get_center(),str(hazard.order),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
func _draw_trial_line(rect: Rect2, start: Vector2, end: Vector2, ink: Color, width: float) -> void:
	for step in range(32):
		var a := start.lerp(end,step / 32.0)
		var b := start.lerp(end,(step + 1) / 32.0)
		if rect.has_point(a) and rect.has_point(b): draw_line(a,b,ink,width)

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
func _draw_fracture_attack(rect: Rect2) -> void:
	if BattleJherome.enabled(_attack):
		$Players/Lance.hide()
		var elapsed := _visual_attack_elapsed()
		var personal_mode := _creator.draw(self,rect,_attack,elapsed,_timeline,multiplayer.get_unique_id())
		_active_hazard_count = _creator.hazard_count
		for soul in souls.get_children(): soul.visible = not personal_mode
		return
	if BattleYhuan.enabled(_attack):
		_draw_puppet_attack(rect)
		return
	if BattleYael.enabled(_attack):
		_draw_yael_attack(rect)
		return
	var geometry := _morph_geometry()
	_timeline.update_arena(geometry,bool(_attack.params.get("anchor_used",false)))
	var hazards := _timeline.evaluate(_visual_attack_elapsed())
	$Players/Lance.show()
	var actor_position: Vector2 = BattleArenaMorph.local_point(Vector2(0.5,0.12),geometry,12)
	for hazard in hazards:
		if hazard.kind in ["fracture_thrust","winged_lunge"] and hazard.damaging:
			actor_position = hazard.center
			break
	$Players/Lance.position = rect.position + actor_position * rect.size / BattleModel.ARENA_SIZE
	$Players/Lance.scale = Vector2.ONE * minf(0.5,rect.size.y / 180)
	$Players/Lance.present_attack(String(_attack.get("pattern_id","")),bool(_attack.get("params",{}).has("segments")))
	$Players/Lance.present_fracture(float(_attack.params.get("pressure",35)),BattleLance.guard_at(_attack,_visual_attack_elapsed()))
	_active_hazard_count = hazards.size()
	for hazard in hazards:
		var points := PackedVector2Array()
		var center: Vector2 = hazard.center
		match String(hazard.shape):
			"rect":
				var half: Vector2 = Vector2(hazard.size) * 0.5
				points = PackedVector2Array([center - half,center + Vector2(half.x,-half.y),center + half,center + Vector2(-half.x,half.y)])
			"circle":
				for index in range(24): points.append(center + Vector2.from_angle(index * TAU / 24) * float(hazard.radius))
			"sector":
				points.append(center)
				for index in range(17): points.append(center + Vector2.from_angle(float(hazard.start_angle) + float(hazard.span) * index / 16) * float(hazard.radius))
			"arc_ring":
				var start := float(hazard.gap_angle) + float(hazard.gap_width) * 0.5
				var span := TAU - float(hazard.gap_width)
				for index in range(33): points.append(center + Vector2.from_angle(start + span * index / 32) * (float(hazard.radius) + float(hazard.thickness) * 0.5))
				for index in range(32,-1,-1): points.append(center + Vector2.from_angle(start + span * index / 32) * maxf(0,float(hazard.radius) - float(hazard.thickness) * 0.5))
		var color := Color("cf5c37") if hazard.damaging else Color("c4a269")
		for clipped in Geometry2D.intersect_polygons(points,geometry.polygon):
			if clipped.size() < 3: continue
			var screen := _screen_polygon(clipped,rect)
			if hazard.damaging: draw_colored_polygon(screen,Color(color,0.8))
			screen.append(screen[0])
			draw_polyline(screen,color,1)
		if hazard.kind in ["fracture_thrust","winged_lunge"] and not hazard.damaging:
			var bounds: Rect2 = geometry.bounds
			var entry: Vector2 = hazard.center
			var direction := Vector2.DOWN if hazard.vertical else Vector2.RIGHT
			if hazard.reverse: direction = -direction
			if hazard.vertical: entry.y = bounds.end.y - 10 if hazard.reverse else bounds.position.y + 10
			else: entry.x = bounds.end.x - 10 if hazard.reverse else bounds.position.x + 10
			entry = BattleArenaMorph.clamp_point(entry,geometry,8)
			var side := direction.orthogonal()
			var arrow := PackedVector2Array([entry + direction * 5,entry - direction * 4 + side * 4,entry - direction * 4 - side * 4])
			draw_colored_polygon(_screen_polygon(arrow,rect),color)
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

func _draw_yael_attack(rect: Rect2) -> void:
	$Players/Lance.hide()
	var geometry := _morph_geometry()
	var elapsed := _visual_attack_elapsed()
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
		var points := PackedVector2Array()
		var origin: Vector2 = h.center
		if h.kind == "shockwave" and not h.damaging:
			var direction := Vector2.from_angle(float(h.gap_angle))
			var safe := BattleArenaMorph.clamp_point(origin + direction * 65,geometry,10)
			draw_dashed_line(center,rect.position + safe * factor,Color("d1ecd9"),2,4)
		var ink := Color("e1b0ed") if h.damaging else Color("9eb8dc")
		if h.kind == "dream" and h.get("harmless",false): ink = Color("708c95")
		if h.shape == "arc_ring":
			var angle := float(h.gap_angle) + float(h.gap_width) * 0.5
			for i in range(33): points.append(origin + Vector2.from_angle(angle + (TAU - float(h.gap_width)) * i / 32) * (float(h.radius) + float(h.thickness) * 0.5))
			for i in range(32,-1,-1): points.append(origin + Vector2.from_angle(angle + (TAU - float(h.gap_width)) * i / 32) * maxf(0,float(h.radius) - float(h.thickness) * 0.5))
		else:
			for i in range(16): points.append(origin + Vector2.from_angle(i * TAU / 16) * float(h.radius))
		for clipped in Geometry2D.intersect_polygons(points,geometry.polygon):
			if clipped.size() < 3: continue
			var screen := _screen_polygon(clipped,rect)
			if h.damaging: draw_colored_polygon(screen,Color(ink,0.78))
			screen.append(screen[0])
			draw_polyline(screen,ink,1)
		if h.kind == "dream":
			# Quiet square pillow versus visibly flickering star: readable without color.
			if h.get("harmless",false): draw_rect(Rect2(center - Vector2(3,2),Vector2(6,4)),ink,false,1)
			else:
				draw_line(center - Vector2(3,0),center + Vector2(3,0),ink,1)
				draw_line(center - Vector2(0,3),center + Vector2(0,3),ink,1)

func _draw_puppet_attack(rect: Rect2) -> void:
	$Players/Lance.hide()
	var geometry := _morph_geometry()
	var elapsed := _visual_attack_elapsed()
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
	for h in hazards:
		if h.shape == "spotlight": continue
		var ink := Color("9fd3f1") if h.damaging else Color("647e9b")
		var center := rect.position + Vector2(h.center) * factor
		if h.shape == "segment":
			# Clip line to convex arena so the warning and hit geometry occupy its interior.
			for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([h.center,h.end]),geometry.polygon):
				if line.size() < 2: continue
				if h.damaging: draw_line(rect.position + line[0] * factor,rect.position + line[-1] * factor,ink,3 * factor.x)
				else: draw_dashed_line(rect.position + line[0] * factor,rect.position + line[-1] * factor,ink,1,4)
			continue
		var points := PackedVector2Array()
		if h.shape == "arc_ring":
			var angle := float(h.gap_angle) + float(h.gap_width) * 0.5
			for i in range(33): points.append(Vector2(h.center) + Vector2.from_angle(angle + (TAU - float(h.gap_width)) * i / 32) * (float(h.radius) + 1.5))
			for i in range(32,-1,-1): points.append(Vector2(h.center) + Vector2.from_angle(angle + (TAU - float(h.gap_width)) * i / 32) * maxf(0,float(h.radius) - 1.5))
		else:
			for i in range(16): points.append(Vector2(h.center) + Vector2.from_angle(i * TAU / 16) * float(h.radius))
		for clipped in Geometry2D.intersect_polygons(points,geometry.polygon):
			if clipped.size() < 3: continue
			var screen := _screen_polygon(clipped,rect)
			if h.damaging: draw_colored_polygon(screen,Color(ink,0.85))
			screen.append(screen[0])
			draw_polyline(screen,ink,1)
		if h.kind == "shadow_echo": draw_string(ThemeDB.fallback_font,center + Vector2(-3,3),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,10,ink)
		if h.kind == "puppet_grasp":
			for finger in range(3): draw_line(center + Vector2(-5 + finger * 4,-4),center + Vector2(-5 + finger * 4,5),ink,1)
		if h.kind in ["gear","gear_repeat"]: draw_arc(center,7,0,TAU,8,ink,1)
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
