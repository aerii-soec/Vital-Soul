class_name BattleArenaMorph
extends RefCounted
## Host-authored compact schedule; pure sampling shared by movement and drawing.
const CENTER := Vector2(144,56)
const ENVELOPE := Rect2(-32,-24,352,160)
const MIN_SIZE := Vector2(168,80)
const PRESETS := {
	"STANDARD":Vector2(288,112),"WIDE":Vector2(336,96),"TALL":Vector2(192,152),
	"NARROW_HORIZONTAL":Vector2(320,80),"NARROW_VERTICAL":Vector2(168,152),
	"SMALL":Vector2(208,80),"LARGE":Vector2(336,152),"DIAMOND":Vector2(288,136),
	"SHIFT_LEFT":Vector2(256,112),"SHIFT_RIGHT":Vector2(256,112)}
static func set_shape(preset: String) -> Dictionary:
	return morph_to(preset)
static func set_size(size: Vector2) -> Dictionary:
	var state := morph_to("STANDARD")
	state.size = size.clamp(MIN_SIZE,Vector2(336,152))
	return state
static func set_aspect_ratio(ratio: float) -> Dictionary:
	return set_size(Vector2(240,240 / clampf(ratio,1.1,4)))
static func set_center(center: Vector2) -> Dictionary:
	var state := morph_to("STANDARD")
	state.center = center.clamp(Vector2(128,56),Vector2(160,56))
	return state
static func morph_to(preset: String, at: float = 0, seconds: float = 0.8, fast: bool = false) -> Dictionary:
	var chosen := preset if PRESETS.has(preset) else "STANDARD"
	return {"preset":chosen,"size":PRESETS[chosen],"center":CENTER + Vector2(-16 if chosen == "SHIFT_LEFT" else 16 if chosen == "SHIFT_RIGHT" else 0,0),"at":maxf(0,at),"seconds":clampf(seconds,0.18 if fast else 0.4,1.5),"warning":0.65}
static func reset_arena() -> Dictionary: return morph_to("STANDARD")
static func block_regions(state: Dictionary, normalized_regions: Array[Rect2]) -> Dictionary:
	var result := state.duplicate(true)
	result["blocked_regions"] = normalized_regions.slice(0,4)
	return result
static func polygon(state: Dictionary) -> PackedVector2Array:
	var vertices := PackedVector2Array([Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1),Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0)])
	if state.get("preset","") == "DIAMOND":
		vertices = PackedVector2Array([Vector2(-0.5,-0.5),Vector2(0,-1),Vector2(0.5,-0.5),Vector2(1,0),Vector2(0.5,0.5),Vector2(0,1),Vector2(-0.5,0.5),Vector2(-1,0)])
	var extent: Vector2 = Vector2(state.get("size",Vector2(288,112))).clamp(MIN_SIZE,Vector2(336,152))
	var center: Vector2 = state.get("center",CENTER)
	var angle := deg_to_rad(float(state.get("rotation",0)))
	var rotated := PackedVector2Array()
	var maximum := Vector2.ZERO
	for vertex in vertices:
		var point := (vertex * extent * 0.5).rotated(angle)
		rotated.append(point)
		maximum = maximum.max(point.abs())
	# Fit the rotated geometry inside the existing mobile envelope, never the HUD.
	var available := Vector2(minf(center.x - ENVELOPE.position.x,ENVELOPE.end.x - center.x),minf(center.y - ENVELOPE.position.y,ENVELOPE.end.y - center.y))
	var fit := Vector2(minf(1,available.x / maxf(1,maximum.x)),minf(1,available.y / maxf(1,maximum.y)))
	for index in range(vertices.size()): vertices[index] = center + rotated[index] * fit
	return vertices
