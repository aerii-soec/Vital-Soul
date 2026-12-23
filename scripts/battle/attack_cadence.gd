class_name BattleAttackCadence
extends RefCounted
## Host preparation only; all peers receive these bounded parameters.
static func apply(pattern: String, parameters: Dictionary, duration: float, turn: int, final_phase: bool = false) -> Dictionary:
	var result := parameters.duplicate(true)
	var tier := 0 if turn <= 3 else 1 if turn <= 7 else 2
	var factor: float = [1.0,0.85,0.72][tier]
	var warning := float(result.get("warning_time",1.0))
	# Dense waves cannot inherit arena-filling sizes from debug tuning.
	if pattern == "plate_drop": result.radius = minf(8,float(result.get("radius",6)))
	if pattern == "rolling_servings":
		result.width = minf(36,float(result.get("width",26)))
		result.height = minf(14,float(result.get("height",10)))
	if pattern == "table_rush":
		result.width = minf(96,float(result.get("width",70)))
		result.height = minf(22,float(result.get("height",20)))
	if not final_phase and pattern in ["rolling_servings","table_rush"] and not result.has("lanes"): result["varied_lanes"] = true
	match pattern:
		"bass_drop": result.interval = 0.60 * factor
		"waveform": result.interval = maxf(0.45,128.0 / maxf(1,float(result.get("speed",90))) * 0.65 * factor)
		"tentacle_mix": result.interval = maxf(0.65,1.0 * factor)
		"eight_track_grid": result.interval = maxf(0.55,0.70 * factor)
		"plate_drop": result.interval = 0.40 * factor
		"rolling_servings": result.interval = 0.85 * factor
		"table_rush": result.interval = 1.15 * factor
		"loose_components": result.interval = 0.40 * factor
		"resonance_rings":
			result.interval = maxf(1.35,1.80 * factor)
			result.speed = minf(36,float(result.get("speed",28)) * 0.75)
			result.warning_time = maxf(1.15,warning)
			warning = float(result.warning_time)
			result.gap_width = 1.55
			result.thickness = 4.0
			result.max_radius = 180.0
		"scanline":
			# Two beams coexist; the seeded gaps retain a common escape intersection.
			result.interval = maxf(0.42,float(result.get("sweep_time",1.4)) * 0.70 * factor)
		"calibration_grid":
			result.hold_time = 0.95
			result.interval = maxf(0.65,0.80 * factor)
		"orbital_interference":
			# At most two damaging rings: always retain one unblocked ring.
			result.hold_time = 0.95
			result.interval = maxf(0.65,0.80 * factor)
		"echo_cross":
			result.interval = maxf(1.0,1.40 * factor)
			if final_phase:
				result.start_delay = 0.2
				result.echo_return_time = 2.2
		"diagnostic_sweep":
			result.target_hold = 0.90
			var times: Array[float] = []
			var at := 0.15
			var interval := maxf(0.05,float(parameters.get("interval",maxf(0.45,0.65 * factor))))
			while at + warning < duration and times.size() < mini(24,int(parameters.get("count",24))):
				times.append(at)
				at += interval
			result.target_times = times
		_: return result
	# Explicit Inspector values always win over automatic defaults.
	for key in parameters: result[key] = parameters[key]
	if result.has("speed") and not parameters.has("speed"): result.speed = float(result.speed) * float(parameters.get("motion_scale",1.0))
	warning = float(result.get("warning_time",warning))
	if pattern != "diagnostic_sweep" and not parameters.has("count"):
		var start := float(result.get("start_delay",0.0))
		var interval := float(result.get("interval",1.0))
		result.count = clampi(int(ceil(maxf(0,duration - warning - start) / interval)),1,32)
	return result
