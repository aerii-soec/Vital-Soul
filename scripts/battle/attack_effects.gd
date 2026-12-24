class_name BattleAttackFX
extends RefCounted
## Uses the renderer's current hazard sample. Artwork is the only visible attack.
## No second timeline, RNG, spawned nodes or hit tests. Samples retain no packets.
const Motion := BattleAttackMarks.Motion
const MARKS := BattleAttackMarks.MARKS
const DETAIL_LIMIT := 40
const TRACK_LIMIT := 20
const FLIGHT_LIMIT := 10
const BURST_LIMIT := 6
const WARNING := Color("ffcc73")
# Final sequences can run several different attacks at once. Only use a source
# hint when its segment is active. Shared kinds inherit the current component.
const SOURCES := {
	"plate":"plate_drop", "landing_warning":"plate_drop", "tray":"rolling_servings", "table":"table_rush",
	"scan":"scanline", "component":"loose_components", "component_warning":"loose_components",
	"grid":"calibration_grid", "diagnostic":"diagnostic_sweep", "phase_barrier":"phase_break",
	"relay_packet":"relay_rail", "echo":"echo_cross", "bass_beat":"bass_drop",
	"spotlight":"spotlight", "tentacle_slam":"tentacle_mix", "tentacle":"tentacle_mix",
	"beat_grid":"eight_track_grid", "waveform":"waveform", "current_pulse":"gentle_current",
	"flow_ripple":"ripple_path", "drift_orb":"drift_orbs", "undertow_edge":"undertow", "still_wave":"still_point",
	"thread_pulse":"mothers_thread", "burden_primary":"shared_burden", "burden_echo":"shared_burden",
	"path_pressure":"separate_paths", "memory_flower":"memory_bloom", "memory_echo":"memory_bloom",
	"gather_wall":"gather_release", "release_circle":"gather_release",
	"feather":"feather_fan", "hypnotic_feather":"charm_parade", "stage_light":"spotlight_sweep",
	"gaze_zone":"eyes_on_me", "iron_rush":"iron_rush", "ground_wave":"groundbreaker",
	"horn_wedge":"horn_lock", "breaking_strike":"breaking_line", "fracture_thrust":"fracture_thrust",
	"winged_lunge":"winged_lunge", "wing_wind":"winged_lunge", "shatter_wave":"shatter_drive",
	"stone_impale":"stone_impale", "molten_ground":"molten_fracture", "rupture_spiral":"rupture_spiral",
	"moon":"lazy_orbit", "inward_star":"gravity_nap", "portal_star":"cant_be_bothered",
	"dream":"dream_drizzle", "dream_star":"dream_drizzle", "meteor":"accidental_apocalypse",
	"tear":"porcelain_tears", "porcelain":"porcelain_tears", "porcelain_echo":"porcelain_tears",
	"puppet_grasp":"desperate_grasp", "shadow_echo":"forgotten_audience", "spotlight_wave":"empty_stage",
	"gear":"broken_music_box", "gear_repeat":"broken_music_box", "string_cut":"puppets_lament",
	"track_ink":"creator_racetrack", "ink_slash":"inkstroke_barrage", "page":"unfinished_manuscript",
	"paragraph":"corrupted_paragraph", "decree_ink":"authors_decree", "echo_ink":"echoes_of_the_written",
	"redaction_ink":"redacted_reality", "glyph":"the_final_sentence", "period_wave":"the_final_sentence",
	"nim_crescent":"nim_moonveil_waltz", "nim_thread":"nim_soulbound_threads", "nim_core":"nim_the_convergence",
	"nim_echo":"nim_echoes_of_vital", "nim_overlap":"nim_shattered_reflection",
	"vital_template":"vital_original_shape", "vital_dead_region":"vital_dead_world",
	"vital_memory":"vital_memory_tide", "vital_connection":"vital_heart_of_veyra",
}

class Sample:
	var kind: String
	var point: Vector2
	var peer: int
	var live := false
	var used := false
	var flash := 0.0
	var tail := Vector2.ZERO

