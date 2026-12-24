@tool
extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## Two folds of red velvet retract below the canopy during the introduction.
@export_enum("District","Foyer","Dressing","Rehearsal","Mirrors","Stage","PrivateBox","Approach") var kind: int = 0
@export var memory: bool = false
var _opening := 0.0
var _goal := 0.0
var _performing := false


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint() and kind == 5:
		StoryManager.state_changed.connect(_changed)
		_changed()
		_opening = _goal


func _changed(_revision := 0) -> void:
	var met := not Engine.is_editor_hint() and bool(StoryManager.get_global("stanly_met", false))
	_goal = 1.0 if _performing or met else 0.0
	if not is_visible_in_tree():
		_opening = _goal
	queue_redraw()


func pulse(level: int) -> void:
	_performing = level > 0
	_changed()


func _process(delta: float) -> void:
	super._process(delta)
	_opening = move_toward(_opening, _goal, delta / 0.6)


func _stage(tone: Color) -> void:
	var reveal := smoothstep(0.0, 1.0, _opening) if kind == 5 else 1.0
	Art.shadow(self, 320, 129, 388, 35)
	if reveal == 0.0:
		Art.stage(self, Art.CLOSED, 320, 146, tone)
		return
	Art.stage(self, Art.OPEN, 320, 146, tone)
	if reveal < 1.0:
		var w := roundi(104.0 * (1.0 - reveal))
		if w > 0:
			for side in [-1, 1]:
				var x := 216 if side == -1 else 424 - w
				var panel := Rect2(40 if side == -1 else 144, 46, 104, 87)
				draw_texture_rect_region(Art.WIDE, Rect2(x, 48, w, 87), panel, tone)
	Art.light(self, Vector2(320, 107), 252, 86, Color(Art.HONEY, 0.23 * reveal))
	for x in [247, 274, 300, 339, 365, 393]:
		var shine := (0.44 + 0.13 * sin(phase * TAU / 16.0 + x)) * reveal
		Art.light(self, Vector2(x, 132), 26, 24, Color(Art.HONEY, shine))


func _draw() -> void:
	var tone := Color("ffe8b5") if memory else Color("c4b8cd")
	if kind in [0, 7]:
		# The outer street leads into the lobby.
		for x in [218, 420]:
			Art.place(self, Art.BRAZIER, x, 68, 18 if x < 320 else -18, 33)
			Art.light(self, Vector2(x, 45), 91, 80, Color(Art.HONEY, 0.32 + 0.1 * sin(phase * 0.52 + x)))
		return
	for x in [53, 587]:
		Art.place(self, Art.DRAPE, x, 116, 102 if x < 320 else -102, 139, tone)
		Art.flame(self, x, 125, memory)
	for x in [180, 459]:
		Art.light(self, Vector2(x, 43), 102, 106, Color(Art.HONEY, 0.32 + 0.06 * sin(phase * 0.51 + x)))
		Art.place(self, Art.CHANDELIER, x, 64, 52, 67, tone)
	match kind:
		1:
			Art.shadow(self, 320, 110, 141)
			Art.place(self, Art.DESK, 320, 113, 101, 69, tone)
		2:
			for x in [240, 400]:
				Art.place(self, Art.MIRROR, x, 128, 58, 95, tone)
		3, 5, 6:
			_stage(tone)
		4:
			for x in [112, 224, 416, 528]:
				Art.shadow(self, x, 175, 60)
				Art.place(self, Art.MIRROR, x, 176, 39, 60, tone)
				if memory:
					Art.light(self, Vector2(x, 142), 46, 69, Art.FROST)
