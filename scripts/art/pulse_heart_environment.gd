@tool
extends "res://scripts/art/ambient_canvas.gd"
## The same four seals appear on the archive binding and at the threshold.
@export var approach := false:
	set(value):
		approach = value
		queue_redraw()

const COLORS := [Color("f2b34f"), Color("65d6eb"), Color("b98be9"), Color("86db80")]
const Art := preload("res://scripts/art/room_art.gd")
const CORE := Vector2(320, 87)
const SOCKETS := [Vector2(320, 34), Vector2(278, 84), Vector2(362, 84), Vector2(320, 141)]
var _pulse_state := ""


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		StoryManager.state_changed.connect(_story_changed)
		_story_changed(0)


func _story_changed(_revision: int) -> void:
	var value := String(StoryManager.get_global("great_pulse_final_state", ""))
	if value == _pulse_state:
		return
	_pulse_state = value
	queue_redraw()


func _strength(slot: int) -> float:
	# The epilogue decides the outcome. These are strictly local light cycles.
	match _pulse_state:
		"dying": return 0.0
		"distributed": return 0.70 + 0.30 * sin(phase * TAU / 40.0 - slot * TAU / 4.0)
		"unstable": return 0.51 + 0.42 * sin(phase * TAU / (17 + slot * 3) + slot)
		"stable": return 0.77 + 0.12 * sin(phase * TAU / 33.0)
	return 0.55 + 0.26 * cos(phase * TAU / 37.0)


func _draw() -> void:
	if approach:
		_vestibule()
	else:
		_heart()
	# Keep these inlays below the bottom of the wall, clear of both exits.
	for i in 4:
		var y := (238 if approach else 260) + i * 7
		var strength := _strength(i)
		var tint := Color(COLORS[i], 0.07 + strength * 0.14)
		Art.strand(self, Art.Strand.SILK, Vector2(88, y), Vector2(555, y), 5, tint)
		if strength > 0:
			var x := (phase * 4 + i * 116) % 466
			Art.light(self, Vector2(88 + (465 - x if i % 2 else x), y), 37, 6, Color(COLORS[i], strength * 0.38))


func _heart() -> void:
	var beat := _strength(0)
	if beat > 0:
		Art.light(self, CORE, 82, 109, Color(1, 0.65, 0.2, 0.54 * beat))
		Art.light(self, CORE, 14, 29, Color(1, 0.94, 0.73, 0.95 * beat))
	for i in 4:
		var strength := _strength(i)
		if strength <= 0:
			continue
		var at: Vector2 = SOCKETS[i]
		Art.light(self, at, 49, 58, Color(COLORS[i], 0.65 * strength))
		var t := (phase + i * 5) % 24 / 24.0
		if _pulse_state == "distributed":
			t = 1.0 - t
		Art.light(self, at.lerp(CORE, t), 16, 18, Color(COLORS[i], strength * 0.71))


func _vestibule() -> void:
	for slot in 4:
		var x := 102 + slot * 145
		var tint: Color = COLORS[slot]
		var strength := _strength(slot)
		Art.light(self, Vector2(x, 105), 131, 184, Color(tint, 0.36 * strength))
		Art.light(self, Vector2(x, 185), 71, 33, Color(tint, 0.28 * strength))
		Art.shadow(self, x, 168, 79)
		Art.place(self, Art.MEMORIAL, x, 171, 84, 98, Color("9c9ab2"))
		var gem := Vector2(x, 112)
		Art.place(self, Art.WILL_CREST + slot, x, 127, 31, 30, Color.WHITE if strength else Color("444051"))
		Art.light(self, gem, 45, 48, Color(tint, 0.54 * strength))
