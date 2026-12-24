extends SceneTree
## Exercise the real room registry, actors, votes, dialogue, checkpoint and
## host clocks. Run with --fixed-fps 60. Pass -- --capture-mechanisms on GPU.
var _story: Node
var _world: Node
var _room: Node
var _context: RefCounted
var _dialogue: Node
var _choice: Node
var _fracture: Node
var _dormancy: Node
var _capture := false
var _epoch := 0
var _checks := 0
var _failures := 0
var _actions := 0
var _shots := 0
var _votes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL ", _room.room_id if is_instance_valid(_room) else "setup", " ", detail)


func _wait(count: int) -> void:
	for i in count:
		await process_frame


func _enter(id: StringName) -> void:
	_dialogue.reset()
	_choice.reset()
	_epoch += 1
	if _world.current_room.room_id != id:
		await _world.replace_room(id, &"default", _epoch)
	_room = _world.current_room
	_check(_room.room_id == id, "room change to " + id)
	await _wait(4)
	for item in _room.find_children("Response", "", true, false):
		_check(item._cues.is_empty(), "a restored object replayed its transition " + str(item.get_path()))


func _shot(tag: String) -> void:
	if not _capture:
		return
	await RenderingServer.frame_post_draw
	var file := "user://mechanisms/%s-%s.png" % [_room.room_id, tag]
	_check(root.get_texture().get_image().save_png(file) == OK, file)
	_shots += 1


func _obj(id: String) -> Node:
	return _room.get_node("Objects/" + id)


func _act(id: String, accepted := true) -> void:
	var target := _obj(id)
	var version := int(target.revision)
	var result: RefCounted = _room.apply_interaction(target, version, _context)
	_check(result.success == accepted, "%s expected %s, got %s" % [id, accepted, result.message])
	_check(target.revision == version + int(accepted), "%s revision" % id)
	if accepted:
		_check(not _room.apply_interaction(target, version, _context).success, id + " stale interaction")
	_actions += 1


func _finish_dialogue() -> void:
	for i in 35:
		if not _dialogue.current_view().get("active", false):
			return
		# Respect the same real-time debounce as a normal player.
		var remaining := 181 - (Time.get_ticks_msec() - int(_dialogue._last_step_ms))
		if remaining > 0:
			OS.delay_msec(remaining)
		_dialogue.request_step()
	_check(false, "unresolved dialogue " + str(_dialogue.current_view().get("node_id", "")))
	_dialogue.reset()


func _vote(id: String) -> void:
	_check(_choice.current_view().get("can_vote", false), "vote unavailable")
	_choice.submit(id)
	_check(not _choice.is_choice_active(), "unresolved vote " + id)
	_votes += 1
	_finish_dialogue()


func _state(key: String) -> int:
	return int(_story.get_global(key, 0))


func _controller(file: String, id: String) -> Node:
	var item: Node = load("res://scripts/" + file + ".gd").new()
	item.name = id
	_world.add_child(item)
	if "_timer" in item:
		item._timer.stop()
	return item


func _arrival() -> void:
	await _enter(&"ArrivalHall")
	var flow: Node = load("res://scripts/arrival/arrival_director.gd").new()
	var overlay := CanvasLayer.new()
	overlay.name = "Overlay"
	flow.add_child(overlay)
	_world.add_child(flow)
	# Recalculate synchronously without starting the campaign introduction.
	_act("ResonancePedestal", false)
	_story.set_global("arrival_leynard_met", true)
	_act("ResonancePedestal")
	_check(_obj("ResonancePedestal").answered == 1 and _state("arrival_resonance_complete") == 1, "single-player resonance")
	flow.free()
	await _wait(10)
	await _shot("answered")


func _optics() -> void:
	await _enter(&"RehearsalHall")
	var optics: Script = load("res://scripts/art/perspective_visual.gd")
	for i in 81:
		var angles := PackedInt32Array([i % 3, i / 3 % 3, i / 9 % 3, i / 27])
		var expected := angles == PackedInt32Array([1, 0, 1, 2])
		_check(optics.projects(angles) == expected, "optical path " + str(angles))
	_act("Lamp")
	_act("Reflector")
	_act("Curtain")
	_check(not _state("stanly_puzzle_2_complete"), "half-open curtain")
	await _shot("blocked")
	_act("Curtain")
	_check(_state("stanly_puzzle_2_complete") == 1, "mask alignment")
	_finish_dialogue()
	await _wait(14)
	await _shot("aligned")
	_act("Mirror")
	_check(not _state("stanly_mirror_angle"), "solved mirror changed")


