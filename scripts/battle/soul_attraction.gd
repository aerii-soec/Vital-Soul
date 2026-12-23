class_name SoulAttraction
extends RefCounted
## Shared deterministic force sampler; never mutates inputs, positions or identities.
static func force(point: Vector2, peer: int, positions: Dictionary, spec: Dictionary, elapsed: float, movement_speed: float) -> Vector2:
	if spec.is_empty() or movement_speed <= 0: return Vector2.ZERO
	var target: Vector2 = spec.get("point",Vector2(144,56))
	match String(spec.get("mode","point")):
		"centroid":
			if not positions.is_empty():
				target = Vector2.ZERO
				for position in positions.values(): target += Vector2(position)
				target /= positions.size()
		"pair":
			var partner := int(spec.get("partner",0))
			if positions.has(partner): target = positions[partner]
	var duration := maxf(0.1,float(spec.get("ramp_seconds",8)))
	var strength := lerpf(float(spec.get("start",0.2)),float(spec.get("end",0.65)),smoothstep(0,duration,elapsed))
	var maximum := minf(0.78,float(spec.get("max_fraction",0.72))) * movement_speed
	maximum=minf(maximum,maxf(0,float(spec.get("max_force",maximum))))
	return point.direction_to(target) * minf(maximum,maxf(0,strength) * movement_speed) * smoothstep(0,12,point.distance_to(target))
