extends Node2D
## Inspectable artifacts have a shared glint. Their actual sprite and shadow
## stay at the room's depth. Memory clues are echoes until the layer is active.
const Art := preload("res://scripts/art/room_art.gd")
const PIECES := {
	"Notes": Art.SCROLL, "Archive": Art.JOURNALS, "ObservatoryRoad": Art.SCROLL,
	"Threads": Art.PUPPET, "Gears": Art.GEARS, "Luggage": Art.LUGGAGE, "Meal": Art.MEAL,
	"Message": Art.LETTER, "Cylinder": Art.CYLINDER, "ChallengePlaque": Art.MEMORIAL,
	"TrialExcerpt": Art.SCROLL, "Chapter4Route": Art.SIGN, "ArchiveIndex": Art.JOURNALS,
	"RenzRoute": Art.SIGN, "AnchorNotes": Art.JOURNAL, "OldSlots": Art.MEMORIAL,
	"Fragments": Art.LOCKET, "Recorder": Art.RECORDER, "Hinges": Art.HINGES,
	"Strip": Art.SCROLL, "EditedPoster": Art.POSTER, "AudienceGaze": Art.GUEST,
	"WornCostume": Art.COSTUME, "BeamEngraving": Art.HINGES, "CancelledProgram": Art.POSTER,
	"PrivateBoxFigures": Art.ECHO, "OccupiedAudience": Art.GUEST, "HonoringCrowd": Art.GUEST,
	"MemoryResult": Art.SCROLL, "BrokenTrophy": Art.TROPHY, "AlteredPlaque": Art.MEMORIAL,
	"AccessNote": Art.LETTER, "ImpactInstructions": Art.JOURNAL, "Hoofprints": Art.PRINTS,
	"PerspectiveInstructions": Art.SCROLL, "OriginalRecord": Art.JOURNAL, "RouteMarker": Art.SIGN,
	"Investigation": Art.DEDUCTION, "PerformanceTable": Art.DEDUCTION,
	"ChampionDeduction": Art.DEDUCTION, "GazeDeduction": Art.DEDUCTION, "Deduction": Art.DEDUCTION,
	"SharedTable": Art.SUPPER, "Repair": Art.TOOLBOX, "Recovery": Art.KEY, "MusicBox": Art.MUSIC_BOX,
}
var _art := -1
var _base := Vector2.ZERO
var _size := Vector2(26, 24)
var _pin := Vector2(12, -21)
var _layer := -1
var _active := true
var _read_key := ""
var _read := false
var _case: InvestigationDefinition
var _feedback: Node2D
var _progress := ""
var _ready_to_solve := false
var _glint: PixelSheet
var _age := 0.0
var _step := 0


func _ready() -> void:
	var parent := get_parent()
	var key := String(parent.name)
	# Moving puzzle mechanisms and route gates provide their own indicators.
	if not visible or parent is RoomExit or "snap_positions" in parent or "positions" in parent or "discovered_key" in parent:
		visible = false
		set_process(false)
		return
	z_index = 0
	texture_filter = TEXTURE_FILTER_NEAREST
	_art = PIECES.get(key, -1)
	if "required_layer" in parent:
		_layer = parent.required_layer
	if "evidence_key" in parent:
		_read_key = parent.evidence_key
	if "definition" in parent and parent.definition is InvestigationDefinition:
		_case = parent.definition
		_read_key = _case.completion_key
	elif key == "Recovery":
		_read_key = "yhuan_dropout_bypassed"
	if _layer != -1 or not _read_key.is_empty():
		_feedback = preload("res://scripts/art/puzzle_response.gd").new()
		StoryManager.state_changed.connect(_refresh)
		_refresh()
	match key:
		"Recovery":
			_art = Art.CONSOLE
			_size = Vector2(40, 35)
		"SharedTable":
			_base.y = -32
			_size = Vector2(59, 46)
			parent.get_node("EnvironmentArt").hide()
		"Record":
			# Chapter 5 already has an engraved tablet, desk or stone lectern.
			_pin = Vector2(14, -40)
			if parent.get_parent().get_parent().room_id in [&"NimChamber", &"VitalThreshold"]:
				_art = Art.JOURNAL
		"Orchard": _pin = Vector2(-15, -19)
		"Brace", "Canal": _pin = Vector2(-5, -8)
		"Terminal":
			if parent.has_node("Visual"):
				_pin = Vector2(18, -38)
			else:
				_art = Art.ANCHOR
				_size = Vector2(33, 39)
		"Regulator", "PulseLamp": _pin = Vector2(15, -43)
		"Notes", "Archive":
			var label := parent.get_node_or_null("Label") as Label
			if label:
				_art = Art.SCORE if key == "Notes" else Art.SPEAKER
				label.position.y = -49
				if label.text == "REFERENCE":
					label.position = Vector2(-57, -52)
					label.size.x = 72
					label.add_theme_font_override("font", MidnightUI.SMALL)
					label.add_theme_font_size_override("font_size", MidnightUI.DETAIL)
				label.add_theme_color_override("font_color", Color("ffeab9"))
				label.add_theme_color_override("font_outline_color", Color("0a0918"))
				label.add_theme_constant_override("outline_size", 4)
			elif key == "Notes":
				_size = Vector2(26, 18)
		"Hoofprints": _size = Vector2(42, 32)
		_:
			var sprite := parent.get_node_or_null("EnvironmentArt") as Sprite2D
			if sprite and sprite.texture:
				_pin = sprite.position + Vector2(sprite.texture.get_width() * 0.36, -sprite.texture.get_height() * 0.35)
	match _art:
		Art.SCROLL: _size = Vector2(27, 18)
		Art.LETTER: _size = Vector2(26, 16)
		Art.DEDUCTION: _size = Vector2(38, 32)
		Art.GEARS, Art.CYLINDER: _size = Vector2(34, 19)
		Art.PUPPET, Art.COSTUME: _size = Vector2(27, 36)
		Art.LUGGAGE, Art.MEAL, Art.MUSIC_BOX: _size = Vector2(35, 28)
		Art.MEMORIAL, Art.JOURNALS: _size = Vector2(30, 30)
	if _art >= 0:
		_pin = (_base + Vector2(_size.x * 0.45, -_size.y * 0.92)).round()
	_glint = PixelSheet.new(&"attack-glint")
	_age = fposmod(global_position.x * 0.13 + global_position.y * 0.57, 3.0)


