class_name BattleAttackArt
extends RefCounted
## Only textured pixels and their alpha are drawn. Rectangles and polygons below
## are UVs and clipping masks. None is painted as an attack or a backing.
const SPRITES := preload("res://art/effects/battle/attack_sprites.png")
const PROPS := preload("res://art/effects/battle/attack_props.png")
const FIELDS := preload("res://art/effects/battle/attack_fields.png")
const RIBBONS := preload("res://art/effects/battle/attack_ribbons.png")
const WARN_SPRITES := preload("res://art/effects/battle/warn_sprites.png")
const WARN_PROPS := preload("res://art/effects/battle/warn_props.png")
const WARN_FIELDS := preload("res://art/effects/battle/warn_fields.png")
const WARN_RIBBONS := preload("res://art/effects/battle/warn_ribbons.png")
const WALLS := preload("res://art/effects/battle/attack_walls.png")
const WARN_WALLS := preload("res://art/effects/battle/warn_walls.png")
const SWEEPS := preload("res://art/effects/battle/attack_sweeps.png")
const WARN_SWEEPS := preload("res://art/effects/battle/warn_sweeps.png")
const SWEEP_SIZE := Vector2(64,80)
const WALL_SIZE := Vector2(48,80)
const ICON_SIZE := 13
const ICON_FRAMES := 4
const FIELD_SIZE := Vector2(96,48)
const FIELD_FRAMES := 6
const PROP_SIZE := Vector2(32,32)
const PROP_FRAMES := 8
const THREAD_HEIGHT := 20
const THREAD_REPEAT := 48
const THREAD_SPAN := 192
const BIG := {
	"plate":0, "component":1, "diagnostic":2, "bass_beat":3,
	"spotlight":4, "tentacle_slam":5, "iron_rush":6, "release_circle":7,
	"book":8, "gear":9, "gear_repeat":9, "meteor":10, "shadow_echo":11,
	"burden_primary":12, "gaze_zone":13, "gaze_burst":13, "gaze_retake":13,
	"puppet_grasp":14, "stone_impale":15,
}
enum Icon {
	PLATE, CLOCHE, POT, CHIP, NUT, OPTIC, SPEAKER, VINYL,
	NOTE, BULB, BUBBLE, FLOWER, ROSE, HEART, FOX, MIRROR,
	FEATHER, EYE, HORN, ROCK, SPIKE, FIRE, MOON, STAR,
	CLOUD, TEAR, PUPPET, GHOST, GEAR, NIB, PAGE, BOOK,
	INK, GEM, PRISM, SHARD, VOID, BROKEN, WING, SPARK,
	BLADE, CROWN, LOTUS, COIL, BELL, BOLT, EMBER, BEAD,
}

enum Surface {
	CROCKERY, LINEN, OAK, CIRCUIT,
	SENSOR, VOLT, SOUND, BEAT,
	SUCKER, WATER, VINE, TWINE,
	MIRAGE, STAGE, IRON, LAVA,
	LANCE, DREAM, PORCELAIN, PAPER,
	INK, VEIL, CRYSTAL, VOID,
}

enum Wall {
	BEAT, WATER, VINE, TWINE, MIRAGE, STAGE, CIRCUIT, SENSOR,
	VEIL, VOID, CRYSTAL, PAPER, TORSO, LEG, BLADE, FIRE, INK,
}
const UPRIGHT := {
	Surface.BEAT: Wall.BEAT, Surface.WATER: Wall.WATER, Surface.VINE: Wall.VINE,
	Surface.TWINE: Wall.TWINE, Surface.MIRAGE: Wall.MIRAGE, Surface.STAGE: Wall.STAGE,
	Surface.CIRCUIT: Wall.CIRCUIT, Surface.SENSOR: Wall.SENSOR, Surface.VEIL: Wall.VEIL,
	Surface.VOID: Wall.VOID, Surface.CRYSTAL: Wall.CRYSTAL, Surface.PAPER: Wall.PAPER,
	Surface.LANCE: Wall.BLADE, Surface.LAVA: Wall.FIRE, Surface.INK: Wall.INK,
}

