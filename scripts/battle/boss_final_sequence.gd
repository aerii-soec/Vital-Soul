@tool
class_name BossFinalSequence
extends Resource
## Authored legal clips; the host chooses once and sends the resulting schedule.
@export_range(40.0, 360.0) var minimum_duration: float = 40.0
@export var clips: Array[Dictionary] = []
@export var stages: Array[Dictionary] = []
@export var climax: Array[String] = []
@export_range(0, 4) var defend_hits: int = 1
@export var flow_theme: bool = false
@export var link_theme: bool = false
@export var illusion_theme: bool = false
@export var audience_theme: bool = false
@export var momentum_theme: bool = false
@export var arena_morph_theme: bool = false
@export var void_theme: bool = false
@export var puppet_theme: bool = false
@export var creator_theme: bool = false
@export var nim_theme: bool = false
@export var vital_theme: bool = false

func duration() -> float:
	var total := 0.0
	for stage in stages: total += float(stage.get("count", 0)) * float(stage.get("seconds", 0))
	for id in climax:
		var clip := find_clip(id)
		total += float(clip.get("seconds", 0))
	return total

func find_clip(id: String) -> Dictionary:
	for clip in clips:
		if String(clip.get("id", "")) == id: return clip
	return {}

func validation_errors(pool: Array[BattleAttackDefinition]) -> PackedStringArray:
	var errors := PackedStringArray()
	var patterns: Array[String] = []
	for attack in pool:
		if attack != null: patterns.append(String(attack.pattern_id))
	var ids: Array[String] = []
	for clip in clips:
		var id := String(clip.get("id", ""))
		if id.is_empty() or id in ids: errors.append("Empty/duplicate clip ID: " + id)
		ids.append(id)
		if String(clip.get("safe_route", "")).is_empty(): errors.append(id + ": missing authored safe route")
		var mode := int(clip.get("mode", 0))
		if mode < 0 or mode > 3: errors.append(id + ": invalid Soul mode")
		if (illusion_theme or audience_theme or momentum_theme or arena_morph_theme) and mode != 0: errors.append(id + ": Focus requires FREE movement")
		var attacks: Array = clip.get("attacks", [])
		if link_theme:
			var link: Dictionary = clip.get("link",{})
			if link.is_empty(): errors.append(id + ": missing Soul Link configuration")
			if float(link.get("max_distance",164)) < 120: errors.append(id + ": tether too short")
			if float(link.get("grace",0)) < 1.2: errors.append(id + ": missing link-shift grace")
			if mode != 0: errors.append(id + ": Soul Links require FREE movement")
		if flow_theme:
			var flow: Dictionary = clip.get("flow", {})
			if flow.is_empty(): errors.append(id + ": missing shared Flow configuration")
			if int(flow.get("direction",-1)) not in range(4): errors.append(id + ": invalid Flow direction")
			if float(flow.get("strength",-1)) < 0 or float(flow.get("strength",99)) > BattleFlowField.MAX_STRENGTH: errors.append(id + ": invalid Flow strength")
			if mode != 0: errors.append(id + ": Flow requires FREE movement")
			if bool(flow.get("stop",false)):
				if float(flow.get("strength",-1)) != 0 or attacks.size() != 1: errors.append(id + ": quiet ending must stop the field and earlier mixtures")
				for entry in attacks:
					if entry.pattern != "ripple_path" or int(entry.params.get("count",0)) != 1 or float(entry.params.get("start_delay",0)) < 1: errors.append(id + ": quiet ending needs one delayed ripple")
		var target_streams := 0
		if attacks.is_empty() or attacks.size() > 5: errors.append(id + ": invalid overlap count")
		for entry in attacks:
			var pattern := String(entry.get("pattern", ""))
			if link_theme and pattern not in BattleSoulLinks.PATTERNS: errors.append(id + ": non-Link pattern in Link sequence")
			if flow_theme and pattern not in BattleFlowField.PATTERNS: errors.append(id + ": non-Flow pattern in Flow sequence")
			if pattern not in patterns and not (vital_theme and pattern.trim_prefix("vital_") in BattleVital.EXTRA + BattleVital.POOLS.pacifist + BattleVital.POOLS.neutral + BattleVital.POOLS.genocide) and not (creator_theme and pattern in BattleJherome.EXTRA) and not (nim_theme and pattern in BattleNim.EXTRA): errors.append(id + ": pattern outside boss pool: " + pattern)
			var compatible: Array = entry.get("modes", [0])
			if mode not in compatible: errors.append(id + ": incompatible Soul mode")
			var params: Dictionary = entry.get("params", {})
			if void_theme:
				if pattern not in BattleYael.PATTERNS: errors.append(id + ": non-Yael pattern in void sequence")
				if String(params.get("field_pattern",pattern)) not in BattleYael.PATTERNS: errors.append(id + ": invalid shared gravity/time field")
				if String(params.get("gravity_mode","NONE")) not in ["NONE","DOWN","UP","LEFT","RIGHT","CENTER_PULL","CUSTOM_POINT"]: errors.append(id + ": invalid gravity mode")
				if float(params.get("gravity_strength",21)) > 24: errors.append(id + ": gravity exceeds joystick-safe cap")
				if float(params.get("rotation",0)) not in [0.0,90.0,180.0,270.0]: errors.append(id + ": unauthored arena rotation")
			if params.has("target_times"): target_streams += 1
			if float(params.get("warning_time", 0)) < 0.8: errors.append(id + ": warning under 0.8s")
			if int(params.get("count", 1)) < 1 or int(params.get("count", 1)) > (32 if vital_theme else 16): errors.append(id + ": count outside bounded wave budget")
			if float(params.get("interval", 1)) <= 0: errors.append(id + ": invalid interval")
			if float(params.get("speed", 1)) <= 0: errors.append(id + ": invalid speed")
			if params.has("target_times") and attacks.filter(func(item: Dictionary) -> bool: return item.pattern == "diagnostic_sweep").size() > 1:
				errors.append(id + ": simultaneous target streams are not supported")
			if float(entry.get("offset", 0)) < 0: errors.append(id + ": negative offset")
			var last_target := -1.0
			for target_time in params.get("target_times", []):
				if float(target_time) < 0 or float(target_time) <= last_target: errors.append(id + ": target times must increase")
				last_target = float(target_time)
			for field in ["columns", "lanes"]:
				if params.has(field) and params[field].is_empty(): errors.append(id + ": empty " + field)
		if target_streams > 2: errors.append(id + ": at most two authored target streams per clip")
	for stage in stages:
		if stage.has("fixed"):
			if not (puppet_theme or creator_theme) or String(stage.fixed) not in ids or float(stage.get("seconds",0)) <= 0: errors.append("Invalid ordered puppet phase")
			continue
		if int(stage.get("count", 0)) < 1 or float(stage.get("seconds", 0)) < 2 or float(stage.get("seconds", 0)) > 6:
			errors.append("Stage must contain 2-6 second clips")
		var options: Array = stage.get("pool", [])
		var unique_options: Array[String] = []
		for id in options:
			if String(id) not in unique_options: unique_options.append(String(id))
		if unique_options.size() < 2 or unique_options.size() != options.size(): errors.append("Random stage needs distinct legal options")
		for id in options:
			if String(id) not in ids: errors.append("Missing stage clip: " + String(id))
			for entry in find_clip(String(id)).get("attacks", []):
				if float(entry.get("offset",0.3)) + float(entry.params.get("start_delay",0)) + float(entry.params.get("warning_time",0)) >= float(stage.seconds):
					errors.append(String(id) + ": clip cuts off all damaging activity")
	var coverage: Array[String] = []
	for id in climax:
		var clip := find_clip(id)
		if clip.is_empty(): errors.append("Missing climax clip: " + id)
		if float(clip.get("seconds", 0)) <= 0: errors.append("Invalid climax duration")
		for entry in clip.get("attacks", []):
			var pattern := String(entry.get("pattern", ""))
			if pattern not in coverage: coverage.append(pattern)
	for pattern in patterns:
		if pattern not in coverage: errors.append("Climax omits " + pattern)
	if minimum_duration < 40 or duration() < minimum_duration: errors.append("Final sequence is shorter than 40s/minimum")
	return errors

