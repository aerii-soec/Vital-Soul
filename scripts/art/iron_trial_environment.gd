@tool
extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## The gate lifts only in response to the room's saved trial flag.
@export_enum("Road","Leverage","Impact","Memorial","Court","Archive","Fractures") var kind: int = 0
@export var memory: bool = false
@export var gate_flag: String = ""
var _lift := 0.0
var _goal := 0.0


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint() and not gate_flag.is_empty():
		StoryManager.state_changed.connect(_changed)
		_changed()
		_lift = _goal


func _changed(_revision := 0) -> void:
	_goal = 1.0 if StoryManager.get_global(gate_flag, false) else 0.0
	if not is_visible_in_tree():
		_lift = _goal
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	_lift = move_toward(_lift, _goal, delta * 1.3)


func _draw() -> void:
	var tone := Color("ffdda1") if memory else Color("c5b8b8")
	Art.shadow(self, 320, 123, 235, 29)
	Art.place(self, Art.RAISED, 320, 127, 165, 131, tone)
	# Clip the iron teeth behind the stone arch as they rise.
	var raised := roundi(62 * smoothstep(0.0, 1.0, _lift))
	if raised < 62:
		var source := Rect2(119, 128 + raised, 50, 62 - raised)
		draw_texture_rect_region(Art.PROPS, Rect2(277, 39, 86, roundf(source.size.y * 1.38)), source, tone)
	for x in [205, 433]:
		Art.flame(self, x, 101)
		var intensity := 0.4 + 0.14 * sin(phase * TAU / 11.0 + x)
		Art.light(self, Vector2(x, 76), 37, 35, Color(Art.HONEY, intensity))
		if kind in [0, 3, 4, 5]:
			var flutter := roundi(2.0 * sin(phase * TAU / 23.0 + x))
			Art.place(self, Art.BANNER, x, 62 + flutter, 31, 53 + flutter, tone)
	if kind == 3:
		Art.shadow(self, 320, 142, 129)
		Art.place(self, Art.CHAMPION, 320, 143, 88, 96, tone)
	elif kind == 6:
		Art.place(self, Art.RUIN, 395, 137, 68, 51, tone)
		Art.place(self, Art.RUIN, 246, 105, -56, 42, tone)
	elif kind in [1, 2, 4]:
		# Low grazing light marks the two lanes under the working apparatus.
		for y in [168, 248]:
			Art.light(self, Vector2(320, y), 466, 57, Color(Art.HONEY, 0.11))