# Multipart patterns can include several distinct objects in the same frame.
const OBJECTS := {
	"plate": Icon.PLATE, "tray": Icon.CLOCHE, "table": Icon.POT,
	"component": Icon.NUT, "diagnostic": Icon.OPTIC, "relay_packet": Icon.BOLT,
	"bass_beat": Icon.VINYL, "spotlight": Icon.BULB, "tentacle_slam": Icon.COIL,
	"burden_primary": Icon.HEART, "burden_echo": Icon.ROSE, "thread_pulse": Icon.LOTUS,
	"memory_flower": Icon.FLOWER, "memory_echo": Icon.ROSE,
	"feather": Icon.FEATHER, "hypnotic_feather": Icon.EYE, "gaze_zone": Icon.EYE,
	"gaze_burst": Icon.EYE, "gaze_retake": Icon.EYE, "iron_rush": Icon.HORN,
	"stone_impale": Icon.SPIKE, "fracture_pursuit": Icon.EMBER, "wing_wind": Icon.WING,
	"moon": Icon.MOON, "dream": Icon.STAR, "dream_star": Icon.STAR, "portal_star": Icon.GEM,
	"inward_star": Icon.STAR, "meteor": Icon.ROCK, "dream_mark": Icon.CLOUD,
	"tear": Icon.TEAR, "porcelain": Icon.GEM, "porcelain_echo": Icon.TEAR,
	"shadow_echo": Icon.GHOST, "gear": Icon.GEAR, "gear_repeat": Icon.GEAR,
	"puppet_grasp": Icon.PUPPET, "puppet_target": Icon.COIL,
	"book": Icon.BOOK, "book_closing": Icon.BOOK, "page": Icon.PAGE, "page_fragment": Icon.PAGE,
	"aimed_ink": Icon.INK, "decree_ink": Icon.CROWN, "reverse_ink": Icon.NIB,
	"nim_will": Icon.BLADE, "nim_heart": Icon.HEART, "nim_mind": Icon.GEM,
	"nim_spark": Icon.SPARK, "nim_moon": Icon.MOON, "nim_orbit": Icon.STAR,
	"nim_core": Icon.PRISM, "nim_overlap": Icon.MIRROR,
	"vital_memory_core": Icon.HEART, "vital_will": Icon.BLADE, "vital_repulsion": Icon.VOID,
}
const MATERIALS := {
	"table": Surface.OAK, "tray": Surface.LINEN, "scan": Surface.CIRCUIT,
	"grid": Surface.SENSOR, "phase_barrier": Surface.VOLT, "relay_packet": Surface.CIRCUIT,
	"waveform": Surface.SOUND, "tentacle": Surface.SUCKER, "beat_grid": Surface.BEAT,
	"path_pressure": Surface.TWINE, "gather_wall": Surface.VINE, "trial_crack": Surface.IRON,
	"molten_ground": Surface.LAVA, "winged_lunge": Surface.LANCE, "fracture_thrust": Surface.LANCE,
	"paragraph": Surface.PAPER, "vital_dead_region": Surface.VOID,
}

var warning := false
var _clip := Rect2()
var _boundary := PackedVector2Array()

func field(clip: Rect2, polygon: PackedVector2Array) -> void:
	_clip = clip
	_boundary = polygon

static func _icon_uv(id: int, time: float) -> Rect2:
	var frame := posmod(floori(time * 9.0), ICON_FRAMES)
	var origin := Vector2(id % 8, floori(id / 8.0) * ICON_FRAMES + frame) * ICON_SIZE
	return Rect2(origin, Vector2.ONE * ICON_SIZE)

