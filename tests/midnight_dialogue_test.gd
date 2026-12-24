extends SceneTree
## Automated wrapping, paging and input checks for the production dialogue scene.
const EXAMPLE := "A town is not just where people sleep. It is all the small things they expect to still be there tomorrow."
var box: Node
var failures := 0
var checks := 0
var _entries := 0
var _page_count := 0
var _source := ""
var _texts: Array[Dictionary] = []
var _missing := {}
var _reviewed := {}
var _seen := {}
var _assigned := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	if failures < 25: push_error("%s | %s" % [_source, message])
	failures += 1

func collect(path: String) -> void:
	for name in DirAccess.get_directories_at(path): collect(path.path_join(name))
	for file in DirAccess.get_files_at(path):
		if not file.ends_with(".json"): continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path.path_join(file)))
		for node in data.get("nodes", []):
			if not node.has("text"): continue
			var entry := {"text": node.text, "speaker": node.get("speaker",""), "choices": node.get("choices",[]),
				"id": path.path_join(file) + "/" + node.id, "dialogue_id": data.id, "node_id": node.id}
			_texts.append(entry)

func fixture(speaker: String, text: String, choices := [], driver := true, graph := "", beat := "") -> void:
	box._present({"active": true, "speaker": speaker, "text": text, "dialogue_id": graph,
		"node_id": beat if not beat.is_empty() else _source,
		"choices": choices, "driver_peer": 1, "can_control": driver})

func check_catalogue() -> void:
	DialoguePortrait.load_catalogue()
	var art := {}
	var names := {}
	for id: String in DialoguePortrait.characters:
		_source = id
		var info: Dictionary = DialoguePortrait.characters[id]
		for alias in info.speakers: names[alias] = true
		check(ResourceLoader.exists(info.frames, "SpriteFrames"), "Original sprite is missing")
		var path := DialoguePortrait.DIRECTORY + id + ".png"
		check(ResourceLoader.exists(path, "Texture2D"), "Missing portrait texture")
		if not ResourceLoader.exists(path): continue
		var sheet: Texture2D = load(path)
		var image := sheet.get_image()
		var side := sheet.get_height()
		var poses := DialoguePortrait.expressions(id)
		check(side == 56 and sheet.get_width() == side * poses.size(), "Wrong portrait strip dimensions")
		for i in poses.size():
			var tile := image.get_region(Rect2i(i * side, 0, side, side))
			var key := hash(tile.get_data())
			check(not art.has(key), "Duplicate portrait frame from " + str(art.get(key, "")))
			check(tile.get_used_rect().has_area() and tile.detect_alpha() == Image.ALPHA_BIT, "Empty, soft or opaque " + poses[i])
			art[key] = id + "." + poses[i]
	for entry in _texts:
		_source = entry.id
		var graph: Dictionary = DialoguePortrait.cues.get(entry.dialogue_id, {})
		check(graph.has(entry.node_id), "Entry has not been reviewed")
		var cue: String = graph.get(entry.node_id, "")
		_reviewed[entry.dialogue_id + "/" + entry.node_id] = true
		if cue.is_empty():
			check(not names.has(entry.speaker), "Speaker lacks expression")
			continue
		_assigned += 1
		var id := cue.get_slice(".", 0)
		var info: Dictionary = DialoguePortrait.characters.get(id, {})
		check(not info.is_empty() and entry.speaker in info.get("speakers", []), "Unknown or mismatched speaker " + cue)
		check(cue in art.values(), "No matching expression " + cue)
		_seen[id] = true
	check(_seen.size() == DialoguePortrait.characters.size(), "Unused or unknown speakers")
	for graph: String in DialoguePortrait.cues:
		for node: String in DialoguePortrait.cues[graph]:
			_source = graph + "/" + node
			check(_source in _reviewed, "Orphaned cue")
	print("[UI] ", art.size(), " portraits, ", _seen.size(), " speakers, ", _assigned, " assignments, ", _reviewed.size(), " reviewed")