const I := BattleAttackArt.Icon
const S := BattleAttackArt.Surface
var _marks := BattleAttackMarks.new()
var _before: Array[Sample] = []
var _after: Array[Sample] = []
var _previous := 0
var _tracked := 0
var _details := 0
var _time := -1.0
var _delta := 0.0
var _main := ""
var _second := ""
var _stage_at := 0.0
var _active: Array[String] = []
var _final := false
var _ink := Color.WHITE
var _polygon := PackedVector2Array()
var _bounds: Rect2
var _blockers: Array = []
var _scale: Vector2
var _origin: Vector2
var _theme: BattleFXTheme
var _offset: Vector2
var _flights := 0
var _bursts := 0
var _art := BattleAttackArt.new()
var _drawn := 0
# Audio observes the same visible batches as the local player. A negative
# count is a telegraph only. No private targets or extra timeline evaluations.
var sound_groups: Dictionary[String, int] = {}
var _reticle_sheet := PixelSheet.new(&"lock-on-reticle")

func _init() -> void:
	for i in range(TRACK_LIMIT):
		_before.append(Sample.new())
		_after.append(Sample.new())

func clear() -> void:
	_time = -1.0
	_theme = null
	_main = ""
	_second = ""
	_active.clear()
	_tracked = 0
	sound_groups.clear()
	_previous = 0
	_polygon = PackedVector2Array()
	_blockers = []

func begin(packet: Dictionary, elapsed: float, theme: BattleFXTheme, offset := Vector2.ZERO) -> void:
	_delta = elapsed - _time
	_time = elapsed
	_theme = theme
	_offset = offset
	_flights = 0
	_bursts = 0
	_drawn = 0
	_details = 0
	_previous = _tracked if _delta >= 0.0 and _delta < 0.1 else 0
	_tracked = 0
	sound_groups.clear()
	var old := _before
	_before = _after
	_after = old
	_ink = theme.ink if theme != null else Color.WHITE
	_main = String(packet.pattern_id)
	_stage_at = 0.0
	_second = ""
	_active.clear()
	_final = _main == "boss_final_sequence"
	if _final:
		for part in packet.params.get("segments", []):
			if elapsed < float(part.offset) or elapsed >= float(part.until): continue
			var pattern := String(part.pattern)
			if not MARKS.has(pattern): continue
			_active.append(pattern)
			if float(part.offset) >= _stage_at:
				if _main != "boss_final_sequence" and pattern != _main: _second = _main
				_main = pattern
				_stage_at = float(part.offset)
			elif pattern != _main: _second = pattern
	if not MARKS.has(_main): _main = ""

func field(rect: Rect2, geometry: Dictionary = {}) -> void:
	# Rebind when a personal chamber changes the logical-to-screen transform.
	_origin = rect.position
	_scale = rect.size / BattleModel.ARENA_SIZE
	_bounds = rect.grow(-1)
	_polygon = geometry.get("polygon", PackedVector2Array())
	_blockers = geometry.get("blocked_regions", [])
	if not _polygon.is_empty():
		var bounds: Rect2 = geometry.bounds
		_bounds = Rect2(_origin + bounds.position * _scale, bounds.size * _scale).grow(-1)

	var screen := PackedVector2Array()
	for vertex in _polygon: screen.append(_origin + vertex * _scale)
	_art.field(_bounds, screen)

func _inside(at: Vector2, pad: float) -> bool:
	if minf(_bounds.size.x, _bounds.size.y) <= pad * 2: return false
	if not _bounds.grow(-pad).has_point(at): return false
	if _polygon.is_empty(): return true
	var logical := (at - _origin) / _scale
	var inset := pad / minf(_scale.x, _scale.y)
	for box: Rect2 in _blockers:
		if box.grow(inset).has_point(logical): return false
	for i in range(_polygon.size()):
		var a := _polygon[i]
		var edge := _polygon[(i + 1) % _polygon.size()] - a
		if edge.cross(logical - a) < edge.length() * inset: return false
	return true