static func icon(canvas: CanvasItem, id: int, center: Vector2, diameter: float, time: float, tint := Color.WHITE) -> void:
	var side := floorf(diameter)
	var target := Rect2((center - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side)
	canvas.draw_texture_rect_region(SPRITES, target, _icon_uv(id, time), tint)

func projectile(canvas: CanvasItem, id: int, kind: String, center: Vector2, diameter: float, time: float, tint: Color) -> void:
	var side := maxi(3, roundi(diameter))
	var target := Rect2((center - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side)
	if BIG.has(kind) and side >= 14:
		var frame := posmod(floori(time * (14.0 if kind == "plate" else 10.0)), 2 if warning else PROP_FRAMES)
		var source := Rect2(Vector2(frame, BIG[kind]) * PROP_SIZE, PROP_SIZE)
		_region(canvas, WARN_PROPS if warning else PROPS, target, source, tint)
	else:
		_region(canvas, WARN_SPRITES if warning else SPRITES, target, _icon_uv(id, time), tint)

func scene(canvas: CanvasItem, id: int, target: Rect2, time: float, tint: Color, transpose := false, flip := false) -> void:
	if not transpose and UPRIGHT.has(id) and target.size.y > target.size.x * 0.92:
		wall(canvas, UPRIGHT[id], target, time, tint)
		return
	var frame := posmod(floori(time * 10), 2 if warning else FIELD_FRAMES)
	var source := Rect2(Vector2(frame, id) * FIELD_SIZE, FIELD_SIZE)
	_region(canvas, WARN_FIELDS if warning else FIELDS, target, source, tint, transpose, flip)

func wall(canvas: CanvasItem, id: int, target: Rect2, time: float, tint: Color) -> void:
	# Very narrow lanes grow in sections. Each has its own animation phase.
	var sections := 1 if id in [Wall.TORSO, Wall.LEG] else clampi(roundi(target.size.y / (target.size.x * 1.72)), 1, 4)
	var section := target
	section.size.y /= sections
	for i in range(sections):
		section.position.y = target.position.y + i * section.size.y
		var frame := posmod(floori(time * (5 if warning else 10)) + i, 2 if warning else FIELD_FRAMES)
		var source := Rect2(Vector2(frame, id) * WALL_SIZE, WALL_SIZE)
		_region(canvas, WARN_WALLS if warning else WALLS, section, source, tint)

func sheet(canvas: CanvasItem, clip: PixelSheet, target: Rect2, time: float, tint: Color, transpose := false) -> void:
	var frame := posmod(floori(time / clip.seconds), clip.count)
	var source := Rect2(Vector2(frame % clip.columns, floori(float(frame) / clip.columns)) * clip.cell, clip.cell)
	_region(canvas, clip.texture, target, source, tint, transpose)

func _region(canvas: CanvasItem, texture: Texture2D, target: Rect2, source: Rect2, tint: Color, transpose := false, flip := false) -> void:
	# Always crop the UVs of incoming/outgoing props. Scaling the visible piece
	# would make a cart compress or a plate appear to shrink at the arena wall.
	var visible := target.intersection(_clip)
	if not visible.has_area(): return
	var a := (visible.position - target.position) / target.size
	var b := visible.size / target.size
	if not transpose and not flip and _encloses(visible):
		var uv := Rect2(source.position + a * source.size, b * source.size)
		canvas.draw_texture_rect_region(texture, visible, uv, tint)
		return
	var quad := _corners(visible)
	var pieces := _crop(quad)
	for part in pieces:
		if part.size() < 3: continue
		var uv := PackedVector2Array()
		for pt in part:
			var p := (pt - target.position) / target.size
			if transpose: p = Vector2(p.y,p.x)
			if flip: p.x = 1.0 - p.x
			uv.append((source.position + p * source.size) / texture.get_size())
		_paint(canvas,part,tint,uv,texture)

func _encloses(rect: Rect2) -> bool:
	# Small projectiles inside a convex morph can use the same one-quad path
	# as the fixed arena. Only an edge crossing needs a polygon intersection.
	for i in range(_boundary.size()):
		var a := _boundary[i]
		var edge := _boundary[(i+1) % _boundary.size()] - a
		var corner := Vector2(rect.end.x if edge.y>0 else rect.position.x, rect.end.y if edge.x<0 else rect.position.y)
		if edge.cross(corner-a) < 0: return false
	return true

static func _paint(canvas: CanvasItem, points: PackedVector2Array, tint: Color, uv: PackedVector2Array, texture: Texture2D) -> void:
	# Tangent clips can yield a zero-area sliver with three or more vertices.
	# Submit the successful triangulation once, avoiding invalid canvas commands.
	var triangles := Geometry2D.triangulate_polygon(points)
	if triangles.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points,
		PackedColorArray([tint]), uv, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())

static func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x,rect.position.y), rect.end, Vector2(rect.position.x,rect.end.y)])

func _crop(points: PackedVector2Array) -> Array[PackedVector2Array]:
	if not _boundary.is_empty(): return Geometry2D.intersect_polygons(points, _boundary)
	for p in points:
		if p.x < _clip.position.x or p.x > _clip.end.x or p.y < _clip.position.y or p.y > _clip.end.y:
			return Geometry2D.intersect_polygons(points, _corners(_clip))
	return [points]