func _structure(key: String, opened: bool) -> void:
	for node in _room.find_children("*", "Node2D", true, false):
		if "collider_path" in node and node.completion_key == key:
			var shape: CollisionShape2D = node.get_node(node.collider_path)
			_check(shape.disabled == opened and node._broken == opened, "collision and artwork " + key)
			return
	_check(false, "missing structure " + key)


func _trials() -> void:
	await _enter(&"LeverageChamber")
	_structure("renz_puzzle_1_complete", false)
	_act("ReleaseMass", false)
	var weight := _obj("WeightA")
	var start: Vector2 = weight.position
	_act("WeightA")
	_act("WeightA")
	_check(weight.position == start + weight._snaps()[2], "authoritative weight snap")
	_act("WeightB")
	_act("Ramp")
	_act("SupportingPin")
	await create_timer(0.28).timeout
	_check(weight._slide.is_zero_approx(), "sliding weight did not settle")
	await _shot("balanced")
	_act("ReleaseMass")
	_finish_dialogue()
	await _wait(7)
	_structure("renz_puzzle_1_complete", true)
	await _shot("bridge")
	await _enter(&"ImpactCorridor")
	var ram := _obj("RamPresentation")
	_structure("renz_puzzle_2_complete", false)
	for direction in [0, 2, 1]:
		for turn in posmod(direction - _state("renz_deflector"), 3):
			_act("Deflector")
		_act("ReleaseRam")
		var elapsed := 0.0
		var struck := false
		while elapsed < 4.0:
			await process_frame
			elapsed += root.get_process_delta_time()
			if _dialogue.current_view().get("active", false):
				struck = struck or ram._head.is_equal_approx(ram.ENDS[direction])
				await _shot("impact-" + str(direction))
				_finish_dialogue()
			if not _world.get_node("CutsceneDirector").blocks_checkpoint() and elapsed > 0.035:
				break
		_check(elapsed < 4.0 and elapsed >= 1.0, "host ram timing %.3f s" % elapsed)
		_check(struck, "ram landing " + str(direction))
		_check(_state("renz_puzzle_2_complete") == int(direction == 1), "ram destination changed outcome")
		_structure("renz_puzzle_2_complete", direction == 1)


func _marker(target: Node) -> Node:
	for node in target.find_children("*", "", true, false):
		if "_read_key" in node:
			return node
	return null


func _investigations() -> void:
	# Echo Gallery uses two branches of the same witness. The theatre's
	# costume is physical evidence carried across from the dressing hall.
	var rooms := [
		["FacelessPlaza", "Investigation", ["Fragments"], ["OldSlots"]],
		["EchoGallery", "Investigation", ["Copy3"], ["Copy3"]],
		["OldArchive", "Investigation", ["Hinges", "Strip"], ["Recorder"]],
		["GrandFoyer", "GazeDeduction", ["EditedPoster"], ["AudienceGaze"]],
		["DressingHall", "", ["WornCostume"], []],
		["MirrorGallery", "PerformanceTable", ["CancelledProgram"], ["OccupiedAudience", "PrivateBoxFigures"]],
		["ChampionMemorial", "ChampionDeduction", ["AlteredPlaque", "BrokenTrophy"], ["MemoryResult", "HonoringCrowd"]],
		["StoppedClockwork", "Repair", ["Gears"], []],
		["EmptyHouse", "Deduction", ["Meal", "Luggage", "Message"], []],
		["LastMusicBox", "MusicBox", ["Cylinder"], []],
	]
	for details in rooms:
		await _enter(details[0])
		var id: String = details[1]
		var anchor := "Anchor" if _room.has_node("Objects/Anchor") else "MemoryAnchor"
		if not id.is_empty():
			_act(id, false)
		if id == "Repair":
			for i in 3:
				_act("Recovery")
				_check(_state("yhuan_fracture_state") == i + 1, "recovery attempt")
				_check(not _state("yhuan_dropout_bypassed"), "early bypass")
			await _shot("dropout")
			_act("Recovery")
			_check(_state("yhuan_dropout_bypassed") == 1, "manual bypass")
			_act(id, false)
		if id == "PerformanceTable":
			_check(not _obj("Memory/PrivatePatrons")._named, "revealed patrons before the private recording")
		for layer in 2:
			var clues: Array = details[2 + layer]
			if clues.is_empty():
				continue
			if layer == 1:
				if clues[0] != "Copy3":
					_act(clues[0], false)
				_act(anchor)
				_check(_obj(anchor)._memory, "memory marker")
			for name in clues:
				var target := _obj(name)
				_act(name)
				_finish_dialogue()
				if name == "Copy3":
					var key := "masks_footprint_evidence" if layer else "masks_shadow_evidence"
					_check(_state(key) == 1, "witness branch " + key)
				elif "evidence_key" in target:
					var binding := _marker(target)
					_check(_state(target.evidence_key) == 1, name + " missing graph write")
					_check(binding != null and binding._read and binding._active, name + " marker")
			await _shot("memory" if layer else "present")
			if layer == 1:
				_act(anchor)
				_check(not _obj(anchor)._memory, "present marker")
		if id.is_empty():
			continue
		var desk := _obj(id)
		var definition: Resource = desk.definition
		var marker := _marker(desk)
		_check(marker != null and marker._ready_to_solve, "clue count")
		for index in definition.steps.size():
			_act(id)
			_vote(definition.steps[index].answer)
			_check(_state(definition.progress_key) == index + 1, "deduction " + str(index + 1))
		_check(_state(definition.completion_key) == 1, "evidence solution")
		_check(marker != null and marker._progress == "Solved", "solved marker")
		if id == "Deduction":
			await _wait(95)
		await _shot("solved")