func draw_flanks(canvas: Control, occupied: Rect2, left: float, right: float) -> void:
	# Keep both sides of a morph and either possible joystick position free.
	if _main.is_empty(): return
	var age := _time - _stage_at
	var release := 1.0 - smoothstep(0.05, 0.86, age)
	if release <= 0.0 and not _final: return
	for side in [-1, 1]:
		var free: float = occupied.position.x - left if side < 0 else right - occupied.end.x
		if free < 34: continue
		var id := _second if side > 0 and not _second.is_empty() else _main
		var accent: Color = MARKS[id][1]
		var quiet := id in ["vital_no_connection", "vital_dead_pulse", "vital_final_refusal", "vital_five_end"]
		if quiet: accent = Color("ada6b2")
		else: accent = accent.lerp(_ink, 0.35)
		var offset := minf(free * 0.5, 30.0 + 7.0 * release)
		var center := Vector2(occupied.get_center().x + side * (occupied.size.x * 0.5 + offset), occupied.get_center().y).round()
		var alpha := (0.48 + 0.52 * release) if _final else release
		var size := minf(free - 10, 26.0 if _final else 20.0)
		if quiet:
			_marks.draw(canvas, id, center, 2, Color(accent, 0.52))
			continue
		if release > 0.0 and _theme != null:
			var cast := _theme.cast
			var zoom := minf(1, (2 * offset - 4) / maxf(cast.cell.x,cast.cell.y))
			var pivot := center + (cast.pivot - cast.cell * 0.5) * zoom
			cast.draw_progress(canvas, age / 0.86, pivot, zoom, Color(1,1,1,0.8))
		BattleAttackArt.icon(canvas, MARKS[id][3], center, size, _time, Color(1,1,1,alpha))
		for sign_y in [-1, 1]:
			var at := center + Vector2(0, sign_y * roundf(size * 0.5 + 8 + 5 * release))
			if sign_y > 0: _marks.draw(canvas, id, at, 1, Color(accent, alpha))
			else: draw_diamond(canvas, at, Color(accent, alpha * 0.85))
			if _final:
				var drift := fposmod(age * 0.82 + (0.5 if sign_y > 0 else 0.0), 1.0)
				var spark := center + Vector2(side * (size * 0.5 + 1), sign_y * drift * 30.0)
				BattleAttackArt.icon(canvas, I.STAR, spark, 6, _time, Color(accent,1.0-drift))

func draw_diamond(canvas: CanvasItem, at: Vector2, color: Color) -> void:
	BattleAttackArt.icon(canvas, I.STAR, at, 7, _time, color)

func _pattern_for(kind: String) -> String:
	if _active.size() > 1:
		var source: String = SOURCES.get(kind, "")
		if source in _active: return source
	return _main