func check_page() -> void:
	var label: Label = box.label
	var footer: Control = box.footer
	var body: Control = box.body
	var panel: Control = box.panel
	var info := " label %s, needed %s, body %s, text %s" % [label.size, label.get_minimum_size(), body.size, label.text.left(38)]
	check(label.get_minimum_size().y <= body.size.y, "Clipped text" + info)
	check(label.size.y <= body.size.y and label.size.x <= body.size.x, "Page outgrew body" + info)
	check(body.get_rect().end.y < footer.position.y, "Footer overlaps body")
	check(footer.get_rect().end.y <= panel.size.y, "Footer outside panel")
	check(root.get_visible_rect().encloses(panel.get_global_rect()), "Panel fits viewport")
	if box.portrait.visible:
		var face: Rect2 = box.portrait.get_rect()
		check(root.get_visible_rect().encloses(box.portrait.get_global_rect()), "Portrait in viewport")
		check(face.size.x == face.size.y and face.position.y < 0 and face.end.y > 0, "Portrait overlap")
		check(face.end.x + 20 <= box.speaker.position.x and face.end.y + 5 <= body.position.y, "Portrait clears header and body")
		check(body.size.x == footer.size.x, "Portrait preserves body width")
		check(box.portrait._sheets.size() <= DialoguePortrait.CACHE_SIZE, "Bounded texture cache")
	if box.speaker.visible:
		check(box.speaker.get_rect().end.y < body.position.y, "Name overlaps body")
		check(box.speaker.get_minimum_size().y <= box.speaker.size.y, "Name clips")
	else:
		check(body.position.y < 14, "Narration reclaimed header space")
	_page_count += 1

func check_pages(text: String) -> void:
	var collected := ""
	var frame: Rect2 = box.panel.get_global_rect()
	var pages: MidnightPages = box._pages
	for i in pages.starts.size():
		check(pages.starts[i] == collected.length(), "Source offset preserved")
		var page: String = box.label.text
		collected += page
		if not pages.last() and text.substr(collected.length(), 1) == "\n": collected += "\n"
		check(frame == box.panel.get_global_rect(), "Stable page frame")
		check_page()
		if pages.last(): break
		pages.advance()
		box._set_page()
	check(collected == text, "Source text preserved across pages")

func corpus() -> void:
	for entry in _texts:
		_source = entry.id
		fixture(entry.speaker, entry.text, entry.choices, false, entry.dialogue_id, entry.node_id)
		var cue: String = DialoguePortrait.cues.get(entry.dialogue_id, {}).get(entry.node_id, "")
		check(box.portrait.visible == (not cue.is_empty()), "Portrait visibility")
		if not cue.is_empty():
			check(box.portrait.actor + "." + box.portrait.expression == cue, "Incorrect expression " + cue)
		for c in entry.text + entry.speaker:
			if c not in ["\n", "\r", "\t"] and not box.label.get_theme_font("font").has_char(c.unicode_at(0)): _missing[c] = true
		check_pages(entry.text)
		if not entry.choices.is_empty():
			await process_frame
			await process_frame
			check(box.choices.visible, "Choices visible on final page")
			for button: Button in box.choices.get_children():
				check(box.footer.get_global_rect().encloses(button.get_global_rect()), "Choice fits " + button.text)
				check(button.size.y >= 44, "Choice has touch height")
				check(button.disabled, "Observer cannot answer")
		_entries += 1
	print("[UI] ", root.get_visible_rect().size, " cumulative texts=", _entries, " pages=", _page_count, " extra glyphs=", _missing.keys())

func settle(frames := 3) -> void:
	for i in frames: await process_frame

func finger(point: Vector2, down: bool, index := 0, cancelled := false) -> void:
	var tap := InputEventScreenTouch.new()
	tap.position = point
	tap.index = index
	tap.pressed = down
	tap.canceled = cancelled
	root.push_input(tap, true)