func _refresh(_revision := 0) -> void:
	_active = _layer < 0 or int(bool(StoryManager.get_global("masks_memory_active", false))) == _layer
	_read = not _read_key.is_empty() and bool(StoryManager.get_global(_read_key, false))
	if _case:
		var found := 0
		for key in _case.required_evidence:
			if StoryManager.get_global(key, false):
				found += 1
		_ready_to_solve = found == _case.required_evidence.size()
		var progress := int(StoryManager.get_global(_case.progress_key, 0))
		_progress = "Clues %d/%d" % [found, _case.required_evidence.size()]
		if _ready_to_solve:
			_progress = "Step %d/%d" % [mini(progress + 1, _case.steps.size()), _case.steps.size()]
		if _case.puzzle_id == "yhuan_clock" and not StoryManager.get_global("yhuan_dropout_bypassed", false):
			_progress = "Bypass needed"
			_ready_to_solve = false
		if _read:
			_progress = "Solved"
		_feedback.observe(self, _progress, &"holy-cast" if _read else &"star-burst-pickup", Vector2(0, -20))
	elif _read_key == "yhuan_dropout_bypassed":
		var retries := clampi(int(StoryManager.get_global("yhuan_recovery_attempt", 0)), 0, 3)
		_progress = "Retry %d/3" % retries if retries < 3 else "Bypass"
		if _read:
			_progress = "Bypassed"
		_feedback.observe(self, _progress, &"holy-cast" if _read else &"attack-glint", Vector2(0, -23))
	else:
		_feedback.observe(self, Vector2i(int(_active), int(_read)),
				&"attack-glint" if _active else &"", Vector2(0, -18), 0.54)
	set_process(_active and not _read)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age = fmod(_age + delta, 3.0)
	var next := mini(10, floori(_age * 10))
	if next != _step:
		_step = next
		queue_redraw()


func _draw() -> void:
	if not _glint:
		return
	var tint := Color("efe1d9") if _layer != 1 else Color("bddcff")
	if not _active:
		tint = Color(0.51, 0.60, 0.89, 0.43)
	if _art >= 0:
		if _active:
			Art.shadow(self, _base.x, _base.y, _size.x * 1.46, 11)
		if _art == Art.DEDUCTION:
			Art.place(self, Art.DESK, 0, 0, 51, 35)
			Art.place(self, _art, 0, -14, 21, 18, tint)
		else:
			Art.place(self, _art, _base.x, _base.y, int(_size.x), int(_size.y), tint)
	if not _progress.is_empty():
		var caption := Vector2(0, -46)
		if _case and _case.puzzle_id == "masks_copies":
			caption = Vector2(-79, -15)
		Art.plaque(self, _progress, caption, MidnightUI.MINT if _read else MidnightUI.PAPER, _ready_to_solve)
		if _ready_to_solve:
			Art.light(self, Vector2(0, -20), 48, 42, Color(Art.HONEY, 0.33))
	if _active and not _read:
		Art.light(self, _pin, 21, 20, Art.FROST if _layer == 1 else Art.HONEY)
		_glint.draw(self, _step if _step < 10 else 2, _pin, 0.43, Color(1, 1.4, 2.0) if _layer == 1 else Color.WHITE)
	elif _active and _read and _progress.is_empty():
		Art.place(self, Art.FEATHER, _pin.x, _pin.y + 3, 12, 15, MidnightUI.MINT)