func render(canvas: CanvasItem, h: Dictionary, focused := false) -> void:
	if _main.is_empty(): return
	var kind := String(h.get("kind", ""))
	if h.shape == "spotlight" or h.shape == "portal": return # Arena cues, handled alongside their controls.
	var id := _pattern_for(kind)
	var style: Array = MARKS[id]
	var icon: int = BattleAttackArt.OBJECTS.get(kind,style[3])
	var surface: int = BattleAttackArt.MATERIALS.get(kind,style[4])
	var peer := int(h.get("for_peer", 0))
	var point := _origin + Vector2(h.center) * _scale
	var helper := kind in ["mercy_opening", "book_erased", "parried", "golden_period", "vital_assist", "nim_released", "frozen_dream"] or bool(h.get("harmless",false))
	var faded := peer < 0 or bool(h.get("route_erased",false))
	var live := bool(h.get("damaging", true))
	# James's fakes carry every motion and color cue of the real copy until Focus.
	if kind == "illusion":
		# Use the shared schedule, never the private real-copy damage bit.
		live = _time - _stage_at >= float(h.get("at",0)) + float(h.get("warning",0))
		if focused and h.get("illusion_fake",false): faded = true
	if not faded and not helper:
		if live: sound_groups[id] = maxi(0, sound_groups.get(id, 0)) + 1
		elif not sound_groups.has(id): sound_groups[id] = -1
	var detailed := _details < DETAIL_LIMIT and not faded and not helper
	if detailed: _details += 1
	_drawn += 1
	_art.warning = not live and not helper and not faded
	var tint := Color.WHITE
	if _art.warning: tint.a = 0.66 + 0.15 * sin(_time * 8)
	if helper: tint = Color(0.74,1.0,0.94,0.72)
	if faded: tint = Color(0.71,0.83,1.0,0.22)
	var radius := float(h.get("radius",0)) * minf(_scale.x,_scale.y)
	match String(h.shape):
		"circle":
			if kind == "iron_rush" and not live:
				var origin := _origin + Vector2(h.origin) * _scale
				var end := _origin + Vector2(h.end) * _scale
				_art.ribbon(canvas, S.IRON, origin, end, 5, _time, tint, -80)
				_caption(canvas,origin.lerp(end,0.5),str(h.order))
				return
			if kind == "book_erased": icon = I.PAGE
			if kind == "golden_period": icon = I.PRISM
			if kind == "parried": icon = I.WING
			if kind == "dream" and helper: icon = I.CLOUD
			if kind == "illusion" and h.get("route_erased", false): detailed = false
			_ball(canvas,h,kind,point,radius,icon,style,tint,live,detailed)
		"rect":
			var extent := Vector2(h.size) * _scale
			var box := Rect2(point - extent * 0.5, extent)
			if box.intersects(_bounds):
				_lane(canvas,box,h,kind,surface,tint,live,detailed)
		"segment":
			var end := _origin + Vector2(h.end) * _scale
			var width := maxf(1.0, float(h.get("thickness",3)) * minf(_scale.x,_scale.y))
			_strand(canvas,point,end,width,kind,surface,tint,live,detailed)
		"arc_ring", "orbital_arc", "ring", "sector":
			_wave(canvas,h,kind,point,surface,tint,live,detailed)
	if kind == "illusion" and focused: _caption(canvas,point,"X" if faded else "+")
	if kind == "breaking_strike": _caption(canvas,point,str(h.order))
	if kind == "shadow_echo": _caption(canvas,point,"+")
	if kind in ["gaze_burst","gaze_retake"]: _caption(canvas,point,"!")

func _caption(canvas: CanvasItem, pos: Vector2, message: String) -> void:
	if not _inside(pos,7): return
	var at := pos + Vector2(-3,4)
	canvas.draw_string_outline(ThemeDB.fallback_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,11,3,Color("171320"))
	canvas.draw_string(ThemeDB.fallback_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)

func _ball(canvas: CanvasItem, h: Dictionary, kind: String, at: Vector2, radius: float, icon: int, style: Array, tint: Color, live: bool, detailed: bool) -> void:
	if not _bounds.grow(radius).has_point(at): return
	var size := maxf(4, radius * 2.0)
	if detailed:
		var trace := _sample(at, int(h.get("for_peer",0)), kind, live)
		if trace != null and live:
			if not _flight(canvas, trace, radius): _tail(canvas, trace, style[0], style[1], radius)
			if trace.flash > 0: _impact(canvas, at, radius, trace.flash)
		if not live and radius >= 7:
			_tell(canvas, at, radius, kind)
	if kind == "book_closing": size *= 0.8
	if kind in ["book","book_closing"]: size = maxf(size, 14.0 * _scale.y)
	if kind == "dream" and h.get("harmless",false):
		_caption(canvas, at + Vector2(0,-radius-2),"z")
	if kind == "hypnotic_feather":
		_art.projectile(canvas,I.FEATHER,"",at,size,_time,tint)
		size *= 0.68
	_art.projectile(canvas,icon,kind,at,size,_time,tint)
	if detailed and live and radius >= 11:
		var shimmer := at + Vector2(cos(_time*4),sin(_time*4))*radius*0.68
		_art.projectile(canvas,I.STAR,"",shimmer,minf(7,radius*0.48),_time,Color(1,1,1,0.94))

