extends Node2D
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
	var stone := Color("655c58")
	var brass := Color("ac9570")
	var timber := Color("4c3d39")
	# Warm stone, wooden deck platforms, acoustic horns; no neon nightclub palette.
	for row in range(8):
		for column in range(18):
			var offset := 16 if row % 2 else 0
			draw_rect(Rect2(34 + column * 32 + offset,60 + row * 30,30,28).intersection(Rect2(36,60,568,240)),Color("393437") if (column + row) % 3 else Color("40383c"))
	draw_rect(Rect2(220,80,200,50),timber)
	for x in [115,525]:
		draw_rect(Rect2(x - 18,90,36,50),stone)
		for y in [101,120]: draw_rect(Rect2(x - 12,y,24,12),Color("24212a"))
		draw_rect(Rect2(x - 10,80,20,6),brass)
	if district_room >= 3:
		draw_rect(Rect2(230,108,180,48),Color("645044"))
		for x in [248,290,332,374]:
			draw_rect(Rect2(x,111,28,12),stone)
			draw_rect(Rect2(x + 6,114,16,3),brass)
	for index in range(beat_keys.size()):
		var offset := int(StoryManager.get_global(beat_keys[index],0))
		for beat in range(4):
			var active := (_step + offset) % 4 == beat
			draw_rect(Rect2(133 + index * 140 + beat * 18,146,14,8),brass if active else Color("544951"))