func build(seed_value: int, turn: int = 1, prepare_parameters: Callable = Callable()) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var chosen: Array[Dictionary] = []
	var recent: Array[String] = []
	for stage in stages:
		for _index in range(int(stage.count)):
			if stage.has("fixed"):
				chosen.append({"clip":find_clip(String(stage.fixed)),"seconds":float(stage.seconds),"phase":String(stage.get("name",""))})
				continue
			var options: Array[String] = []
			for id in stage.pool:
				if String(id) not in recent: options.append(String(id))
			if options.is_empty():
				for id in stage.pool:
					if recent.is_empty() or String(id) != recent.back(): options.append(String(id))
			var id := options[rng.randi_range(0, options.size() - 1)]
			chosen.append({"clip":find_clip(id), "seconds":float(stage.seconds), "phase":String(stage.get("name",""))})
			recent.append(id)
			if recent.size() > 2: recent.pop_front()
	for id in climax:
		var clip := find_clip(id)
		chosen.append({"clip":clip, "seconds":float(clip.seconds), "phase":String(clip.get("phase","REALITY COLLAPSE"))})
	var tier := 0 if turn <= 3 else 1 if turn <= 7 else 2
	var refuge_column := rng.randi_range(0,2)
	var previous_mode := -1
	var previous_axis := ""
	var previous_paths := false
	var result := {"intensity": ["MEDIUM","FAST","EXTREME"][tier], "segments":[], "resonance_steps":[], "target_times":[], "targets":[]}
	if puppet_theme: result["puppet_phases"] = []
	if void_theme: result["void_phases"] = []
	if flow_theme: result["flow_steps"] = []
	if link_theme: result["link_steps"] = []
	if illusion_theme: result["illusion_theme"] = true
	if nim_theme: result["nim_theme"] = true
	if momentum_theme: result["momentum_theme"] = true
	var time := 0.0
	var index := 0
	for selection_index in range(chosen.size()):
		var selection: Dictionary = chosen[selection_index]
		var clip: Dictionary = selection.clip
		var seconds := float(selection.seconds)
		if puppet_theme: result.puppet_phases.append({"at":time,"name":selection.phase})
		if void_theme: result.void_phases.append({"at":time,"name":selection.phase})
		if link_theme:
			var link: Dictionary = clip.get("link",{}).duplicate(true)
			link["at"] = time
			link["previous_paths"] = previous_paths
			previous_paths = bool(link.get("paths",false))
			result.link_steps.append(link)
		if flow_theme:
			var flow: Dictionary = clip.get("flow", {})
			var direction := int(flow.get("direction", selection_index % 4))
			result.flow_steps.append({"at":time,"vector":BattleFlowField.DIRECTIONS[direction] * minf(34,float(flow.get("strength",22))),"zones":flow.get("zones",false),"calm":Vector2(float(flow.get("calm_x",refuge_column * 82 + 62)),float(flow.get("calm_y",56))),"safe":Vector2(144,56) - BattleFlowField.DIRECTIONS[direction] * 30,"safe_radius":float(flow.get("safe_radius",0)),"calm_radius":float(flow.get("calm_radius",0)),"stop":flow.get("stop",false)})
		var mode := int(clip.get("mode", 0))
		var axis := String(clip.get("axis", "horizontal"))
		if not vital_theme and not nim_theme and not illusion_theme and not audience_theme and not momentum_theme and not arena_morph_theme and (mode != previous_mode or axis != previous_axis):
			result.resonance_steps.append({"at":time + 0.3,"mode":mode,"axis":axis,"line":clip.get("line", "")})
		previous_mode = mode
		previous_axis = axis
		# Adjacent refuges avoid requiring a full-arena crossing on a phone.
		if refuge_column == 1: refuge_column = 0 if rng.randi_range(0,1) == 0 else 2
		else: refuge_column = 1
		var refuge_x := 48.0 + refuge_column * 96.0
		var carry := 0.0
		if not vital_theme and not nim_theme and not illusion_theme and not audience_theme and not momentum_theme and not arena_morph_theme and not flow_theme and not link_theme and selection_index + 1 < chosen.size():
			var next_clip: Dictionary = chosen[selection_index + 1].clip
			if int(next_clip.get("mode",0)) == mode and String(next_clip.get("axis","horizontal")) == axis: carry = 0.4
		for entry in clip.attacks:
			var params: Dictionary = entry.params.duplicate(true)
			if illusion_theme:
				params["safe_lane"] = refuge_column
				# Overlapping maze components share a continuous, moving route.
				params["route_seed"] = seed_value
				params["route_offset"] = time + float(entry.get("offset", 0.3))
				params["broken_anchors"] = []
			if prepare_parameters.is_valid(): params = prepare_parameters.call(String(entry.pattern),params,turn)
			params = BattleAttackCadence.apply(String(entry.pattern),params,seconds - float(entry.get("offset",0.3)),turn,true)
			if entry.pattern == "relay_rail" and not params.has("wave_times"):
				params["overlapping_packets"] = true
				if not params.has("packet_hold"): params["packet_hold"] = 0.95
				var packet_times: Array[float] = []
				var packet_time := 0.4
				var packet_interval := maxf(0.05,float(params.get("interval",[0.55,0.46,0.38][tier])))
				while packet_time + float(params.warning_time) + 0.3 < seconds and packet_times.size() < int(params.get("count",32)):
					packet_times.append(packet_time)
					packet_time += packet_interval
				params["wave_times"] = packet_times
			if entry.pattern == "phase_break":
				params["varied_phase"] = true
				params["phase_pairs"] = true
				if "phase_echo" in String(clip.id) or String(clip.id) == "climax_phase":
					params["paired_echo"] = true
			if entry.pattern == "plate_drop" and not params.has("columns"):
				var safe_x := 88.0 + refuge_column * 56.0
				var columns: Array[float] = []
				# Center is threatened early whenever the refuge leaves the center.
				if safe_x != 144: columns.append(144.0)
				for x in [32.0,88.0,144.0,200.0,256.0]:
					if x != safe_x and x not in columns: columns.append(x)
				params["columns"] = columns
			if entry.pattern in ["rolling_servings","table_rush"] and not params.has("lanes"):
				params["lanes"] = [56.0,92.0] if refuge_column == 1 else [20.0,92.0]
			if entry.pattern == "scanline" and not params.has("gap_center_x"):
				params["gap_center_x"] = refuge_x
			if entry.pattern == "calibration_grid" and not params.has("safe_cell"): params["safe_cell"] = 3 + refuge_column
			if entry.pattern == "loose_components" and clip.attacks.size() > 1 and not params.has("columns"):
				params["columns"] = [200.0,256.0] if refuge_column == 0 else [32.0,88.0] if refuge_column == 2 else [32.0,256.0]
			if entry.pattern in ["bass_drop","waveform","spotlight","tentacle_mix","eight_track_grid"] and not params.has("safe_lane"): params["safe_lane"] = refuge_column
			if creator_theme:
				params = BattleJherome.prepare_pattern(String(entry.pattern),params,seconds - float(entry.get("offset",0.3)))
			elif puppet_theme:
				params["arena_at"] = time
				params = BattleYhuanPatterns.prepare(String(entry.pattern),params,seconds - float(entry.get("offset",0.3)))
			elif void_theme:
				params["arena_at"] = time
				params = BattleYaelPatterns.prepare(String(entry.pattern),params,seconds - float(entry.get("offset",0.3)))
			elif arena_morph_theme:
				params["active_duration"] = seconds - float(entry.get("offset",0.3))
				params = BattleFracturePatterns.prepare(String(entry.pattern),params)
			if momentum_theme:
				params = BattleMomentumPatterns.prepare_targets(String(entry.pattern),params,seed_value + index * 2027)
				params["timeline_offset"] = time + float(entry.get("offset",0.3))
			# Local geometry must use the same mode as the global Soul movement.
			params["resonance_steps"] = [{"at":0.0,"mode":mode,"axis":clip.get("axis", "horizontal")}]
			var offset := time + float(entry.get("offset", 0.3))
			var target_indices: Array[int] = []
			for target_time in params.get("target_times", []):
				if offset + float(target_time) + float(params.warning_time) >= time + seconds: continue
				target_indices.append(result.target_times.size())
				result.target_times.append(offset + float(target_time))
				result.targets.append(Vector2(-999,-999))
			if params.has("target_times"):
				params.target_times = params.target_times.slice(0,target_indices.size())
			result.segments.append({"offset":offset,"until":time + seconds + carry,"pattern":entry.pattern,"seed":seed_value + index * 2027,"params":params,"target_indices":target_indices})
			if nim_theme: result.segments.back()["nim_stage"] = String(clip.get("phase",""))
			if vital_theme: result.segments.back()["vital_stage"] = String(clip.get("phase",""))
			index += 1
		time += seconds
	var order: Array[int] = []
	for target_index in range(result.target_times.size()): order.append(target_index)
	order.sort_custom(func(a: int,b: int) -> bool: return float(result.target_times[a]) < float(result.target_times[b]) if result.target_times[a] != result.target_times[b] else a < b)
	var remap: Array[int] = []
	remap.resize(order.size())
	var sorted_times: Array[float] = []
	for sorted_index in range(order.size()):
		remap[order[sorted_index]] = sorted_index
		sorted_times.append(float(result.target_times[order[sorted_index]]))
	for segment in result.segments:
		for target_index in range(segment.target_indices.size()): segment.target_indices[target_index] = remap[segment.target_indices[target_index]]
	result.target_times = sorted_times
	if flow_theme:
		for segment in result.segments:
			segment.params["flow_steps"] = result.flow_steps
			segment.params["flow_offset"] = segment.offset
	if link_theme:
		for segment in result.segments:
			segment.params["link_steps"] = result.link_steps
			segment.params["link_offset"] = segment.offset
	if illusion_theme:
		# Suppress all False Memory hazards/warnings while Memory Maze is active.
		for segment in result.segments:
			if segment.pattern != "false_memory": continue
			segment.params["maze_windows"] = []
			for maze in result.segments:
				if maze.pattern != "memory_maze" or float(maze.offset) >= float(segment.until) or float(maze.until) <= float(segment.offset): continue
				segment.params.maze_windows.append({"at":float(maze.offset) - float(segment.offset),"until":float(maze.until) - float(segment.offset)})
	result["duration"] = time
	return result