func _tell(canvas: CanvasItem, at: Vector2, radius: float, kind: String) -> void:
	if _bursts >= BURST_LIMIT: return
	_bursts += 1
	if kind=="diagnostic":
		var box := Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2)
		_art.sheet(canvas,_reticle_sheet,box,_time,Color.WHITE)
		return
	for i in range(3):
		var angle := _time * 2.8 + i * TAU / 3
		var pos := at + Vector2.from_angle(angle) * (radius - 2)
		_art.projectile(canvas,I.STAR,"",pos,5,_time,Color.WHITE)

func _impact(canvas: CanvasItem, at: Vector2, radius: float, strength: float) -> void:
	if _theme == null or _bursts >= BURST_LIMIT: return
	var burst := _theme.impact
	var side := minf(48, radius*2)
	var size := burst.cell * (side / maxf(burst.cell.x, burst.cell.y))
	var time := (1.0 - strength) * (burst.count - 1) * burst.seconds
	_art.sheet(canvas,burst,Rect2(at - size * 0.5,size),time,Color.WHITE)
	_bursts += 1

func _lane(canvas: CanvasItem, box: Rect2, h: Dictionary, kind: String, surface: int, tint: Color, live: bool, detailed: bool) -> void:
	var tall := box.size.y > box.size.x
	var breadth := minf(box.size.x, box.size.y)
	var length := maxf(box.size.x, box.size.y)
	var center := box.get_center()
	var along := Vector2.DOWN if tall else Vector2.RIGHT
	var across := along.orthogonal()
	var a := center - along * length * 0.5
	var b := center + along * length * 0.5
	var reverse := bool(h.get("reverse",false))
	if kind == "tentacle":
		var tip_from_end := box.end.y >= _bounds.end.y if tall else box.end.x >= _bounds.end.x
		_art.scene(canvas,S.SUCKER,box,_time,tint,tall,tip_from_end)
	elif kind == "landing_warning":
		# The drifting cutlery and a ghost dish describe the entire drop path.
		for j in range(3):
			var p := fposmod(_time*0.94 + j/3.0,1.0)
			var pos := Vector2(center.x,lerpf(box.position.y,box.end.y,p))
			var size := minf(24, box.size.x*0.75)
			if minf(box.size.x, box.size.y) > size and box.grow(-size*0.5).has_point(pos):
				_art.projectile(canvas,I.PLATE,"plate",pos,size,_time,tint)
		_edge_sparks(canvas,a,b,breadth)
	elif kind == "lane_warning":
		var width := minf(box.size.x,box.size.y*2.1)
		var extent := Vector2(width,box.size.y)
		var projection := Rect2(center - extent*0.5,extent)
		_art.scene(canvas,surface,projection,_time,tint)
		_edge_sparks(canvas,a,b,breadth)
	elif kind in ["table","tray"]:
		_art.scene(canvas,surface,box,_time,tint)
	elif kind == "component_warning":
		_art.projectile(canvas,I.NUT,"component",center,breadth,_time,tint)
	elif kind == "stage_light":
		_art.projectile(canvas,I.BULB,"spotlight",center,breadth,_time,tint)
	elif kind == "vital_assist":
		_art.projectile(canvas,I.WING,"",center,breadth,_time,tint)
	elif kind == "vital_template":
		var part := BattleAttackArt.Wall.TORSO if h.size.x > 15 else BattleAttackArt.Wall.LEG
		_art.wall(canvas,part,box,_time,tint)
	elif kind == "glyph":
		_art.scene(canvas,S.PAPER,box,_time,tint)
	elif int(h.get("phase_kind",0)) == 1:
		# The hollow polarity stays hollow. Two independent strands replace
		# the old rectangular border and hatching without closing the center.
		for sign_dir in [-1,1]:
			var shift: Vector2 = across * sign_dir * breadth * 0.32
			_art.ribbon(canvas,S.VOLT,a+shift,b+shift,breadth*0.32,_time,tint,sign_dir*55)
	elif kind in ["winged_lunge","fracture_thrust"]:
		var head := a if reverse else b
		var tail := b if reverse else a
		_art.ribbon(canvas,S.LANCE,tail,head,breadth,_time,tint,-108)
		var point := head.move_toward(tail,breadth*0.5)
		_art.projectile(canvas,I.WING if kind=="winged_lunge" else I.BLADE,"",point,breadth,_time,tint)
	elif kind in ["scan","echo","waveform","phase_barrier","breaking_strike","nim_will","vital_will"] or length > breadth*4.2:
		_art.ribbon(canvas,surface,a,b,breadth,_time,tint)
		if live and detailed and _theme != null and _theme.lane != null and kind in ["scan","echo","phase_barrier"]:
			_art.sheet(canvas,_theme.lane,box,_time,tint,tall)
	elif kind == "molten_ground" and live and _theme != null and _theme.lane != null:
		_art.sheet(canvas,_theme.lane,box,_time,tint)
	else:
		_art.scene(canvas,surface,box,_time,tint)
	if detailed and not live and kind not in ["lane_warning","landing_warning","component_warning"]:
		_edge_sparks(canvas,a,b,breadth)

