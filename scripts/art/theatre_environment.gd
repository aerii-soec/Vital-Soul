@tool
extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## Static crisp theatre architecture layered with existing detailed prop textures.
@export_enum("District","Foyer","Dressing","Rehearsal","Mirrors","Stage","PrivateBox","Approach") var kind: int = 0
@export var memory: bool = false
var _curtain := 0
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
	_changed()
func _changed(_revision: int = 0) -> void:
	if not Engine.is_editor_hint() and kind == 5 and StoryManager.get_global("stanly_met",false): _curtain = 1
	queue_redraw()
func pulse(level: int) -> void:
	_curtain = level
	queue_redraw()
func _draw() -> void:
	var tone := Color("ffe8b5") if memory else Color("c4b8cd")
	if kind in [0, 7]:
		# The outer street leads into the lobby.
		for x in [218, 420]:
			Art.flame(self, x, 68)
		return
	for x in [53, 587]:
		Art.place(self, Art.DRAPE, x, 116, 102 if x < 320 else -102, 139, tone)
		Art.flame(self, x, 125, memory)
	for x in [180, 459]:
		Art.light(self, Vector2(x, 43), 102, 106, Art.HONEY)
		Art.place(self, Art.CHANDELIER, x, 64, 52, 67, tone)
	match kind:
		1:
			Art.shadow(self, 320, 110, 141)
			Art.place(self, Art.DESK, 320, 113, 101, 69, tone)
		2:
			for x in [240, 400]:
				Art.place(self, Art.MIRROR, x, 128, 58, 95, tone)
		3, 5, 6:
			var closed := kind == 5 and _curtain == 0
			Art.shadow(self, 320, 129, 388, 35)
			Art.stage(self, Art.CLOSED if closed else Art.OPEN, 320, 146, tone)
			if not closed:
				Art.light(self, Vector2(320, 107), 252, 86, Color(Art.HONEY, 0.23))
		4:
			for x in [112, 224, 416, 528]:
				Art.shadow(self, x, 175, 60)
				Art.place(self, Art.MIRROR, x, 176, 39, 60, tone)
				if memory:
					Art.light(self, Vector2(x, 142), 46, 69, Art.FROST)