static func sample(schedule: Array, elapsed: float, anchored: bool = false) -> Dictionary:
	var current := polygon(reset_arena())
	var moving := false
	var warning := false
	var preset := "STANDARD"
	var blocked: Array[Rect2] = []
	var previous_rotation := 0.0
	for step in schedule:
		var start := float(step.at)
		if elapsed < start:
			warning = elapsed >= start - float(step.get("warning",0.65))
			break
		var state: Dictionary = step
		var target := polygon(state)
		var progress := clampf((elapsed - start) / float(step.seconds),0,1)
		progress = progress * progress * (3 - 2 * progress)
		var rotation := float(state.get("rotation",0))
		if not is_equal_approx(rotation,previous_rotation):
			# Rotate vertices rather than lerping opposite corners through a zero-area box.
			var start_center := Vector2.ZERO
			for point in current: start_center += point / 8.0
			var end_center: Vector2 = state.get("center",CENTER)
			var angle := deg_to_rad(wrapf(rotation - previous_rotation,-180,180)) * progress
			var intermediate := PackedVector2Array()
			var origin := start_center.lerp(end_center,progress)
			var maximum := Vector2.ZERO
			for index in range(8):
				var rotated_start := current[index] - start_center
				var rotated_end := (target[index] - end_center).rotated(-deg_to_rad(wrapf(rotation - previous_rotation,-180,180)))
				var point := rotated_start.lerp(rotated_end,progress).rotated(angle)
				intermediate.append(point)
				maximum = maximum.max(point.abs())
			var available := Vector2(minf(origin.x - ENVELOPE.position.x,ENVELOPE.end.x - origin.x),minf(origin.y - ENVELOPE.position.y,ENVELOPE.end.y - origin.y))
			var fit := Vector2(minf(1,available.x / maxf(1,maximum.x)),minf(1,available.y / maxf(1,maximum.y)))
			for index in range(8): current[index] = origin + intermediate[index] * fit
		else:
			for index in range(8): current[index] = current[index].lerp(target[index],progress)
		previous_rotation = rotation
		preset = String(state.preset)
		if progress >= 1:
			blocked.clear()
			var extent: Vector2 = state.size
			for region in state.get("blocked_regions",[]):
				blocked.append(Rect2(Vector2(state.center) - extent * 0.5 + region.position * extent,region.size * extent))
		moving = progress < 1
		if moving: break
	var bounds := Rect2(current[0],Vector2.ZERO)
	for point in current: bounds = bounds.expand(point)
	return {"polygon":current,"bounds":bounds,"moving":moving,"warning":warning,"preset":preset,"blocked_regions":blocked}
static func clamp_point(point: Vector2, geometry: Dictionary, radius: float = 6) -> Vector2:
	var vertices: PackedVector2Array = geometry.get("polygon",polygon(reset_arena()))
	# Intersect inward-offset half-planes. Collinear preset vertices are harmless.
	if not geometry.has("insets"): geometry["insets"] = {}
	var cache: Dictionary = geometry.insets
	var interior := PackedVector2Array()
	if cache.has(radius): interior = cache[radius]
	else:
		interior = PackedVector2Array([ENVELOPE.position,Vector2(ENVELOPE.end.x,ENVELOPE.position.y),ENVELOPE.end,Vector2(ENVELOPE.position.x,ENVELOPE.end.y)])
		for index in range(vertices.size()):
			var a := vertices[index]
			var edge := vertices[(index + 1) % vertices.size()] - a
			var normal := Vector2(-edge.y,edge.x).normalized()
			var clipped := PackedVector2Array()
			for cursor in range(interior.size()):
				var p := interior[cursor]
				var q := interior[(cursor + 1) % interior.size()]
				var dp := (p - a).dot(normal) - radius
				var dq := (q - a).dot(normal) - radius
				if dp >= 0: clipped.append(p)
				if (dp >= 0) != (dq >= 0): clipped.append(p.lerp(q,dp / (dp - dq)))
			interior = clipped
		cache[radius] = interior
	if interior.size() < 3: return geometry.get("bounds",Rect2(0,0,288,112)).get_center()
	var candidate_point := point
	for region in geometry.get("blocked_regions",[]):
		var expanded: Rect2 = region.grow(radius + 0.1)
		if not expanded.has_point(candidate_point): continue
		var choices := [Vector2(expanded.position.x,candidate_point.y),Vector2(expanded.end.x,candidate_point.y),Vector2(candidate_point.x,expanded.position.y),Vector2(candidate_point.x,expanded.end.y)]
		var nearest_distance := INF
		for choice in choices:
			if Geometry2D.is_point_in_polygon(choice,interior) and candidate_point.distance_squared_to(choice) < nearest_distance:
				nearest_distance = candidate_point.distance_squared_to(choice)
				point = choice
		candidate_point = point
	if Geometry2D.is_point_in_polygon(point,interior): return point
	var nearest := interior[0]
	var distance := INF
	for index in range(interior.size()):
		var candidate := Geometry2D.get_closest_point_to_segment(point,interior[index],interior[(index + 1) % interior.size()])
		if point.distance_squared_to(candidate) < distance:
			distance = point.distance_squared_to(candidate)
			nearest = candidate
	return nearest
static func local_point(normalized: Vector2, geometry: Dictionary, radius: float = 8) -> Vector2:
	var bounds: Rect2 = geometry.bounds
	return clamp_point(bounds.position + normalized * bounds.size,geometry,radius)