func _edge_sparks(canvas: CanvasItem, a: Vector2, b: Vector2, width: float) -> void:
	var spread := a.direction_to(b).orthogonal() * maxf(0,width * 0.5 - 3)
	for side in [-1,1]:
		for i in range(3):
			var f := 0.05 + 0.90 * fposmod(_time * 0.8 + i/3.0 + 0.13 * side,1)
			_art.projectile(canvas,I.STAR,"",a.lerp(b,f)+spread*side,minf(7,width),_time,Color.WHITE)

func _strand(canvas: CanvasItem, a: Vector2, b: Vector2, width: float, kind: String, surface: int, tint: Color, live: bool, detailed: bool) -> void:
	var flowing := kind in ["aim","ink_slash","track_ink","mercy_opening"]
	var strings := kind in ["string_cut","last_string","grasp_warning"]
	if flowing: surface = S.INK
	if strings: surface = S.PORCELAIN
	var size := maxf(3.2, width + 0.8) if live else maxf(2.6,width*0.9)
	_art.ribbon(canvas,surface,a,b,size,_time,tint,-56 if flowing else 34)
	if not detailed or a.distance_squared_to(b) < 625: return
	# Moving nibs follow ink strokes. Wooden knots crawl down the puppet threads.
	var count := 2 if strings else 1
	for i in range(count):
		var t := fposmod(0.64*_time + float(i)/count, 1)
		var pos := a.lerp(b, lerpf(0.04,0.96,t))
		var icon := I.NIB if flowing else I.GEAR if strings else I.SPARK if surface==S.VOLT else I.SHARD if surface==S.VOID else I.STAR
		_art.projectile(canvas,icon,"",pos,9 if flowing else 6,_time,tint)

func _wave(canvas: CanvasItem, h: Dictionary, kind: String, point: Vector2, surface: int, tint: Color, live: bool, detailed: bool) -> void:
	var radius := float(h.radius)
	var extent := _scale * radius
	var r := minf(extent.x,extent.y)
	if r < 1: return
	var start := 0.0
	var span := TAU
	if h.shape == "arc_ring":
		start = float(h.gap_angle) + float(h.gap_width)*0.5
		span -= float(h.gap_width)
	elif h.shape in ["orbital_arc","sector"]:
		start = float(h.start_angle)
		span = float(h.span)
	var width := maxf(3.5,float(h.get("thickness",4))*minf(_scale.x,_scale.y))
	if kind in ["memory_flower","memory_echo"]: surface = S.VINE
	if kind == "meteor": surface = S.LAVA
	if kind == "heartbreak": surface = S.PORCELAIN
	if h.shape == "sector":
		_art.sweep(canvas,kind=="rupture_spiral",point,extent,start,span,_time,tint)
		return
	_art.arc(canvas,surface,point,extent,width,start,span,_time,tint)
	if not detailed or span*r<28 or width<3: return
	var count := clampi(floori(span*r/28),1,10)
	var icon: int = BattleAttackArt.OBJECTS.get(kind,MARKS[_pattern_for(kind)][3])
	var size := minf(10,maxf(5,width+2))
	var inset := size/r
	if 2*inset>span: return
	for i in range(count):
		var u := fposmod(_time * (0.14 if live else 0.06) + float(i)/count,1.0)
		var angle := start+inset+u*(span-2*inset)
		var pos := point + Vector2.from_angle(angle)*extent
		if _inside(pos, size*0.5): BattleAttackArt.icon(canvas,icon,pos,size,_time,tint)

