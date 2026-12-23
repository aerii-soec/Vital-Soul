@tool
extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## Static iron-reinforced monumental stone, not archive/theatre/factory geometry.
@export_enum("Road","Leverage","Impact","Memorial","Court","Archive","Fractures") var kind: int = 0
@export var memory: bool = false
@export var gate_flag: String = ""
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
func _changed(_revision: int) -> void: queue_redraw()
func _draw() -> void:
	var tone := Color("ffdda1") if memory else Color("c5b8b8")
	var open := not Engine.is_editor_hint() and not gate_flag.is_empty() and bool(StoryManager.get_global(gate_flag, false))
	Art.shadow(self, 320, 123, 235, 29)
	Art.place(self, Art.RAISED if open else Art.PORTCULLIS, 320, 127, 165, 131, tone)
	for x in [205, 433]:
		Art.flame(self, x, 101)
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
