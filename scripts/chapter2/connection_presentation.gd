extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## District set dressing and visual beat reference; never changes puzzle state.
@export var district_room: int = 0
@export var beat_keys: PackedStringArray
var _clock := 0.0
var _step := -1
func _ready() -> void: set_process(not beat_keys.is_empty())
func _process(delta: float) -> void:
	_clock += delta
	var step := int(_clock / 0.35) % 4
	if step != _step:
		_step = step
		queue_redraw()
func _draw() -> void:
	var brass := Color("ffe089")
	for x in [115, 525]:
		Art.shadow(self, x, 131, 78)
		Art.place(self, Art.SPEAKER, x, 131, 42, 61, Color("d9c5dc"))
		var wash := Color("d633af55") if x == 115 else Color("47c7ff55")
		Art.light(self, Vector2(x, 125), 115, 31, wash)
		Art.light(self, Vector2(x, 104), 55, 61, Color(wash, 0.21))
	if district_room >= 3:
		for x in [208, 432]:
			Art.shadow(self, x, 130, 74)
			Art.place(self, Art.PHONOGRAPH, x, 130, 42 if x > 320 else -42, 49)
	else:
		Art.place(self, Art.PHONOGRAPH, 320, 56, 45, 48, Color("b0a4c1"))
	for index in range(beat_keys.size()):
		var offset := int(StoryManager.get_global(beat_keys[index],0))
		for beat in range(4):
			var active := (_step + offset) % 4 == beat
			var x := 143 + index * 140 + beat * 18
			Art.place(self, Art.CRYSTAL, x, 154, 13, 15, Color.WHITE if active else Color("51455e"))
			if active:
				Art.light(self, Vector2(x, 146), 21, 22, Color(brass, 0.8))