func _advance(host: Node, ticks: int) -> void:
	for i in ticks:
		host._tick()


func _lance() -> void:
	await _enter(&"FractureBridge")
	_act("Anchor1")
	_act("Anchor2")
	_act("Anchor4")
	_check(_state("lance_bridge_anchors") == 10, "two held segments")
	await _wait(42)
	_advance(_fracture, 12)
	_check(_state("lance_fracture_state") == 1, "first warning")
	await _shot("warning")
	_advance(_fracture, 6)
	_check(_state("lance_fracture_state") == 2 and _state("lance_bridge_cycle_held") == 1, "bridge critical")
	for i in 4:
		var p := Vector2(220 + i * 60, 200)
		_context.actor.global_position = p
		_fracture._physics_process(0)
		var expected := p if i in [1, 3] else Vector2(160, 200)
		_check(_context.actor.global_position == expected, "held versus fallen segment " + str(i))
	await _shot("critical")
	_advance(_fracture, 6)
	_check(_state("lance_fracture_state") == 0, "bridge returned")
	await _shot("cross")
	_context.actor.global_position = Vector2(470, 200)
	_fracture._physics_process(0)
	_check(_state("lance_bridge_complete") == 1, "far landing")
	await _shot("returned")
	await _enter(&"EmergencyHub")
	for route in ["main", "service", "walkway"]:
		_act("EmergencyConsole")
		_vote(route)
		_check(_story.get_global("lance_power_route") == route, "routing " + route)
		await _shot(route)
	await _enter(&"StabilizerYard")
	_act("Foundation")
	for i in 5:
		_advance(_fracture, 29)
		_check(_state("lance_hold_progress") == 29 + 30 * i, "hold progress")
		_check(not _state("lance_hold_complete"), "short hold")
		_act("Flow")
		_act("Relay")
		_act("Foundation")
		_advance(_fracture, 1)
		if i == 2:
			await _shot("holding")
	_check(_state("lance_hold_complete") == 1, "reinforcement")
	await _shot("complete")


func _delayed(prefix: String, key: String, number: int) -> void:
	for i in 4:
		var id := prefix + str(i)
		var previous := _state(key)
		_act(id)
		_act(prefix + str((i + 1) % 4) if number == 2 else id, false)
		for j in 4:
			var control := _obj(prefix + str(j))
			_check((control._due(control.resolved_binding()) > 0) == (i == j), "wrong queued control")
		_advance(_dormancy, 2)
		_check(_state(key) == previous, "moved before the host clock")
		if i == 1:
			await _shot("queued")
		_advance(_dormancy, 1)
		_check(_state(key) == (previous | (1 << i)), "socket " + id)
		await _wait(26)
		await _shot("docked-" + str(i))
	_check(_state("yael_puzzle_%d_complete" % number) == 1, "locked dock")
	_act(prefix + "0")
	_advance(_dormancy, 3)
	_check(_state(key) == 15, "locked dock moved")