func _flight(canvas: CanvasItem, sample: Sample, radius: float) -> bool:
	if _theme == null or _theme.flight == null or _flights >= FLIGHT_LIMIT: return false
	if sample.tail.length_squared() < 14.0 or radius > 20: return false
	var sheet := _theme.flight
	var direction := -sample.tail.normalized()
	# The source pivot is the projectile head. Limit the tail to a short path
	# behind it and keep the whole rotated frame inside this player's chamber.
	var zoom := minf(clampf(radius * 1.8 / sheet.cell.y, 0.24, 0.6), (radius + 18.0) / sheet.pivot.x)
	var mid := sample.point + direction * (sheet.cell.x * 0.5 - sheet.pivot.x) * zoom
	if not _inside(mid, sheet.cell.length() * zoom * 0.5 + 1): return false
	var frame := floori(_time / sheet.seconds) % sheet.count
	canvas.draw_set_transform((sample.point + _offset).round(), direction.angle())
	sheet.draw(canvas, frame, Vector2.ZERO, zoom, Color(1,1,1,0.82))
	canvas.draw_set_transform(_offset)
	_flights += 1
	return true

func _sample(at: Vector2, peer: int, kind: String, live: bool) -> Sample:
	if _tracked >= TRACK_LIMIT: return null
	var now := _after[_tracked]
	_tracked += 1
	now.used = false
	now.point = at
	now.peer = peer
	now.kind = kind
	now.live = live
	now.tail = Vector2.ZERO
	now.flash = 0.0
	# Scratch records change identity when their siblings expire. Track only a
	# short, observed displacement within the same kind and player chamber.
	var closest: Sample
	var best := pow(minf(18.0, _delta * 400.0 + 2.0), 2)
	for i in range(_previous):
		var prev := _before[i]
		if prev.used or prev.kind != kind or prev.peer != peer: continue
		var distance := prev.point.distance_squared_to(at)
		if distance >= best: continue
		closest = prev
		best = distance
	if closest != null:
		closest.used = true
		now.flash = 1.0 if live and not closest.live else maxf(0, closest.flash - _delta * 6.0)
		if live and closest.live:
			var step := closest.point - at
			if step.dot(closest.tail) >= 0:
				now.tail = (step + closest.tail * maxf(0, 1.0 - _delta * 8.0)).limit_length(17)
	return now

func _tail(canvas: CanvasItem, trace: Sample, motion: int, ink: Color, radius: float) -> void:
	if trace.tail.length_squared() < 2: return
	var start := trace.point + trace.tail.normalized() * radius * 0.76
	var normal := trace.tail.normalized().orthogonal()
	var icon := I.STAR
	match motion:
		Motion.CINDER: icon = I.EMBER
		Motion.BOLT: icon = I.SPARK
		Motion.RIPPLE: icon = I.BEAD
		Motion.PETAL: icon = I.FLOWER
		Motion.PAGE: icon = I.NIB
		Motion.SHARD: icon = I.GEM
	for i in range(1,4):
		var p := start + trace.tail*(i/3.0) + normal*sin(i*2+_time*7)*1.75
		if _inside(p,4): BattleAttackArt.icon(canvas,icon,p,7-i,_time,Color(ink,0.47 - i*0.11))
