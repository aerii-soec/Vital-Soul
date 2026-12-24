extends SceneTree
## Host transactions plus the same local presentation a replica sees.
## Run with --headless --audio-driver Dummy --fixed-fps 60. To record the
## actual rooms, run with a GPU instead and pass -- --capture-puzzles.
const Kind := PulsePuzzleDefinition.Kind
const PUZZLES := [
	"PulseworksLane", "MaintenanceJunction", "WilsonWorkshop",
	"ConduitGallery", "SyncCourt", "RelayApproach",
	"ResonanceAvenue", "HarmonyPlaza", "RoyalSoundworks",
	"ConnectionPath", "StillwaterCrossing", "LinkedGardens",
	"Rootway", "MemoryGarden", "SoulHall",
]
var _story: Node
var _room: Node
var _puzzle: Node
var _context: RefCounted
var _capture := false
var _checks := 0
var _failures := 0
var _steps := 0
var _lights := 0
var _shots := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL ", _room.room_id if is_instance_valid(_room) else "registry", " ", detail)


func _act(id: String, accepted := true) -> void:
	var target := _puzzle.get_node(id)
	var version := int(target.revision)
	var result: RefCounted = _room.apply_interaction(target, version, _context)
	_check(result.success == accepted, "%s expected %s, got %s" % [id, accepted, result.message])
	_check(target.revision == version + int(accepted), "%s revision" % id)
	if accepted:
		_check(not _room.apply_interaction(target, version, _context).success, "%s stale write" % id)
	_steps += 1


func _shot(tag: String) -> void:
	if not _capture:
		return
	await RenderingServer.frame_post_draw
	var file := "user://pulse_review/%s-%s.png" % [_room.room_id, tag]
	_check(root.get_texture().get_image().save_png(file) == OK, file)
	_shots += 1


func _layout() -> void:
	var boxes: Array[Rect2] = []
	var titles: Array[String] = []
	for label: Label in _puzzle.find_children("*", "Label", true, false):
		if not label.is_visible_in_tree():
			continue
		var area := label.get_global_rect()
		var words := label.text
		_check(not words.is_empty() and not "?" in words, "invalid caption " + words)
		_check(Rect2(0, 0, 640, 360).encloses(area), "off screen " + words)
		for i in boxes.size():
			_check(not boxes[i].intersects(area), "overlap %s with %s" % [titles[i], words])
		boxes.append(area)
		titles.append(words)
		var font := label.get_theme_font("font")
		for line in words.split("\n"):
			_check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1,
					label.get_theme_font_size("font_size")).x <= area.size.x, "clipped " + line)
	_check(_puzzle._view._effects._cues.size() <= 5, "effect cap")
	_check(_puzzle._view._values == _puzzle._values(), "state mismatch")


func _scan(round_index: int, tag: String) -> void:
	var seen := PackedInt32Array()
	var last := -1
	var clock := 0.0
	var last_change := 0.0
	# Timers advance in simulation seconds. Keep the same 1/30 s tolerance
	# at the reference 60 Hz and allow one late display frame either side.
	var tolerance := 1.0 / 30.0
	while _puzzle._playing and clock < 8.33:
		var lit := int(_story.get_global(_puzzle.definition.signal_light_key))
		if lit != last:
			if clock > 0.0:
				var expected := 0.75 if lit < 0 else 0.35
				_check(absf(clock - last_change - expected) <= tolerance, "lamp duration %.3f s" % (clock - last_change))
			last_change = clock
			tolerance = 1.0 / 30.0
			for i in 4:
				var lamp := _puzzle.get_node("Panel%d/Indicator" % i)
				_check(lamp.active == (lit == i), "lamp %d, host %d" % [i, lit])
				_check(("SCAN" in lamp._caption.text) == (lit == i), "scan label %d" % i)
			if lit >= 0:
				seen.append(lit)
				_lights += 1
			if seen.size() == 1:
				await _shot(tag + ("-dark" if lit < 0 else "-lit"))
			last = lit
		await process_frame
		var delta := root.get_process_delta_time()
		clock += delta
		tolerance = maxf(tolerance, delta * 2.0)
	_check(not _puzzle._playing and last == -1, "end of scan")
	_check(seen == _puzzle.definition.sequences[round_index], "displayed pattern %s" % [seen])


