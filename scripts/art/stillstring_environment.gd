@tool
extends "res://scripts/art/ambient_canvas.gd"
## Clockwork and marionettes share a low-frequency local animation clock.
const Art := preload("res://scripts/art/room_art.gd")
const BENCH := preload("res://art/environment/props/midnight/v3/bench.png")
const LAMP := preload("res://art/environment/props/midnight/v3/lamp.png")
@export_range(0, 7) var kind := 0
var _house_glow := 1.0
var _drive := 0
var _response: Node2D


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		if kind in [1, 2, 3, 4]:
			_response = preload("res://scripts/art/puzzle_response.gd").new()
			_house_glow = 0.0 if _flag("yhuan_house_complete") else 1.0
			StoryManager.state_changed.connect(_refresh)
			_refresh()


func _refresh(_revision := 0) -> void:
	if kind in [1, 2]:
		var solved := _flag("yhuan_clock_complete")
		_response.observe(self, Vector2i(_state(), int(solved)), &"holy-cast" if solved else &"attack-glint",
				Vector2(320 if solved else 284, 140))
	elif kind == 3:
		_response.observe(self, _flag("yhuan_house_complete"), &"magic-motes", Vector2(320, 95))
	elif kind == 4:
		_response.observe(self, _flag("yhuan_music_complete"), &"star-burst-pickup", Vector2(310, 69))
	queue_redraw()


func _process(delta: float) -> void:
	var before := phase
	super._process(delta)
	if phase == before:
		return
	var steps := posmod(phase - before, 7200)
	if kind == 3:
		_house_glow = move_toward(_house_glow, 0.0 if _flag("yhuan_house_complete") else 1.0, 0.074 * steps)
	if kind in [1, 2] and (_state() < 3 or _flag("yhuan_clock_complete")):
		_drive = (_drive + steps) % 240


func _draw() -> void:
	var breath := 0.5 + 0.5 * sin(phase * TAU / 32.0)
	# Leave a clean sightline between the physical clues and their controls.
	for x in [96, 176, 448, 528]:
		Art.shadow(self, x + 30, 137, 83)
		draw_texture(BENCH, Vector2(x, 112), Color("798097"))
		draw_texture(LAMP, Vector2(x + 4, 70), Color("747688"))
		Art.light(self, Vector2(x + 14, 79), 69, 63, Color(Art.HONEY, 0.15 + 0.12 * breath))
	for x in [60, 159, 481, 580]:
		var swing := sin(phase * TAU / 48.0 + x)
		var drift := roundi(swing * 4)
		var base: int = 68 + x % 41 + roundi(sin(phase * TAU / 24.0 + x) * 1.5)
		for side in [-1, 1]:
			Art.strand(self, Art.Strand.SILK, Vector2(x + side * 8, 0),
					Vector2(x + drift + side * 5, base - 32), 5, Color("a9a3cd"))
		Art.turn(self, Art.PUPPET if x < 320 else Art.JESTER,
				Vector2(x + drift, base - 19), swing * 0.10, 24, 41, Color("adabc7"))
	if kind in [1, 2]:
		_clockwork()
	elif kind == 3:
		Art.shadow(self, 320, 151, 133)
		var tint := Color("384875").lerp(Color("dfc7bb"), _house_glow)
		Art.place(self, Art.HOUSE, 320, 139, 105, 88, tint)
		Art.light(self, Vector2(320, 134), 112, 34, Color(Art.FROST, 0.16).lerp(Art.HONEY, _house_glow))
		for x in [291, 349]:
			Art.light(self, Vector2(x, 111), 40, 36, Color(Art.HONEY, (0.24 + 0.11 * breath) * _house_glow))
	elif kind == 4:
		_music_box(breath)
	elif kind >= 5:
		Art.shadow(self, 320, 161, 348, 38)
		Art.stage(self, Art.HOLLOW, 320, 164, Color("c7c8de"))
		Art.light(self, Vector2(320, 146), 224, 44, Color(Art.FROST, 0.14 + 0.09 * breath))
	if kind == 7:
		Art.place(self, Art.LANTERN, 320, 119, 36, 68)
		Art.light(self, Vector2(320, 92), 94, 88, Color(Art.FROST, 0.21 + 0.31 * breath))
		Art.plaque(self, "Pulse / Waiting", Vector2(320, 138), Color("b7cddd"))


func _clockwork() -> void:
	var state := _state()
	var solved := _flag("yhuan_clock_complete")
	var status: String = ["Recovery ready", "Unstable / Retry 1", "Critical / Retry 2", "Dropout / Stopped"][state]
	if _flag("yhuan_dropout_bypassed"):
		status = "Manual bypass"
	if solved:
		status = "Linkage restored"
	Art.plaque(self, status, Vector2(320, 38), MidnightUI.MINT if solved else MidnightUI.PAPER)
	for x in [246, 320, 394]:
		Art.shadow(self, x, 139, 61)
		Art.place(self, Art.CLOCK, x, 136, 47, 75, Color("e3cedb") if solved else Color("a39fb5"))
	# The output shaft is deliberately still until the missing coupling is fitted.
	var angle := _drive * TAU / 40.0
	for start in [225, 337]:
		Art.strand(self, Art.Strand.PIPE, Vector2(start, 140), Vector2(start + 78, 140), 16)
		var drive := angle if start == 225 or solved else 0.0
		Art.turn(self, Art.GEAR, Vector2(start + 39, 140), drive, 24, 24)
		Art.turn(self, Art.GEAR, Vector2(start + 57, 140), -drive, 17, 17)
	if solved:
		Art.strand(self, Art.Strand.CURRENT, Vector2(300, 140), Vector2(340, 140), 17)
		Art.turn(self, Art.GEAR, Vector2(320, 140), -angle, 26, 26)
		Art.light(self, Vector2(320, 139), 63, 24, Art.HONEY)


func _music_box(breath: float) -> void:
	Art.shadow(self, 320, 130, 134, 23)
	Art.place(self, Art.MUSIC_BOX, 320, 129, 117, 78)
	# The pause is intentional. Never light the empty slot, even after solving.
	var notes := ["I", "II", "-", "IV"]
	if _flag("yhuan_music_complete"):
		Art.light(self, Vector2(315, 86), 113, 55, Color(Art.HONEY, 0.22 + 0.19 * breath))
	for i in 4:
		var current := phase / 7 % 4 == i and i != 2
		var mark := Vector2(272 + i * 32, 140)
		Art.plaque(self, notes[i], mark, MidnightUI.GOLD if current else MidnightUI.PAPER, current)
		if current:
			Art.light(self, mark - Vector2(0, 21), 31, 23, Art.HONEY)


func _state() -> int:
	return 0 if Engine.is_editor_hint() else clampi(int(StoryManager.get_global("yhuan_fracture_state", 0)), 0, 3)


func _flag(key: String) -> bool:
	return not Engine.is_editor_hint() and bool(StoryManager.get_global(key, false))