static func _thread_uv(id: int, length: float, time: float, scroll: float) -> Rect2:
	var x := floorf(fposmod(time * scroll, THREAD_REPEAT))
	var y := id * THREAD_HEIGHT
	return Rect2(x, y + 0.5, minf(length, THREAD_SPAN), THREAD_HEIGHT - 1)

func ribbon(canvas: CanvasItem, id: int, start: Vector2, end: Vector2, width: float, time: float, tint: Color, scroll := 42.0) -> void:
	# Map a continuously scrolling band of pixel art along the authored strike.
	var axis := start.direction_to(end)
	var length := start.distance_to(end)
	if length < 0.5: return
	var normal := axis.orthogonal()
	var half := normal * width * 0.5
	var vertices := PackedVector2Array([start - half, end - half, end + half, start + half])
	var src := _thread_uv(id, length, time, scroll)
	for part in _crop(vertices):
		if part.size() < 3: continue
		var uv := PackedVector2Array()
		for pt in part:
			var diff := pt - start
			var p := Vector2(diff.dot(axis) / length, 0.5 + diff.dot(normal) / width)
			uv.append((src.position + p * src.size) / RIBBONS.get_size())
		_paint(canvas,part,tint,uv,WARN_RIBBONS if warning else RIBBONS)

func arc(canvas: CanvasItem, id: int, center: Vector2, radius: Vector2, width: float, start: float, span: float, time: float, tint: Color) -> void:
	# Split the wrap so each UV island has a continuous angle. A partial ring
	# never gets a connecting edge through its escape opening.
	var r := minf(radius.x, radius.y)
	if r <= 0.1 or span <= 0.001: return
	var half := width * 0.5
	var ratio := radius / r
	var inner := maxf(0, r - half)
	var outer := r + half
	var pieces := clampi(ceili(span / PI),1,2)
	var sweep := span / pieces
	var steps := clampi(ceili(sweep * r / 6.0),6,48)
	for side in range(pieces):
		var begin := start + side * sweep
		var middle := begin + sweep * 0.5
		var vertices := PackedVector2Array()
		for i in range(steps+1):
			vertices.append(center + Vector2.from_angle(begin + sweep * i / steps) * outer * ratio)
		if inner <= 0.1:
			vertices.append(center)
		else:
			for i in range(steps,-1,-1):
				vertices.append(center + Vector2.from_angle(begin + sweep * i / steps) * inner * ratio)
		# A whole number of repeats keeps the seam between halves invisible.
		var length := clampf(roundf(r * sweep / THREAD_REPEAT) * THREAD_REPEAT,THREAD_REPEAT,THREAD_SPAN)
		var src := _thread_uv(id, length, time, 34)
		for part in _crop(vertices):
			if part.size() < 3: continue
			var uv := PackedVector2Array()
			for pt in part:
				var delta := (pt - center) / ratio
				var a := wrapf(delta.angle() - middle, -PI, PI)
				var along := clampf(0.5 + a / sweep, 0, 1)
				var across := clampf((delta.length() - inner) / (outer - inner), 0, 1)
				uv.append((src.position + Vector2(along,across) * src.size) / RIBBONS.get_size())
			_paint(canvas,part,tint,uv,WARN_RIBBONS if warning else RIBBONS)

func sweep(canvas: CanvasItem, flame: bool, center: Vector2, radius: Vector2, start: float, span: float, time: float, tint: Color) -> void:
	# A rotating pair of tusks or an eruption. Paint neither radial guide edge.
	var axis := Vector2.from_angle(start + span*0.5)
	var width := 2.0*sin(span*0.5)
	if width <= 0.01: return
	var pts := PackedVector2Array([center])
	for i in range(17):
		pts.append(center + Vector2.from_angle(start + span*i/16.0)*radius)
	var texture := WARN_SWEEPS if warning else SWEEPS
	var frame := posmod(floori(time*(6 if warning else 12)), 2 if warning else 8)
	for part in _crop(pts):
		if part.size() < 3: continue
		var uv := PackedVector2Array()
		for pt in part:
			var d := (pt - center) / radius
			var local := Vector2(clampf(0.5 + d.dot(axis.orthogonal())/width,0,1),clampf(d.dot(axis),0,1))
			var src := Vector2(frame,int(flame))*SWEEP_SIZE + Vector2.ONE*0.5 + local*(SWEEP_SIZE-Vector2.ONE)
			uv.append(src/texture.get_size())
		_paint(canvas,part,tint,uv,texture)
