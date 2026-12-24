@tool
extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## Preserved reactions. Only the memory layer shows the recorded applause.
@export var seats: int = 12
@export var seat_spacing: float = 20.0
@export var gaze_target := Vector2(80, -80)
@export var investigating := false
@export var private_box := false
@export var fade_after_flag := ""
var _applause := false
var _faded := false
var _named := false


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		StoryManager.state_changed.connect(_changed)
		_changed()


func pulse(level: int) -> void:
	_applause = level > 0
	queue_redraw()


func _changed(_revision := 0) -> void:
	_faded = not fade_after_flag.is_empty() and bool(StoryManager.get_global(fade_after_flag, false))
	_named = private_box and bool(StoryManager.get_global("masks_private_box_memory_seen", false))
	queue_redraw()


func _draw() -> void:
	if _faded:
		return
	if private_box:
		_patrons()
		return
	for i in mini(seats, 24):
		var p := Vector2(i % 6 * seat_spacing, floori(i / 6.0) * 23)
		Art.shadow(self, p.x, p.y, 19, 6)
		var actor := Art.GUEST if i % 3 == 0 else Art.ECHO
		var direction := (gaze_target - p).normalized()
		var width := 17 if direction.x >= 0 else -17
		if seats == 1:
			width = 21
		Art.place(self, actor, p.x, p.y, width, 27 if seats == 1 else 24, Color("e2dbf7ed"))
		if seats > 1:
			var blink := 0.45 + 0.24 * sin(phase * TAU / 16.0 + i)
			Art.light(self, p + Vector2(0, -18) + direction * 3, 6, 5, Color(Art.HONEY, blink))
			if _applause or investigating or i % 3 == 0:
				Art.applause(self, p, phase + i % 2, _applause)
	if investigating:
		# Three light trails converge on the existing performance mark.
		var origin := Vector2((seats - 1) * seat_spacing / 2.0, -33)
		var dest := gaze_target + Vector2(0, -6)
		Art.strand(self, Art.Strand.SILK, origin, dest, 6, Color(1, 0.82, 0.48, 0.5))
		var t := (phase + int(global_position.x) / 23) % 23 / 23.0
		var glint := origin.lerp(dest, t)
		Art.light(self, glint, 20, 17, Color(Art.HONEY, 0.45))
		Art.place(self, Art.FEATHER, glint.x, glint.y + 5, 7 if dest.x > origin.x else -7, 11)
		Art.light(self, dest, 44, 36, Color(Art.HONEY, 0.14))


func _patrons() -> void:
	var large := seat_spacing >= 64.0
	var w := 55 if large else 20
	var h := 56 if large else 25
	for i in 3:
		var x := i * seat_spacing
		Art.shadow(self, x, 2, w * 1.14, 9)
		Art.place(self, Art.BOX_SEAT, x, 1, w, h, Color("ccb6ce"))
		if i < 2:
			var actor := Art.GUEST if i == 0 else Art.ECHO
			Art.place(self, actor, x, -h * 0.25, 26 if large else 13, 33 if large else 15)
			if _named:
				var label := "Jherome" if i == 0 else "Nim"
				var at := Vector2(x, -h - 13) if large else Vector2(-23, -h - 14 - i * 21)
				Art.plaque(self, label, at)
		else:
			# The third name is absent even after the archive identifies the others.
			Art.place(self, Art.MANUSCRIPT_SEAL, x, -2, 18 if large else 10, 16 if large else 9)
			Art.plaque(self, "?", Vector2(x, -h - 13), MidnightUI.GOLD)