func _signal() -> void:
	_act("Replay")
	_act("Panel0", false)
	_act("Replay", false)
	_act("Reset")
	_check(not _puzzle._playing and _puzzle._last_light == -1, "reset scan")
	_act("Replay")
	await _scan(0, "replay")
	_act("Panel%d" % ((_puzzle.definition.sequences[0][0] + 1) % 4))
	await _scan(0, "mismatch")
	for round_index in _puzzle.definition.sequences.size():
		if round_index:
			await _scan(round_index, "round%d" % (round_index + 1))
		for id in _puzzle.definition.sequences[round_index]:
			# Debounce is measured against wall time, even in fixed-fps tests.
			while Time.get_ticks_msec() - _puzzle._last_signal_time < 185:
				OS.delay_msec(6)
			_act("Panel%d" % id)
		_check(_puzzle._values()[0] == round_index + 1, "accepted round")


func _solve() -> void:
	var spec: Resource = _puzzle.definition
	if spec.kind == Kind.SIGNAL:
		await _signal()
		return
	_act("Panel0")
	_act("Reset")
	_check(_puzzle._values() == [0, 0, 0], "reset values")
	var presses: Vector3i = spec.target
	match spec.kind:
		Kind.CALIBRATION:
			presses = Vector3i(2, 1, 1) if spec.cycle_size == 3 else Vector3i(2, 2, 2)
		Kind.LINKED_NODES:
			presses = Vector3i.ONE
		Kind.ECHO_BRIDGE:
			var bridge := _room.get_node("GardenPresentation")
			_check(not bridge.get_node("BridgeBlocker/CollisionShape2D").disabled, "premature crossing")
			_check(bridge._bloom._cues.is_empty(), "unexpected bridge cue")
			_act("Panel0")
			_act("Panel0", false)
			_act("Panel1")
			_check(_puzzle._view._pending, "pending echo")
			await create_timer(2.06).timeout
			_check(_puzzle._values()[1] == 1, "first echo")
			presses = Vector3i(1, 0, 1)
	for i in 3:
		for press in presses[i]:
			_act("Panel%d" % i)
		for tick in 6:
			await process_frame
		_layout()
		if i == 0:
			await _shot("working")
		if spec.kind == Kind.CALIBRATION:
			for j in 3:
				var instrument := _puzzle.get_node("Panel%d/Indicator" % j)
				_check(str(instrument.output) + " / Target " + str(spec.target[j]) in instrument._caption.text, "coupled gauge missing")
	if spec.kind == Kind.ECHO_BRIDGE:
		await create_timer(2.06).timeout
		_check(not _puzzle._view._pending, "mirror settled")
		var bridge := _room.get_node("GardenPresentation")
		_check(bridge.get_node("BridgeBlocker/CollisionShape2D").disabled, "completed bridge still closed")
		_check(bridge._bloom._cues.size() == 3, "missing bank lights")


func _run() -> void:
	_capture = "--capture-puzzles" in OS.get_cmdline_user_args()
	if _capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://pulse_review"))
	_story = root.get_node("StoryManager")
	root.get_node("AudioManager")._ending = "puzzle_test"
	_context = load("res://scripts/interaction/interaction_context.gd").new()
	_context.actor = load("res://scenes/player/player.tscn").instantiate()
	_context.players.append(_context.actor)
	var count := 0
	for definition in load("res://tests/world_scenery_test.gd").catalog():
		if String(definition.room_id) not in PUZZLES:
			continue
		_story.reset_campaign()
		_room = definition.scene.instantiate()
		root.add_child(_room)
		_puzzle = _room.get_node("Objects/Puzzle")
		for i in 8:
			await process_frame
		_layout()
		await _shot("start")
		await _solve()
		for i in 8:
			await process_frame
		_layout()
		_check(_story.get_global(_puzzle.definition.completion_key, false), "unsolved")
		_check(_puzzle._view._done, "missing completion presentation")
		await _shot("solved")
		var saved: Array = _puzzle._values()
		_act("Reset")
		_check(_puzzle._values() == saved, "reset revoked completed puzzle")
		_room.queue_free()
		await process_frame
		_room = definition.scene.instantiate()
		root.add_child(_room)
		await process_frame
		_puzzle = _room.get_node("Objects/Puzzle")
		_check(_puzzle._view._done and _puzzle._view._effects._cues.is_empty(), "restored visual")
		if _room.room_id == &"StillwaterCrossing":
			_check(_room.get_node("GardenPresentation")._bloom._cues.is_empty(), "replayed bridge cue")
		print("Verified ", definition.room_id)
		_room.queue_free()
		await process_frame
		count += 1
	_check(count == PUZZLES.size(), "missing puzzle")
	_context.actor.free()
	for player in root.get_node("AudioManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	for i in 20:
		await process_frame
	print("%s %d puzzles, %d operations, %d lights, %d checks, %d failures, %d captures" %
			["PASS" if not _failures else "FAIL", count, _steps, _lights, _checks, _failures, _shots])
	quit(1 if _failures else 0)