func mouse(point: Vector2, down: bool, synthetic := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.device = -1 if synthetic else 0
	event.pressed = down
	root.push_input(event, true)

func press_key(echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.physical_keycode = KEY_E
	event.echo = echo
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func inputs() -> void:
	_source = "typewriter"
	var profile := root.get_node("SaveManager")
	# Use an in-memory test setting to avoid writing the local profile.
	var previous: Dictionary = profile._profile.duplicate(true)
	profile._profile["settings"] = previous.get("settings", {}).duplicate(true)
	profile._profile.settings["text_speed"] = 1.0
	root.size = Vector2i(1280, 720)
	await settle()
	var msg := (EXAMPLE + " ").repeat(7)
	var options := [{"id": "yes", "text": "Go on."}, {"id": "no", "text": "Wait."}]
	Input.action_press("interact")
	fixture("Leynard", msg, options, true, "first_beat_town_leynard", "before")
	await settle(8)
	var frame: Rect2 = box.panel.get_global_rect()
	var point: Vector2 = box.portrait.get_global_rect().position + Vector2(22, 14)
	check(not frame.has_point(point) and box.portrait.visible, "Test the exposed top half of the frame")
	var line_count: int = box.label.get_line_count()
	var page_text: String = box.label.text
	check(box._release_gate and box._typing, "Open while holding Interact")
	finger(point, false)
	press_key()
	check(box._typing and box._pages.index == 0, "Opening input does not skip")
	Input.action_release("interact")
	await settle(3)
	check(not box.choices.visible and box.label.visible_characters > 0, "Revealing before choices")
	check(box.label.text == page_text and box.label.get_line_count() == line_count, "Stable pre-shaped page")
	check(box.panel.get_global_rect() == frame, "No reveal reflow")
	finger(point, true)
	finger(point, false, 0, true)
	finger(point, true)
	finger(point + Vector2(30, 0), false)
	check(box._typing, "Cancelled or dragged tap cannot skip")
	finger(point, true)
	finger(point, true, 1)
	finger(point, false, 1)
	await settle(3)
	check(box._typing, "Held finger and second thumb do not skip")
	finger(point, false)
	mouse(point, true, true)
	mouse(point, false, true)
	check(not box._typing and box._pages.index == 0, "One tap plus emulation reveals once")
	check(box.continue_button._message == "Tap to Continue", "Touch prompt")
	check(box.panel.get_global_rect() == frame, "Input switch preserves frame")
	var prompt: Vector2 = box.footer.get_global_rect().end - Vector2(33, 12)
	finger(prompt, true)
	finger(prompt, false)
	check(box._pages.index == 1 and box._typing, "Prompt advances exactly one page")
	press_key(true)
	check(box._typing, "Key echo ignored")
	press_key()
	check(not box._typing and box._pages.index == 1, "Keyboard reveals")
	check(box.continue_button._key == "E" and box.continue_button._message == "Continue", "Mapped key prompt")
	await settle()
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	root.push_input(pad, true)
	pad.pressed = false
	root.push_input(pad, true)
	check(box._pages.index == 2 and box._typing, "Controller advances once")
	check(box.portrait.actor == "leynard" and box.portrait.expression == "worried", "Stable through three pages")
	check(box.continue_button._key == "A", "Mapped gamepad prompt")
	await settle(8)
	var anchor: int = box._pages.starts[box._pages.index] + int(box._characters)
	root.size = Vector2i(800, 360)
	await settle()
	var after: int = box._pages.starts[box._pages.index] + int(box._characters)
	check(after >= anchor and after < anchor + 30, "Resize retains current character")
	check(box.label.text == box._pages.page(), "Full page retained when reflowing")
	check_page()
	var limit := 60
	while not box.choices.visible and limit > 0:
		check(not box._pages.last() or box._typing, "No premature choices")
		point = box.panel.get_global_rect().get_center()
		mouse(point, true)
		mouse(point, false)
		limit -= 1
		await settle(1)
	check(box._pages.last() and box.choices.visible, "Only final reveal unlocks choices")
	var selected := []
	for button: Button in box.choices.get_children():
		button.pressed.connect(func() -> void: selected.append(button.text))
	var answer: Vector2 = box.choices.get_child(1).get_global_rect().get_center()
	finger(answer, true)
	finger(answer, false)
	mouse(answer, true, true)
	mouse(answer, false, true)
	check(selected == ["Wait."], "Touch selects exactly once")
	profile._profile = previous
	box._present({"active": false})
	await settle()
	check(not box._typing and box._reveal.is_stopped() and not box.is_processing_input(), "Closing releases timer and input")
	check(not box.portrait.visible and box.portrait.actor.is_empty() and box.portrait._fade == null, "No stale portrait on close")

func switches() -> void:
	_source = "speaker transitions"
	const ID := "first_beat_leynard_after_battle"
	for item in [["peace0", "Leynard", "happy"], ["peace1", "Leynard", "sad"], ["common", "Mara", "firm"],
			["fight1", "Leynard", "angry"], ["death_line", "Mara", "sad"]]:
		fixture(item[1], "Translated line", [], true, ID, item[0])
		check(box.portrait.actor == item[1].to_lower() and box.portrait.expression == item[2], "Immediate speaker change")
	var before: Rect2 = box.panel.get_rect()
	fixture("Record", "An unsigned page.")
	check(not box.portrait.visible and box.panel.get_rect() == before, "Record hides portrait without moving panel")
	fixture("", "An empty road.", [], true, ID, "peace0")
	check(not box.portrait.visible and box.body.position.y < 14, "Narration clears header")
	DialoguePortrait.cues["test"] = {"absent": "leynard.missing", "unknown": "nobody.happy"}
	fixture("Leynard", "New text", [], true, "test", "absent")
	check(box.portrait.actor == "leynard" and box.portrait.expression == "neutral", "Same actor fallback")
	fixture("Nobody", "New text", [], true, "test", "unknown")
	check(not box.portrait.visible, "Unknown speaker has no substitute")
	DialoguePortrait.cues.erase("test")
	box._present({"active": false})
	fixture("Leynard", EXAMPLE, [], true, "first_beat_town_leynard", "before")
	check(box.portrait.visible and box.portrait.expression == "worried", "Reopen restores active face")
	box._present({"active": false})

func _run() -> void:
	root.borderless = true
	box = load("res://scenes/dialogue/dialogue_box.tscn").instantiate()
	root.add_child(box)
	collect("res://data/dialogue")
	check(not _texts.is_empty(), "Found dialogue corpus")
	check_catalogue()
	await settle()
	for physical in [Vector2i(1280, 720), Vector2i(800, 360), Vector2i(1024, 768)]:
		root.size = physical
		await settle()
		_source = "warmup"
		fixture("Leynard", EXAMPLE, [], true, "first_beat_town_leynard", "before")
		await settle()
		check(box.label.get_line_count() == 2 and box._pages.last(), "Original Leynard line fits")
		await corpus()
	check(_missing.is_empty(), "Missing glyphs in the dialogue corpus")
	_source = "newlines"
	for msg in ["jumping glyphs", "  Hello?\n\nYes.\n\nGood.\n", "Long unbroken " + "pqgyj".repeat(115),
			"\nA\nB\nC\nD\nE\n", EXAMPLE.repeat(6), "Ángel — 'Hello.'…\n\n" + EXAMPLE, "a b ".repeat(300)]:
		fixture("The guardian of every door on this road ".repeat(3), msg)
		await settle()
		check_pages(msg)
	box._present({"active": false})
	await inputs()
	switches()
	box.queue_free()
	await settle()
	print("PASS" if not failures else "FAIL", ": ", _entries, " dialogue entries, ", _page_count, " pages, ", checks, " checks, ", failures, " failures")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(0 if failures == 0 else 1)