func _yael() -> void:
	await _enter(&"DeferredCauseway")
	await _delayed("Console", "yael_platform_mask", 1)
	await _enter(&"GravityGarden")
	await _delayed("Gravity", "yael_gravity_docked", 2)
	await _enter(&"RestStation")
	_act("Rest0")
	_advance(_dormancy, 6)
	_check(_state("yael_fatigue_0") == 80 and _state("yael_rest_power") == 6, "fatigue")
	_act("Rest0", false)
	await _shot("tired")
	_act("Rest1")
	_advance(_dormancy, 4)
	_act("Rest2")
	_advance(_dormancy, 3)
	_check(_state("yael_rest_power") == 12 and not _state("yael_puzzle_3_complete"), "early completion")
	await _shot("power")
	_advance(_dormancy, 24)
	_check(_state("yael_restored_mask") == 7 and _state("yael_puzzle_3_complete") == 1, "restored components")
	await _shot("restored")
	await _enter(&"DeferredCauseway")
	await _shot("reentry")


func _environments() -> void:
	await _enter(&"GrandTheatre")
	_act("MemoryAnchor")
	var curtain := _obj("Memory/Architecture")
	_check(curtain._opening == 0, "curtain was not initially closed")
	curtain.pulse(1)
	await create_timer(0.3).timeout
	_check(curtain._opening > 0 and curtain._opening < 1, "no intermediate curtain pose")
	await _shot("opening")
	await create_timer(0.4).timeout
	_story.set_global("stanly_met", true)
	curtain.pulse(0)
	_check(curtain._goal == 1 and curtain._opening == 1, "curtain closed after introduction")
	await _shot("open")
	await _enter(&"PrivateBox")
	var balcony := _obj("Memory/Patrons")
	_check(balcony.seats == 2 and not balcony._named, "anonymous patrons")
	await _shot("reserved")
	_story.set_global("masks_private_box_memory_seen", true)
	_check(balcony._named, "missing names after disclosure")
	await _shot("identified")
	_act("MemoryAnchor")
	await _enter(&"RootSanctuary")
	var garden := _room.get_node("SanctuaryPresentation")
	garden.pulse(1)
	await create_timer(0.65).timeout
	_check(garden._sprout == 1, "sanctuary did not flower")
	await _shot("flowering")
	garden.pulse(0)
	await create_timer(0.65).timeout
	_check(garden._sprout == 0, "sanctuary did not settle")
	await _enter(&"VitalThreshold")
	await _shot("seals")
	await _enter(&"PulseHeart")
	var heart := _obj("Environment")
	var outcomes: Script = load("res://scripts/story/campaign_ending_resolver.gd")
	for state in outcomes.PULSE.values():
		_story.set_global("great_pulse_final_state", state)
		await _wait(7)
		for i in 4:
			_check((heart._strength(i) > 0) == (state != "dying"), "pulse state " + state)
		await _shot(state)


func _run() -> void:
	_capture = "--capture-mechanisms" in OS.get_cmdline_user_args()
	if _capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://mechanisms"))
	_story = root.get_node("StoryManager")
	_story.reset_campaign()
	_dialogue = root.get_node("DialogueManager")
	_choice = root.get_node("ChoiceManager")
	root.get_node("AudioManager")._ending = "mechanisms"
	_world = load("res://scenes/world/offline_world.tscn").instantiate()
	_world.room_definitions = load("res://tests/world_scenery_test.gd").catalog()
	_world.initial_room_id = &"ArrivalHall"
	_world.room_scene = load("res://scenes/world/arrival_hall.tscn")
	root.add_child(_world)
	root.get_node("SaveManager")._unbind_world(_world)
	_controller("cutscenes/cutscene_director", "CutsceneDirector")
	_fracture = _controller("chapter4/fracture_region", "FractureRegion")
	_dormancy = _controller("chapter4/dormancy_region", "DormancyRegion")
	await _wait(10)
	_context = load("res://scripts/interaction/interaction_context.gd").new()
	_context.actor = _world.players.get_node("1")
	_context.players.append(_context.actor)
	await _arrival()
	await _optics()
	await _trials()
	await _investigations()
	await _lance()
	await _yael()
	await _environments()
	_world.queue_free()
	for player in root.get_node("AudioManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await _wait(32)
	print("%s %d room visits, %d operations, %d votes, %d checks, %d failures, %d captures" %
			["PASS" if not _failures else "FAIL", _epoch, _actions, _votes, _checks, _failures, _shots])
	quit(1 if _failures else 0)
